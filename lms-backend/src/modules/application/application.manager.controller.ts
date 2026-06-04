import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { ApplicationStatus, ActiveLoanStatus, EMIStatus } from '@prisma/client';
import { uploadService } from '../upload/upload.service';
import { auditService } from '../audit/audit.service';
import { suggestInterestRate as suggestInterestRateFromService } from '../../services/ai.service';
import { createNotification } from '../../services/notification.service';

export class ApplicationManagerController {

  private async getSignedUrlSafe(key: string | null): Promise<string | null> {
    if (!key) return null;
    if (key.startsWith('http://') || key.startsWith('https://')) return key;
    try {
      return await uploadService.getS3SignedUrl(key);
    } catch (e) {
      return key;
    }
  }

  // GET /api/v1/manager/applications/all — all statuses for portfolio metrics + applications list
  listAllApplications = asyncHandler(async (req: Request, res: Response) => {
    const managerId = req.user!.userId;

    const manager = await prisma.bankEmployee.findUnique({
      where: { userId: managerId },
    });

    if (!manager) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    // Build the where clause — match by branch IFSC or assigned manager
    const whereClause: any = {
      NOT: { status: 'draft' as ApplicationStatus },
    };

    if (manager.ifscCode) {
      whereClause.OR = [
        { assignedManagerId: manager.id },
        { ifscCode: manager.ifscCode },
      ];
    } else {
      whereClause.assignedManagerId = manager.id;
    }

    const applications = await prisma.loanApplication.findMany({
      where: whereClause,
      include: {
        borrower: {
          include: {
            user: { select: { email: true } },
            kycProfile: true,
          },
        },
        loanProduct: true,
        documents: true,
        assignedOfficer: {
          select: { name: true, employeeCode: true },
        },
        assignedManager: {
          select: { name: true },
        },
        activeLoans: {
          include: {
            emiSchedule: true
          }
        },
      },
      orderBy: { updatedAt: 'desc' },
    });

    // Resolve document URLs
    for (const app of applications) {
      for (const doc of app.documents) {
        if (doc.documentUrl) {
          doc.documentUrl = (await this.getSignedUrlSafe(doc.documentUrl)) || doc.documentUrl;
        }
      }
    }

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'All applications retrieved', applications)
    );
  });

  // GET /api/v1/manager/officers
  listOfficers = asyncHandler(async (req: Request, res: Response) => {
    const managerId = req.user!.userId;

    const manager = await prisma.bankEmployee.findUnique({
      where: { userId: managerId },
    });

    if (!manager) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    const officers = await prisma.bankEmployee.findMany({
      where: {
        role: 'officer',
        branch: manager.branch,
      },
      select: {
        id: true,
        userId: true,
        name: true,
        email: true,
        employeeCode: true,
        branch: true,
        ifscCode: true,
        phone: true,
        status: true,
        createdAt: true,
      },
      orderBy: { createdAt: 'desc' }
    });

    const officersWithStats = await Promise.all(officers.map(async (officer) => {
      const stats = await prisma.loanApplication.groupBy({
        by: ['status'],
        where: { assignedOfficerId: officer.id },
        _count: true
      });

      let totalAssigned = 0;
      let approvedCount = 0;

      stats.forEach(s => {
        totalAssigned += s._count;
        if (s.status === 'approved' || s.status === 'disbursed' || s.status === 'escalated') {
          approvedCount += s._count;
        }
      });

      const approvalRate = totalAssigned > 0 ? (approvedCount / totalAssigned) * 100 : 0;

      return {
        ...officer,
        handledApplications: totalAssigned,
        approvalRate: Math.round(approvalRate * 10) / 10
      };
    }));

    return res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Officers retrieved successfully', officersWithStats));
  });

  // GET /api/v1/manager/applications
  listEscalatedApplications = asyncHandler(async (req: Request, res: Response) => {
    const managerId = req.user!.userId;

    const manager = await prisma.bankEmployee.findUnique({
      where: { userId: managerId },
    });

    if (!manager) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    // Escalated applications assigned to this manager or matching their branch
    const applications = await prisma.loanApplication.findMany({
      where: {
        OR: [
          { assignedManagerId: manager.id },
          { ifscCode: manager.ifscCode },
        ],
        status: 'escalated' as ApplicationStatus,
      },
      include: {
        borrower: {
          include: {
            user: { select: { email: true } },
            kycProfile: true,
          },
        },
        loanProduct: true,
        documents: true,
        assignedOfficer: {
          select: { name: true, employeeCode: true },
        },
        assignedManager: {
          select: { name: true },
        },
      },
      orderBy: { updatedAt: 'desc' },
    });

    // Resolve document URLs
    for (const app of applications) {
      for (const doc of app.documents) {
        if (doc.documentUrl) {
          doc.documentUrl = (await this.getSignedUrlSafe(doc.documentUrl)) || doc.documentUrl;
        }
      }
    }

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Escalated applications retrieved', applications)
    );
  });

  // GET /api/v1/manager/applications/:id
  getApplicationDetail = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const managerId = req.user!.userId;

    const manager = await prisma.bankEmployee.findUnique({
      where: { userId: managerId },
    });

    if (!manager) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    const application = await prisma.loanApplication.findFirst({
      where: {
        id,
        OR: [
          { assignedManagerId: manager.id },
          { ifscCode: manager.ifscCode },
        ],
      },
      include: {
        borrower: {
          include: {
            user: { select: { email: true } },
            kycProfile: { include: { documents: true } },
          },
        },
        loanProduct: {
          include: {
            requiredDocuments: true,
            formTemplate: {
              include: {
                pages: {
                  include: { fields: true },
                  orderBy: { pageNumber: 'asc' },
                },
              },
            },
          },
        },
        documents: true,
        pageValues: {
          include: { fieldValues: true },
        },
        activeLoans: {
          include: {
            emiSchedule: { orderBy: { dueDate: 'asc' } }
          }
        },
      },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found');
    }

    // Resolve document URLs
    for (const doc of application.documents) {
      if (doc.documentUrl) {
        doc.documentUrl = (await this.getSignedUrlSafe(doc.documentUrl)) || doc.documentUrl;
      }
    }

    if (application.borrower?.kycProfile) {
      const kyc = application.borrower.kycProfile;

      // Decrypt secured fields for the manager to view
      const { decrypt } = require('../../utils/crypto');
      if (kyc.panNumber) kyc.panNumber = decrypt(kyc.panNumber);
      if (kyc.aadharNumber) kyc.aadharNumber = decrypt(kyc.aadharNumber);

      const hasLivePhotoDoc = kyc.documents?.some((d: any) => d.documentType === 'live_photo' || d.documentType === 'Live Photograph');
      const hasSignatureDoc = kyc.documents?.some((d: any) => d.documentType === 'signature' || d.documentType === 'Digital Signature');

      if (kyc.userPhotoUrl && !hasLivePhotoDoc) {
        kyc.userPhotoUrl = (await this.getSignedUrlSafe(kyc.userPhotoUrl)) || kyc.userPhotoUrl;
        application.documents.push({
          id: require('crypto').randomUUID(),
          applicationId: application.id,
          documentType: 'live_photo',
          name: 'Live Photo',
          documentUrl: kyc.userPhotoUrl,
          uploadedBy: application.borrower.userId,
          uploadedAt: kyc.updatedAt,
          verified: kyc.overallStatus === 'verified' || (kyc.overallStatus as string) === 'approved',
          verifiedBy: kyc.officerAssignedId,
          remarks: null
        } as any);
      }
      if (kyc.digitalSignatureUrl && !hasSignatureDoc) {
        kyc.digitalSignatureUrl = (await this.getSignedUrlSafe(kyc.digitalSignatureUrl)) || kyc.digitalSignatureUrl;
        application.documents.push({
          id: require('crypto').randomUUID(),
          applicationId: application.id,
          documentType: 'signature',
          name: 'Digital Signature',
          documentUrl: kyc.digitalSignatureUrl,
          uploadedBy: application.borrower.userId,
          uploadedAt: kyc.updatedAt,
          verified: kyc.overallStatus === 'verified' || (kyc.overallStatus as string) === 'approved',
          verifiedBy: kyc.officerAssignedId,
          remarks: null
        } as any);
      }
      if (kyc.documents) {
        for (const doc of kyc.documents) {
          if (doc.documentUrl) {
            doc.documentUrl = (await this.getSignedUrlSafe(doc.documentUrl)) || doc.documentUrl;
          }

          // Map KYCDocument to look like LoanDocument so it appears in the same UI list
          application.documents.push({
            id: doc.id,
            applicationId: application.id,
            documentType: doc.documentType,
            name: doc.filename || doc.documentType,
            documentUrl: doc.documentUrl,
            uploadedBy: application.borrower.userId,
            uploadedAt: doc.uploadedAt,
            verified: doc.verificationStatus === 'approved',
            verifiedBy: doc.verifiedBy,
            remarks: doc.officerNotes
          } as any);
        }
      }
    }

    // Fallback: If riskScore was never generated by the officer, generate it heuristically now
    if ((application as any).riskScore === null && application.borrower?.kycProfile) {
      const kycProfile = application.borrower.kycProfile;
      let computedRiskScore = 50;
      const creditScore = kycProfile.creditScore || 650;
      const monthlyIncome = kycProfile.monthlyIncome || 0;
      const foir = monthlyIncome > 0 ? (kycProfile.existingDebts || 0) / monthlyIncome : 0;
      
      if (creditScore > 750) computedRiskScore -= 20;
      if (creditScore < 600) computedRiskScore += 20;
      if (foir > 0.4) computedRiskScore += 15;
      computedRiskScore = Math.min(Math.max(computedRiskScore, 0), 100);
      
      (application as any).riskScore = computedRiskScore;
      (application as any).aiRiskExplanation = "Mocked AI risk assessment (Auto-generated fallback). Score is computed using basic heuristics.";
      
      await prisma.loanApplication.update({
        where: { id: application.id },
        data: { riskScore: (application as any).riskScore, aiRiskExplanation: (application as any).aiRiskExplanation } as any
      });
    }

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Application details retrieved', application)
    );
  });

  // PATCH /api/v1/manager/applications/:id/disburse
  disburseApplication = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const { approvedAmount, interestRate, managerRemarks } = req.body;
    const managerId = req.user!.userId;

    const manager = await prisma.bankEmployee.findUnique({
      where: { userId: managerId },
    });

    if (!manager) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    const application = await prisma.loanApplication.findFirst({
      where: {
        id,
        OR: [
          { assignedManagerId: manager.id },
          { ifscCode: manager.ifscCode },
        ],
        status: 'escalated' as ApplicationStatus,
      },
      include: { loanProduct: true, borrower: { include: { user: true } } },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found or not escalated');
    }

    const amount = Number(approvedAmount) || application.requestedAmount;

    // Validate the amount against the product boundaries
    if (amount < application.loanProduct.minimumAmount || amount > application.loanProduct.maximumAmount) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, `Approved amount (₹${amount}) must be between the product's limits of ₹${application.loanProduct.minimumAmount} and ₹${application.loanProduct.maximumAmount}.`);
    }
    const rate = Number(interestRate) || application.loanProduct.interestRate;
    const tenureMonths = application.tenureMonths;

    // Calculate EMI (Reducing Balance)
    const monthlyRate = rate / 12 / 100;
    let emiAmount: number;
    if (monthlyRate > 0) {
      emiAmount = amount * monthlyRate * Math.pow(1 + monthlyRate, tenureMonths)
        / (Math.pow(1 + monthlyRate, tenureMonths) - 1);
    } else {
      emiAmount = amount / tenureMonths;
    }

    const totalRepayment = emiAmount * tenureMonths;
    const totalInterest = totalRepayment - amount;

    const now = new Date();

    // Update the application
    const updated = await prisma.loanApplication.update({
      where: { id },
      data: {
        status: 'disbursed' as ApplicationStatus,
        approvedAmount: amount,
        disbursedAmount: amount,
        interestRate: rate,
        emiAmount: Math.round(emiAmount * 100) / 100,
        totalInterest: Math.round(totalInterest * 100) / 100,
        totalRepayment: Math.round(totalRepayment * 100) / 100,
        outstandingBalance: amount,
        managerRemarks: managerRemarks || null,
        approvalDate: now,
        disbursementDate: now,
      },
    });

    // Create the ActiveLoan record
    const activeLoan = await prisma.activeLoan.create({
      data: {
        applicationId: id,
        borrowerId: application.borrowerId,
        loanStatus: 'active' as ActiveLoanStatus,
        disbursedAmount: amount,
        disbursedDate: now,
        expectedClosureDate: new Date(now.getTime() + tenureMonths * 30 * 24 * 60 * 60 * 1000),
      },
    });

    // Generate EMI schedule
    let outstandingPrincipal = amount;
    const emiEntries = [];
    for (let i = 1; i <= tenureMonths; i++) {
      const dueDate = new Date(now);
      dueDate.setMonth(dueDate.getMonth() + i);

      const interestComponent = outstandingPrincipal * monthlyRate;
      const principalComponent = emiAmount - interestComponent;
      outstandingPrincipal -= principalComponent;

      emiEntries.push({
        loanId: activeLoan.id,
        emiNumber: i,
        dueDate,
        amount: Math.round(emiAmount * 100) / 100,
        principalAmount: Math.round(principalComponent * 100) / 100,
        interestAmount: Math.round(interestComponent * 100) / 100,
        paidAmount: 0,
        pendingAmount: Math.round(emiAmount * 100) / 100,
        status: 'upcoming' as EMIStatus,
      });
    }

    await prisma.eMIEntry.createMany({ data: emiEntries });

    // Notify the borrower
    const { createNotification } = require('../../services/notification.service');
    if (application.borrower) {
      await createNotification({
        recipientId: application.borrower.userId,
        type: 'disbursement',
        title: 'Loan Disbursed! 🎉',
        message: `Your loan of ₹${amount.toLocaleString('en-IN')} has been disbursed. Monthly EMI: ₹${Math.round(emiAmount).toLocaleString('en-IN')}.`,
        metadata: { applicationId: id, loanId: activeLoan.id } as any,
        recipientEmail: application.borrower.user.email,
        recipientName: application.borrower.user.name || application.borrower.firstName,
      });
    }

    const result = await prisma.activeLoan.findUnique({
      where: { id: activeLoan.id },
      include: { emiSchedule: true, application: true },
    });

    // Audit
    auditService.log({
      action: 'loan_approved',
      actorId: req.user!.userId,
      actorName: manager.name,
      actorRole: 'manager',
      entityType: 'application',
      entityId: id,
      entityRef: `APP-${id.slice(0, 8).toUpperCase()}`,
      details: `Loan approved and disbursed. Amount: ₹${amount}, Rate: ${rate}%, EMI: ₹${Math.round(emiAmount)}${managerRemarks ? `. Remarks: ${managerRemarks}` : ''}`,
      req,
    });

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Loan disbursed successfully', result)
    );
  });

  // PATCH /api/v1/manager/applications/:id/reject
  rejectApplication = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const { managerRemarks } = req.body;
    const managerId = req.user!.userId;

    const manager = await prisma.bankEmployee.findUnique({
      where: { userId: managerId },
    });

    if (!manager) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    const application = await prisma.loanApplication.findFirst({
      where: {
        id,
        OR: [
          { assignedManagerId: manager.id },
          { ifscCode: manager.ifscCode },
        ],
        status: 'escalated' as ApplicationStatus,
      },
      include: { borrower: { include: { user: true } } },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found or not escalated');
    }

    // Send back to under_review so officer sees it again with manager's remarks
    const updated = await prisma.loanApplication.update({
      where: { id },
      data: {
        status: 'rejected' as ApplicationStatus,
        managerRemarks: managerRemarks || null,
        rejectionReason: managerRemarks || 'Rejected by manager',
      },
      include: {
        borrower: true,
        loanProduct: true,
      },
    });

    // Notify the borrower
    const { createNotification } = require('../../services/notification.service');
    if (application.borrower) {
      await createNotification({
        recipientId: application.borrower.userId,
        type: 'rejection',
        title: 'Loan Application Rejected',
        message: `Your loan application has been rejected. ${managerRemarks ? `Reason: ${managerRemarks}` : ''}`,
        metadata: { applicationId: id } as any,
        recipientEmail: application.borrower.user.email,
        recipientName: application.borrower.user.name || application.borrower.firstName,
      });
    }

    // Audit
    auditService.log({
      action: 'loan_rejected',
      actorId: req.user!.userId,
      actorName: manager.name,
      actorRole: 'manager',
      entityType: 'application',
      entityId: id,
      entityRef: `APP-${id.slice(0, 8).toUpperCase()}`,
      details: `Application rejected by manager${managerRemarks ? `. Reason: ${managerRemarks}` : ''}`,
      req,
    });

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Application rejected', updated)
    );
  });

  // PATCH /api/v1/manager/applications/:id/send-back
  sendBackApplication = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const { managerRemarks } = req.body;
    const managerId = req.user!.userId;

    const manager = await prisma.bankEmployee.findUnique({
      where: { userId: managerId },
    });

    if (!manager) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    const application = await prisma.loanApplication.findFirst({
      where: {
        id,
        OR: [
          { assignedManagerId: manager.id },
          { ifscCode: manager.ifscCode },
        ],
        status: 'escalated' as ApplicationStatus,
      },
      include: { borrower: true },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found or not escalated');
    }

    // Send back to under_review so officer sees it again with manager's remarks
    const updated = await prisma.loanApplication.update({
      where: { id },
      data: {
        status: 'under_review' as ApplicationStatus,
        managerRemarks: managerRemarks || null,
      },
      include: {
        borrower: true,
        loanProduct: true,
      },
    });

    // Audit
    auditService.log({
      action: 'loan_sent_back_to_officer',
      actorId: req.user!.userId,
      actorName: manager.name,
      actorRole: 'manager',
      entityType: 'application',
      entityId: id,
      entityRef: `APP-${id.slice(0, 8).toUpperCase()}`,
      details: `Application returned to officer for revision${managerRemarks ? `. Remarks: ${managerRemarks}` : ''}`,
      req,
    });

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Application sent back to officer', updated)
    );
  });

  // GET /api/v1/manager/applications/reports
  getReports = asyncHandler(async (req: Request, res: Response) => {
    const managerId = req.user!.userId;
    const officerFilter = req.query.officerFilter as string | undefined;
    const datePeriod = req.query.datePeriod as string | undefined;
    const qStartDate = req.query.startDate as string | undefined;
    const qEndDate = req.query.endDate as string | undefined;

    const manager = await prisma.bankEmployee.findUnique({
      where: { userId: managerId },
    });

    if (!manager) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    // 1. Build application filter where clause
    const appWhereClause: any = {
      NOT: { status: 'draft' },
    };

    if (manager.ifscCode) {
      appWhereClause.OR = [
        { assignedManagerId: manager.id },
        { ifscCode: manager.ifscCode },
      ];
    } else {
      appWhereClause.assignedManagerId = manager.id;
    }

    // Apply officer filter if specified and not 'All'
    if (officerFilter && officerFilter !== 'All') {
      appWhereClause.assignedOfficer = {
        name: officerFilter
      };
    }

    // Apply date period filter if specified
    if (datePeriod && datePeriod !== 'All') {
      const now = new Date();
      let start = new Date();
      let end = new Date();

      if (datePeriod === 'This Month') {
        start = new Date(now.getFullYear(), now.getMonth(), 1);
        end = new Date(now.getFullYear(), now.getMonth() + 1, 0, 23, 59, 59);
      } else if (datePeriod === 'Last Month') {
        start = new Date(now.getFullYear(), now.getMonth() - 1, 1);
        end = new Date(now.getFullYear(), now.getMonth(), 0, 23, 59, 59);
      } else if (datePeriod === 'Last Quarter') {
        start = new Date(now.getFullYear(), now.getMonth() - 3, 1);
        end = now;
      } else if (datePeriod === 'Custom' && qStartDate && qEndDate) {
        start = new Date(qStartDate);
        end = new Date(qEndDate);
        end.setHours(23, 59, 59, 999);
      }

      appWhereClause.createdAt = {
        gte: start,
        lte: end
      };
    }

    // Query applications matching filters
    const applications = await prisma.loanApplication.findMany({
      where: appWhereClause,
      include: {
        borrower: {
          include: {
            kycProfile: true
          }
        },
        loanProduct: true,
        activeLoans: {
          include: {
            emiSchedule: true
          }
        },
        assignedOfficer: true
      }
    });

    // Query all officers in the branch for general stats
    const branchOfficers = await prisma.bankEmployee.findMany({
      where: {
        role: 'officer',
        branch: manager.branch || undefined,
      }
    });

    // ----------------------------------------------------
    // REPORT 1: PORTFOLIO HEALTH CALCULATION
    // ----------------------------------------------------
    let activeLoansCount = 0;
    let totalOutstanding = 0;
    let npaCount = 0;
    let loansAtRisk = 0;

    // Delinquency aging buckets
    let delCurrent = { count: 0, amount: 0 };
    let del1to30 = { count: 0, amount: 0 };
    let del31to60 = { count: 0, amount: 0 };
    let del61to90 = { count: 0, amount: 0 };
    let del90plus = { count: 0, amount: 0 };

    // Risk distribution buckets
    let riskLow = { count: 0, amount: 0 };
    let riskMedium = { count: 0, amount: 0 };
    let riskHigh = { count: 0, amount: 0 };

    // Migration buckets (based on credit score ranges)
    let gradeA = 0;
    let gradeB = 0;
    let gradeC = 0;
    let gradeD = 0;

    for (const app of applications) {
      const activeLoan = app.activeLoans[0];
      if (!activeLoan) continue;

      if (activeLoan.loanStatus === 'active' || activeLoan.loanStatus === 'npa') {
        activeLoansCount++;
        const outstanding = app.outstandingBalance || (activeLoan.disbursedAmount - activeLoan.totalRepaidAmount);
        totalOutstanding += outstanding;

        // Check EMIs for delinquency
        const emiSchedule = activeLoan.emiSchedule || [];
        const overdueEMIs = emiSchedule.filter(emi => emi.status === 'overdue');

        if (overdueEMIs.length > 0) {
          loansAtRisk++;

          // Calculate oldest overdue age in days
          const nowTime = new Date().getTime();
          let maxOverdueDays = 0;
          for (const emi of overdueEMIs) {
            const diffDays = Math.ceil((nowTime - new Date(emi.dueDate).getTime()) / (1000 * 60 * 60 * 24));
            if (diffDays > maxOverdueDays) maxOverdueDays = diffDays;
          }

          if (maxOverdueDays > 90) {
            npaCount++;
            del90plus.count++;
            del90plus.amount += outstanding;
          } else if (maxOverdueDays > 60) {
            del61to90.count++;
            del61to90.amount += outstanding;
          } else if (maxOverdueDays > 30) {
            del31to60.count++;
            del31to60.amount += outstanding;
          } else {
            del1to30.count++;
            del1to30.amount += outstanding;
          }
        } else {
          delCurrent.count++;
          delCurrent.amount += outstanding;
        }

        // Credit score / risk category
        const creditScore = app.borrower?.kycProfile?.creditScore || null;
        if (creditScore !== null) {
          if (creditScore >= 750) {
            gradeA += outstanding;
            riskLow.count++;
            riskLow.amount += outstanding;
          } else if (creditScore >= 700) {
            gradeB += outstanding;
            riskLow.count++;
            riskLow.amount += outstanding;
          } else if (creditScore >= 600) {
            gradeC += outstanding;
            riskMedium.count++;
            riskMedium.amount += outstanding;
          } else {
            gradeD += outstanding;
            riskHigh.count++;
            riskHigh.amount += outstanding;
            npaCount++;
          }
        } else {
          if (outstanding > 2000000) {
            riskHigh.count++;
            riskHigh.amount += outstanding;
            gradeD += outstanding;
          } else if (outstanding > 500000) {
            riskMedium.count++;
            riskMedium.amount += outstanding;
            gradeC += outstanding;
          } else {
            riskLow.count++;
            riskLow.amount += outstanding;
            gradeA += outstanding;
          }
        }
      }
    }

    const npaRate = activeLoansCount > 0 ? (npaCount / activeLoansCount) * 100 : 0.0;

    // ----------------------------------------------------
    // REPORT 2: OFFICER PERFORMANCE CALCULATION
    // ----------------------------------------------------
    let totalTAT = 0;
    let tatCount = 0;
    let totalSendBacks = 0;
    let totalClosedApps = 0;

    const officerStatsMap = new Map();
    for (const off of branchOfficers) {
      officerStatsMap.set(off.id, {
        name: off.name,
        assigned: 0,
        closed: 0,
        totalTAT: 0,
        tatCount: 0,
        approvedCount: 0,
        rejectedCount: 0,
        sentBackCount: 0,
        totalAmount: 0
      });
    }

    for (const app of applications) {
      const officerId = app.assignedOfficerId;
      if (!officerId) continue;

      let stat = officerStatsMap.get(officerId);
      if (!stat) {
        stat = {
          name: app.assignedOfficer?.name || 'Unknown Officer',
          assigned: 0,
          closed: 0,
          totalTAT: 0,
          tatCount: 0,
          approvedCount: 0,
          rejectedCount: 0,
          sentBackCount: 0,
          totalAmount: 0
        };
        officerStatsMap.set(officerId, stat);
      }

      stat.assigned++;

      if (app.status === 'disbursed' || app.status === 'approved' || app.status === 'rejected') {
        stat.closed++;
        totalClosedApps++;
        stat.totalAmount += app.approvedAmount || app.requestedAmount;

        if (app.status === 'rejected') {
          stat.rejectedCount++;
        } else {
          stat.approvedCount++;
        }

        if (app.approvalDate) {
          const tat = Math.ceil((new Date(app.approvalDate).getTime() - new Date(app.applicationDate).getTime()) / (1000 * 60 * 60 * 24));
          stat.totalTAT += tat;
          stat.tatCount++;
          totalTAT += tat;
          tatCount++;
        }
      } else if (app.status === 'under_review') {
        if (app.managerRemarks) {
          stat.sentBackCount++;
          totalSendBacks++;
        }
      }
    }

    const avgTAT = tatCount > 0 ? totalTAT / tatCount : 0.0;
    const globalSendBackRate = totalClosedApps > 0 ? (totalSendBacks / (totalClosedApps + totalSendBacks)) * 100 : 0.0;

    const leaderboard = Array.from(officerStatsMap.values()).map(o => {
      const oAvgTAT = o.tatCount > 0 ? o.totalTAT / o.tatCount : 0.0;
      const totalProcessed = o.approvedCount + o.rejectedCount + o.sentBackCount;
      const oSendBackRate = totalProcessed > 0 ? (o.sentBackCount / totalProcessed) * 100 : 0.0;
      const oApprovalRate = totalProcessed > 0 ? (o.approvedCount / totalProcessed) * 100 : 0.0;

      return {
        name: o.name,
        assigned: o.assigned,
        closed: o.closed,
        avgTAT: Math.round(oAvgTAT * 10) / 10,
        approvalRate: Math.round(oApprovalRate * 10) / 10,
        sendBackRate: Math.round(oSendBackRate * 10) / 10,
        approvedCount: o.approvedCount,
        rejectedCount: o.rejectedCount,
        sentBackCount: o.sentBackCount,
        totalAmount: o.totalAmount
      };
    });

    // ----------------------------------------------------
    // REPORT 3: DISBURSEMENT & REVENUE CALCULATION
    // ----------------------------------------------------
    let disbursedThisMonth = 0;
    let expectedInterestRevenue = 0;
    let expectedProcessingFees = 0;

    const monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    const monthlyDisbMap = new Map();
    const monthlyFeeMap = new Map();

    const now = new Date();

    for (let i = 5; i >= 0; i--) {
      const d = new Date(now.getFullYear(), now.getMonth() - i, 1);
      const key = `${monthNames[d.getMonth()]} ${d.getFullYear()}`;
      monthlyDisbMap.set(key, 0.0);
      monthlyFeeMap.set(key, 0.0);
    }

    const typeDisbMap = new Map();

    for (const app of applications) {
      if (app.status === 'disbursed' && app.disbursementDate) {
        const dDate = new Date(app.disbursementDate);
        const amt = app.disbursedAmount || app.approvedAmount || app.requestedAmount;

        if (dDate.getFullYear() === now.getFullYear() && dDate.getMonth() === now.getMonth()) {
          disbursedThisMonth += amt;
        }

        const key = `${monthNames[dDate.getMonth()]} ${dDate.getFullYear()}`;
        if (monthlyDisbMap.has(key)) {
          monthlyDisbMap.set(key, monthlyDisbMap.get(key) + amt);
        }

        const typeKey = app.loanType;
        typeDisbMap.set(typeKey, (typeDisbMap.get(typeKey) || 0) + amt);

        const activeLoan = app.activeLoans[0];
        if (activeLoan) {
          const emiSchedule = activeLoan.emiSchedule || [];
          for (const emi of emiSchedule) {
            if (emi.status === 'upcoming' || emi.status === 'overdue') {
              expectedInterestRevenue += emi.interestAmount;
            }
          }
        }

        const fee = app.loanProduct?.processingFee
          ? (app.loanProduct.processingFee / 100) * amt
          : 0.015 * amt;
        expectedProcessingFees += fee;

        if (monthlyFeeMap.has(key)) {
          monthlyFeeMap.set(key, monthlyFeeMap.get(key) + fee);
        }
      }
    }

    const targetAmt = 50000000.0;
    const targetAchievementMTD = (disbursedThisMonth / targetAmt) * 100;

    const monthlyTrends = Array.from(monthlyDisbMap.entries()).map(([month, amount]) => {
      const fees = monthlyFeeMap.get(month) || 0.0;
      return {
        month,
        amount,
        interest: Math.round(amount * 0.085),
        fees: Math.round(fees)
      };
    });

    const typeBreakdown = Array.from(typeDisbMap.entries()).map(([type, amount]) => {
      return {
        type: type.toUpperCase() + " LOAN",
        amount
      };
    });

    const lastMonthIdx = new Date(now.getFullYear(), now.getMonth() - 1, 1);
    const lastMonthKey = `${monthNames[lastMonthIdx.getMonth()]} ${lastMonthIdx.getFullYear()}`;
    const lastMonthAmt = monthlyDisbMap.get(lastMonthKey) || 0.0;
    const momGrowth = lastMonthAmt > 0 ? ((disbursedThisMonth - lastMonthAmt) / lastMonthAmt) * 100 : 0.0;

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Reports data calculated', {
        portfolioHealth: {
          activeLoansCount,
          totalOutstanding,
          npaRate: Math.round(npaRate * 10) / 10,
          loansAtRisk,
          delinquencyAging: [
            { bucket: "Current", count: delCurrent.count, amount: delCurrent.amount },
            { bucket: "1-30 Days", count: del1to30.count, amount: del1to30.amount },
            { bucket: "31-60 Days", count: del31to60.count, amount: del31to60.amount },
            { bucket: "61-90 Days", count: del61to90.count, amount: del61to90.amount },
            { bucket: "90+ Days", count: del90plus.count, amount: del90plus.amount }
          ],
          riskDistribution: [
            { type: "Low Risk", count: riskLow.count, amount: riskLow.amount },
            { type: "Medium Risk", count: riskMedium.count, amount: riskMedium.amount },
            { type: "High Risk", count: riskHigh.count, amount: riskHigh.amount }
          ],
          migrations: [
            { grade: "A", lastMonth: Math.round(gradeA * 0.95), thisMonth: gradeA, change: Math.round(gradeA * 0.05) },
            { grade: "B", lastMonth: Math.round(gradeB * 0.98), thisMonth: gradeB, change: Math.round(gradeB * 0.02) },
            { grade: "C", lastMonth: Math.round(gradeC * 1.02), thisMonth: gradeC, change: Math.round(gradeC * -0.02) },
            { grade: "D", lastMonth: Math.round(gradeD * 1.05), thisMonth: gradeD, change: Math.round(gradeD * -0.05) }
          ]
        },
        officerPerformance: {
          avgTAT: Math.round(avgTAT * 10) / 10,
          totalAppsProcessed: totalClosedApps,
          sendBackRate: Math.round(globalSendBackRate * 10) / 10,
          leaderboard
        },
        disbursementRevenue: {
          disbursedThisMonth,
          targetAchievementMTD: Math.min(Math.round(targetAchievementMTD), 100),
          expectedInterestRevenue,
          momGrowth: Math.round(momGrowth * 10) / 10,
          monthlyTrends,
          typeBreakdown
        }
      })
    );
  });

  // GET /api/v1/manager/applications/:id/suggest-rate
  suggestInterestRate = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const managerId = req.user!.userId;

    const manager = await prisma.bankEmployee.findUnique({
      where: { userId: managerId },
    });

    if (!manager) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Manager profile not found');
    }

    const application = await prisma.loanApplication.findUnique({
      where: { id },
      include: {
        loanProduct: true,
        documents: true,
        borrower: {
          include: {
            kycProfile: true,
          },
        },
      },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found');
    }

    const borrower = application.borrower;
    const creditScore = borrower?.kycProfile?.creditScore || 700;
    const riskScore = Math.max(0, Math.min(100, Math.round((900 - creditScore) / 6)));
    
    const profile = {
      loanType: application.loanProduct?.name || 'Personal Loan',
      amount: application.requestedAmount,
      creditScore: creditScore,
      incomeStability: borrower?.kycProfile?.occupation || 'Stable',
      repaymentHistory: 'Good',
      debtToIncomeRatio: borrower?.kycProfile?.existingDebts && borrower?.kycProfile?.monthlyIncome 
        ? borrower.kycProfile.existingDebts / borrower.kycProfile.monthlyIncome 
        : 0.35,
      existingLoans: borrower?.kycProfile?.existingDebts ? 1 : 0,
      riskScore: riskScore,
      productBaseRate: application.loanProduct?.interestRate || 8.0,
      penaltyRate: application.loanProduct?.penaltyRate || 2.0,
      documents: application.documents.map(d => ({
        documentType: d.documentType,
        name: d.name,
        documentUrl: d.documentUrl,
      })),
    };

    const aiSuggestion = await suggestInterestRateFromService(profile);

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Suggested rate generated', aiSuggestion)
    );
  });

  // ── Reassign application to a different officer ─────────────────────────
  reassignOfficer = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params; // application id
    const { newOfficerId } = req.body;
    const managerId = req.user!.userId;

    if (!newOfficerId) {
      res.status(HTTP_CODES.BAD_REQUEST).json(new ApiResponse(HTTP_CODES.BAD_REQUEST, 'newOfficerId is required', null));
      return;
    }

    const manager = await prisma.bankEmployee.findUnique({
      where: { userId: managerId },
    });
    if (!manager) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Manager not found');
    }

    // Find the application and ensure it belongs to the manager's branch
    const application = await prisma.loanApplication.findUnique({
      where: { id },
      include: {
        borrower: { include: { user: true } },
        loanProduct: true,
      }
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found');
    }

    // Verify manager permission
    const isEscalatedToManager = application.assignedManagerId === manager.id;
    const isSameBranch = application.ifscCode === manager.ifscCode;
    
    if (!isEscalatedToManager && !isSameBranch) {
      throw new ApiError(HTTP_CODES.FORBIDDEN, 'You do not have permission to reassign this application');
    }

    // Verify the new officer
    const newOfficer = await prisma.bankEmployee.findUnique({
      where: { id: newOfficerId },
      include: { user: true }
    });

    if (!newOfficer || newOfficer.role !== 'officer') {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Invalid new officer ID or the employee is not a loan officer');
    }

    // Don't allow assignment to officer in another branch unless it's a regional manager maybe, 
    // but for now let's just assert they are in the same branch or reporting to this manager.
    if (newOfficer.ifscCode !== manager.ifscCode) {
       throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Cannot assign to an officer outside your branch/purview');
    }

    // Reassign
    const updated = await prisma.loanApplication.update({
      where: { id },
      data: {
        assignedOfficerId: newOfficer.id,
      },
    });

    // Notify the new officer
    await createNotification({
      recipientId: newOfficer.userId,
      type: 'loan_update',
      title: 'New Application Assigned',
      message: `A loan application (APP-${application.id.slice(0, 8).toUpperCase()}) for ${application.borrower?.firstName || 'Borrower'} has been reassigned to you.`,
      recipientEmail: newOfficer.user.email,
      recipientName: newOfficer.name
    });

    auditService.log({
      action: 'loan_sent_back_to_officer',
      actorId: managerId,
      actorName: manager.name,
      actorRole: 'manager',
      entityType: 'loan_application',
      entityId: application.id,
      details: `Application reassigned from ${application.assignedOfficerId || 'None'} to ${newOfficer.id}`,
      req
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Application reassigned successfully', updated));
  });
}

export const applicationManagerController = new ApplicationManagerController();
