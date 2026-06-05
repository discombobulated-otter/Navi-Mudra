import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { ApplicationStatus, SanctionLetterStatus } from '@prisma/client';
import { uploadService } from '../upload/upload.service';
import { auditService } from '../audit/audit.service';
import { logger } from '../../config/logger';
import { sendSanctionLetterEmail } from '../../services/email.service';

export class ApplicationOfficerController {

  private async getSignedUrlSafe(key: string | null): Promise<string | null> {
    if (!key) return null;
    if (key.startsWith('http://') || key.startsWith('https://')) return key;
    try {
      return await uploadService.getS3SignedUrl(key);
    } catch (e) {
      return key;
    }
  }

  // GET /api/v1/officer/applications
  listApplications = asyncHandler(async (req: Request, res: Response) => {
    const officerId = req.user!.userId;

    const officer = await prisma.bankEmployee.findUnique({
      where: { userId: officerId },
    });

    if (!officer) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    // Applications assigned to this officer OR matching their branch
    const applications = await prisma.loanApplication.findMany({
      where: {
        OR: [
          { assignedOfficerId: officer.id },
          { ifscCode: officer.ifscCode },
        ],
        AND: [
          {
            OR: [
              { status: { in: ['submitted', 'under_review', 'escalated', 'approved', 'rejected', 'disbursed'] as ApplicationStatus[] } },
              { status: 'draft', assignedOfficerId: { not: null } }
            ]
          }
        ]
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
      new ApiResponse(HTTP_CODES.OK, 'Applications retrieved', applications)
    );
  });

  // GET /api/v1/officer/applications/:id
  getApplicationDetail = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const officerId = req.user!.userId;

    const officer = await prisma.bankEmployee.findUnique({
      where: { userId: officerId },
    });

    if (!officer) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    const application = await prisma.loanApplication.findFirst({
      where: {
        id,
        OR: [
          { assignedOfficerId: officer.id },
          { ifscCode: officer.ifscCode },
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
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found or not assigned to you');
    }

    // Resolve document URLs
    for (const doc of application.documents) {
      if (doc.documentUrl) {
        doc.documentUrl = (await this.getSignedUrlSafe(doc.documentUrl)) || doc.documentUrl;
      }
    }

    if (application.borrower?.kycProfile) {
      const kyc = application.borrower.kycProfile;

      // Decrypt secured fields for the officer to view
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
          id: `${kyc.id}-signature`,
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

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Application details retrieved', application)
    );
  });

  // POST /api/v1/officer/applications/:id/assess-risk
  assessRisk = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const officerId = req.user!.userId;

    const officer = await prisma.bankEmployee.findUnique({
      where: { userId: officerId },
    });

    if (!officer) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    const application = await prisma.loanApplication.findFirst({
      where: {
        id,
        OR: [
          { assignedOfficerId: officer.id },
          { ifscCode: officer.ifscCode },
        ],
      },
      include: {
        borrower: {
          include: { kycProfile: true },
        },
        loanProduct: true,
        documents: true,
      },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found or not assigned to you');
    }

    // If already calculated, return it
    if ((application as any).riskScore !== null && (application as any).aiRiskExplanation !== null) {
      return res.status(HTTP_CODES.OK).json(
        new ApiResponse(HTTP_CODES.OK, 'Risk assessment retrieved', {
          riskScore: (application as any).riskScore,
          explanation: (application as any).aiRiskExplanation
        })
      );
    }

    const kyc = application.borrower?.kycProfile;
    if (!kyc) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Borrower KYC profile is missing. Cannot assess risk.');
    }

    const creditScore = kyc.creditScore ?? 0;
    const monthlyIncome = kyc.monthlyIncome ?? 0;
    const existingDebts = kyc.existingDebts ?? 0;
    
    const rateForRisk = application.loanProduct.interestRate / 12 / 100;
    const nForRisk = application.tenureMonths;
    const emiForRisk = rateForRisk > 0
      ? application.requestedAmount * rateForRisk * Math.pow(1 + rateForRisk, nForRisk) / (Math.pow(1 + rateForRisk, nForRisk) - 1)
      : application.requestedAmount / nForRisk;
    
    const dtiRatio = monthlyIncome > 0 ? (existingDebts + emiForRisk) / monthlyIncome : 0.0;

    let incomeStability = "Low";
    if (monthlyIncome > 100000) incomeStability = "Very Stable";
    else if (monthlyIncome > 50000) incomeStability = "Stable";
    else if (monthlyIncome > 20000) incomeStability = "Variable";

    let creditLabel = "Poor";
    if (creditScore >= 750) creditLabel = "Excellent";
    else if (creditScore >= 700) creditLabel = "Good";
    else if (creditScore >= 650) creditLabel = "Fair";

    const aiDocs = application.documents.map(d => ({
      documentType: d.documentType,
      name: d.name || d.documentType,
      documentUrl: d.documentUrl
    }));

    const { assessRiskProfile } = require('../../services/ai.service');
    
    const assessment = await assessRiskProfile({
      loanType: application.loanType,
      amount: application.requestedAmount,
      creditScore,
      incomeStability,
      repaymentHistory: creditLabel,
      debtToIncomeRatio: dtiRatio,
      existingLoans: existingDebts > 0 ? 1 : 0,
      documents: aiDocs
    });

    await prisma.loanApplication.update({
      where: { id: application.id },
      data: {
        riskScore: assessment.riskScore,
        aiRiskExplanation: assessment.explanation
      } as any
    });

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Risk assessment generated', {
        riskScore: assessment.riskScore,
        explanation: assessment.explanation,
        aiFailed: assessment.aiFailed
      })
    );
  });


  // PATCH /api/v1/officer/applications/:id/escalate
  escalateToManager = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const { officerRemarks } = req.body;
    const officerId = req.user!.userId;

    const officer = await prisma.bankEmployee.findUnique({
      where: { userId: officerId },
    });

    if (!officer) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    const application = await prisma.loanApplication.findFirst({
      where: {
        id,
        OR: [
          { assignedOfficerId: officer.id },
          { ifscCode: officer.ifscCode },
        ],
      },
      include: { documents: true },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found or not assigned to you');
    }

    // Ensure all documents are verified before escalating
    const unverifiedDocs = application.documents.filter((doc: any) => !doc.verified);
    if (unverifiedDocs.length > 0) {
      throw new ApiError(
        HTTP_CODES.BAD_REQUEST,
        `Cannot escalate: ${unverifiedDocs.length} document(s) are not yet verified. Please verify all documents first.`
      );
    }

    // Find a manager from the same branch
    const appIfsc = application.ifscCode || officer.ifscCode;
    let manager = null;
    if (appIfsc) {
      manager = await prisma.bankEmployee.findFirst({
        where: { role: 'manager', ifscCode: appIfsc },
        orderBy: { managerApplications: { _count: 'asc' } },
        include: { user: true },
      });
    }
    if (!manager) {
      manager = await prisma.bankEmployee.findFirst({
        where: { role: 'manager' },
        orderBy: { managerApplications: { _count: 'asc' } },
        include: { user: true },
      });
    }

    const updated = await prisma.loanApplication.update({
      where: { id },
      data: {
        status: 'escalated' as ApplicationStatus,
        assignedOfficerId: officer.id,
        assignedManagerId: manager?.id || null,
        officerRemarks: officerRemarks || null,
      },
      include: {
        borrower: {
          include: {
            user: { select: { email: true, name: true } },
            kycProfile: true,
          },
        },
        loanProduct: true,
        documents: true,
      },
    });

    // Notify the borrower
    if (updated.borrower) {
      const { createNotification } = require('../../services/notification.service');
      await createNotification({
        recipientId: updated.borrower.userId,
        type: 'loan_update',
        title: 'Application Under Review',
        message: `Your loan application has been escalated for final approval.`,
        metadata: { applicationId: id } as any,
        recipientEmail: (updated.borrower.user as any).email,
        recipientName: (updated.borrower.user as any).name || updated.borrower.firstName,
      });
    }

    if (manager && (manager as any).user) {
      const { createNotification } = require('../../services/notification.service');
      await createNotification({
        recipientId: manager.userId,
        type: 'loan_update',
        title: 'Application Escalated',
        message: `Application (APP-${id.slice(0, 8).toUpperCase()}) has been escalated to you for final approval.`,
        metadata: { applicationId: id },
        recipientEmail: (manager as any).user.email,
        recipientName: manager.name,
      });
    }

    // Audit
    auditService.log({
      action: 'loan_escalated_to_manager',
      actorId: req.user!.userId,
      actorName: officer.name,
      actorRole: 'officer',
      entityType: 'application',
      entityId: id,
      entityRef: `APP-${id.slice(0, 8).toUpperCase()}`,
      details: `Application escalated to manager${officerRemarks ? `. Remarks: ${officerRemarks}` : ''}`,
      req,
    });

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Application escalated to manager', updated)
    );
  });

  // PATCH /api/v1/officer/applications/:id/send-back
  sendBackToBorrower = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const { officerRemarks } = req.body;
    const officerId = req.user!.userId;

    const officer = await prisma.bankEmployee.findUnique({
      where: { userId: officerId },
    });

    if (!officer) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    const application = await prisma.loanApplication.findFirst({
      where: {
        id,
        OR: [
          { assignedOfficerId: officer.id },
          { ifscCode: officer.ifscCode },
        ],
      },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found or not assigned to you');
    }

    // Send back to draft so borrower can edit and resubmit
    const updated = await prisma.loanApplication.update({
      where: { id },
      data: {
        status: 'draft' as ApplicationStatus,
        officerRemarks: officerRemarks || null,
      },
      include: {
        borrower: { include: { user: true } },
        loanProduct: true,
      },
    });

    // Notify the borrower
    if (updated.borrower) {
      const { createNotification } = require('../../services/notification.service');
      await createNotification({
        recipientId: updated.borrower.userId,
        type: 'loan_update',
        title: 'Application Returned',
        message: `Your loan application has been sent back for corrections. Remarks: ${officerRemarks || 'Please review and resubmit.'}`,
        metadata: { applicationId: id } as any,
        recipientEmail: updated.borrower.user.email,
        recipientName: updated.borrower.user.name || updated.borrower.firstName,
      });
    }

    // Audit
    auditService.log({
      action: 'loan_sent_back_to_borrower',
      actorId: req.user!.userId,
      actorName: officer.name,
      actorRole: 'officer',
      entityType: 'application',
      entityId: id,
      entityRef: `APP-${id.slice(0, 8).toUpperCase()}`,
      details: `Application returned to borrower${officerRemarks ? `. Remarks: ${officerRemarks}` : ''}`,
      req,
    });

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Application sent back to borrower', updated)
    );
  });

  // PATCH /api/v1/officer/applications/document/:id
  verifyApplicationDocument = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const { verified, remarks } = req.body;
    const officerId = req.user!.userId;

    const officer = await prisma.bankEmployee.findUnique({
      where: { userId: officerId },
    });

    if (!officer) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    let document: any = await prisma.loanDocument.findUnique({
      where: { id },
      include: { application: true },
    });
    
    let isKycDocument = false;
    let isSignature = false;
    let borrowerUserId: string | null = null;
    let applicationId: string | null = null;
    let documentType: string = '';

    if (!document) {
      if (id.endsWith('-signature')) {
        const kycProfileId = id.replace('-signature', '');
        const kycProfile = await prisma.kYCProfile.findUnique({
          where: { id: kycProfileId },
          include: { borrower: true }
        });
        
        if (!kycProfile) {
          throw new ApiError(HTTP_CODES.NOT_FOUND, 'Signature document not found');
        }
        
        isSignature = true;
        document = { id, kycProfileId };
        borrowerUserId = kycProfile.borrower.userId;
        documentType = 'signature';
        
        // Find assigned application
        const application = await prisma.loanApplication.findFirst({
          where: {
            borrowerId: kycProfile.borrower.id,
            OR: [
              { assignedOfficerId: officer.id },
              { ifscCode: officer.ifscCode }
            ]
          },
          orderBy: { createdAt: 'desc' }
        });
        if (!application) throw new ApiError(HTTP_CODES.FORBIDDEN, 'Not authorized');
        applicationId = application.id;
      } else {
        // It might be a KYCDocument
        const kycDoc = await prisma.kYCDocument.findUnique({
          where: { id },
          include: { kycProfile: { include: { borrower: true } } },
        });
        
        if (!kycDoc) {
          throw new ApiError(HTTP_CODES.NOT_FOUND, 'Document not found');
        }
        
        isKycDocument = true;
        document = kycDoc;
        borrowerUserId = kycDoc.kycProfile.borrower.userId;
        documentType = kycDoc.documentType;
        
        // Need to find the application assigned to this officer for this borrower
        const application = await prisma.loanApplication.findFirst({
          where: {
            borrowerId: kycDoc.kycProfile.borrower.id,
            OR: [
              { assignedOfficerId: officer.id },
              { ifscCode: officer.ifscCode }
            ]
          },
          orderBy: { createdAt: 'desc' }
        });
        
        if (!application) {
          throw new ApiError(HTTP_CODES.FORBIDDEN, 'Not authorized to verify this document');
        }
        applicationId = application.id;
      }
    } else {
      if (document.application.assignedOfficerId !== officer.id && document.application.ifscCode !== officer.ifscCode) {
        throw new ApiError(HTTP_CODES.FORBIDDEN, 'Not authorized to verify this document');
      }
      applicationId = document.applicationId;
      borrowerUserId = document.uploadedBy;
      documentType = document.documentType;
    }

    let updatedDocument: any;
    
    if (isSignature) {
      await prisma.kYCProfile.update({
        where: { id: document.kycProfileId },
        data: {
          overallStatus: verified === true ? 'verified' : 'reupload_required'
        }
      });
      updatedDocument = { id, verified, remarks };
    } else if (isKycDocument) {
      updatedDocument = await prisma.kYCDocument.update({
        where: { id },
        data: {
          verificationStatus: verified === true ? 'approved' : 'rejected',
          officerNotes: remarks || null,
          verifiedBy: officer.id,
          verifiedAt: new Date(),
          reuploadRequired: verified === false
        },
      });
      
      // Update the KYC profile status if needed
      if (verified === false) {
        await prisma.kYCProfile.update({
          where: { id: document.kycProfileId },
          data: { overallStatus: 'reupload_required' }
        });
      }
    } else {
      updatedDocument = await prisma.loanDocument.update({
        where: { id },
        data: {
          verified: verified === true,
          remarks: remarks || null,
          verifiedBy: officer.id
        },
      });
    }

    if (verified === false && applicationId) {
      const updatedApp = await prisma.loanApplication.update({
        where: { id: applicationId },
        data: {
          status: 'draft',
          officerRemarks: `Please resubmit document: ${documentType}. Remarks: ${remarks || ''}`,
        },
        include: { borrower: { include: { user: true } } },
      });

      if (updatedApp.borrower) {
        const { createNotification } = require('../../services/notification.service');
        await createNotification({
          recipientId: updatedApp.borrower.userId,
          type: 'loan_update',
          title: 'Action Required: Document Resubmission',
          message: `Your loan application requires attention. Please resubmit your ${documentType}. Remarks: ${remarks || 'Review required.'}`,
          metadata: { applicationId: updatedApp.id } as any,
          recipientEmail: updatedApp.borrower.user.email,
          recipientName: updatedApp.borrower.user.name || updatedApp.borrower.firstName,
        });
      }
    }

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Document status updated', updatedDocument)
    );
  });

  // POST /api/v1/officer/applications/:id/sanction
  generateSanctionLetter = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const { sanctionAmount, sanctionInterestRate, tenureMonths } = req.body;
    const officerId = req.user!.userId;

    const officer = await prisma.bankEmployee.findUnique({
      where: { userId: officerId },
    });

    if (!officer) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    const application = await prisma.loanApplication.findFirst({
      where: {
        id,
        OR: [
          { assignedOfficerId: officer.id },
          { ifscCode: officer.ifscCode },
        ],
      },
      include: {
        borrower: {
          include: {
            user: true,
          }
        },
        loanProduct: true,
      }
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found or not assigned to you');
    }

    if (!application.borrower || !application.borrowerId) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Application is not associated with a valid borrower');
    }

    // Verify application status is approved
    if (application.status !== 'approved') {
      throw new ApiError(
        HTTP_CODES.BAD_REQUEST,
        'Sanction letter cannot be generated until the manager approves the application'
      );
    }

    // Calculate EMI, total repayable, etc.
    const amount = Number(sanctionAmount || application.requestedAmount);
    const rate = Number(sanctionInterestRate || application.loanProduct.interestRate);
    const tenure = Number(tenureMonths || application.tenureMonths);

    const r = (rate / 100.0) / 12.0;
    const emi = r > 0
      ? (amount * r * Math.pow(1 + r, tenure)) / (Math.pow(1 + r, tenure) - 1)
      : amount / tenure;

    const totalRepayable = emi * tenure;
    const fee = application.loanProduct.processingFee
      ? (application.loanProduct.processingFee / 100.0) * amount
      : 0.01 * amount;

    // Create SanctionLetter
    const sanctionLetter = await prisma.sanctionLetter.create({
      data: {
        applicationId: application.id,
        borrowerId: application.borrowerId!,
        sanctionAmount: amount,
        sanctionInterestRate: rate,
        tenureMonths: tenure,
        monthlyEmi: emi,
        totalRepayableAmount: totalRepayable,
        processingFee: fee,
        sanctionDate: new Date(),
        validUntilDate: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000), // 7 days
        status: 'sent' as SanctionLetterStatus,
        sentAt: new Date(),
        pdfUrl: `https://lms-files-bucket.s3.amazonaws.com/letters/sanction-${application.id}.pdf`
      }
    });

    // Transit application status to 'sanctioned'
    await prisma.loanApplication.update({
      where: { id: application.id },
      data: {
        status: 'sanctioned' as ApplicationStatus,
      }
    });

    // Notify borrower
    await prisma.notification.create({
      data: {
        recipientId: application.borrower!.userId,
        type: 'loan_update',
        title: 'Sanction Letter Generated',
        message: `Your sanction letter for the ${application.loanType} loan is ready. Please review and accept.`,
        metadata: { sanctionLetterId: sanctionLetter.id, applicationId: id } as any,
      }
    });

    // Audit Log
    auditService.log({
      action: 'loan_approved',
      actorId: req.user!.userId,
      actorName: officer.name,
      actorRole: 'officer',
      entityType: 'sanction_letter',
      entityId: sanctionLetter.id,
      entityRef: `SL-${application.id.slice(0, 8).toUpperCase()}`,
      details: `Sanction letter generated by officer ${officer.name}. Amount: ₹${amount}, Rate: ${rate}%, Tenure: ${tenure} months.`,
      req
    });

    // Send email to borrower
    if (application.borrower && application.borrower.user) {
      try {
        await sendSanctionLetterEmail(
          application.borrower.user.email,
          `${application.borrower.firstName} ${application.borrower.lastName}`,
          application.loanType,
          amount,
          rate,
          tenure,
          emi,
          fee,
          sanctionLetter.pdfUrl || undefined
        );
      } catch (emailErr) {
        logger.warn({ applicationId: sanctionLetter.applicationId }, 'Failed to send sanction letter email');
      }
    }

    res.status(HTTP_CODES.CREATED).json(
      new ApiResponse(HTTP_CODES.CREATED, 'Sanction letter generated successfully', sanctionLetter)
    );
  });

  // PATCH /api/v1/officer/applications/:id/save-local-risk
  saveLocalRiskAssessment = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const { explanation } = req.body;
    const officerId = req.user!.userId;

    const officer = await prisma.bankEmployee.findUnique({
      where: { userId: officerId },
    });

    if (!officer) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    const application = await prisma.loanApplication.findFirst({
      where: {
        id,
        OR: [
          { assignedOfficerId: officer.id },
          { ifscCode: officer.ifscCode },
        ],
      },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found or not assigned to you');
    }

    await prisma.loanApplication.update({
      where: { id: application.id },
      data: {
        aiRiskExplanation: explanation
      } as any
    });

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Local risk assessment saved', null)
    );
  });
}

export const applicationOfficerController = new ApplicationOfficerController();
