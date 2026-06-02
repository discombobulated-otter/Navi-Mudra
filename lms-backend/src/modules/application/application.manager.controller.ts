import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { ApplicationStatus, ActiveLoanStatus, EMIStatus } from '@prisma/client';
import { uploadService } from '../upload/upload.service';
import { auditService } from '../audit/audit.service';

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

    return res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Officers retrieved successfully', officers));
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
      if (kyc.userPhotoUrl) {
        kyc.userPhotoUrl = (await this.getSignedUrlSafe(kyc.userPhotoUrl)) || kyc.userPhotoUrl;
      }
      if (kyc.digitalSignatureUrl) {
        kyc.digitalSignatureUrl = (await this.getSignedUrlSafe(kyc.digitalSignatureUrl)) || kyc.digitalSignatureUrl;
      }
      if (kyc.documents) {
        for (const doc of kyc.documents) {
          if (doc.documentUrl) {
            doc.documentUrl = (await this.getSignedUrlSafe(doc.documentUrl)) || doc.documentUrl;
          }
        }
      }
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
    await createNotification({
      recipientId: application.borrower.userId,
      type: 'disbursement',
      title: 'Loan Disbursed! 🎉',
      message: `Your loan of ₹${amount.toLocaleString('en-IN')} has been disbursed. Monthly EMI: ₹${Math.round(emiAmount).toLocaleString('en-IN')}.`,
      metadata: { applicationId: id, loanId: activeLoan.id } as any,
      recipientEmail: application.borrower.user.email,
      recipientName: application.borrower.user.name || application.borrower.firstName,
    });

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
    await createNotification({
      recipientId: application.borrower.userId,
      type: 'rejection',
      title: 'Loan Application Rejected',
      message: `Your loan application has been rejected. ${managerRemarks ? `Reason: ${managerRemarks}` : ''}`,
      metadata: { applicationId: id } as any,
      recipientEmail: application.borrower.user.email,
      recipientName: application.borrower.user.name || application.borrower.firstName,
    });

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
}

export const applicationManagerController = new ApplicationManagerController();
