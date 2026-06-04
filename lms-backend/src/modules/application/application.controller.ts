import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { ApplicationStatus } from '@prisma/client';
import { auditService } from '../audit/audit.service';
import { uploadService } from '../upload/upload.service';
import { randomUUID } from 'crypto';
import { suggestInterestRate as suggestInterestRateFromService } from '../../services/ai.service';

// Helper function to build tracking steps dynamically based on status
const getTrackingSteps = (app: any) => {
  const { status, requestedAmount, loanType, applicationDate, approvalDate, disbursementDate, updatedAt, officerRemarks, managerRemarks, rejectionReason } = app;

  const steps: any[] = [];
  const reqAmount = requestedAmount || 0;

  // Format loan type name nicely (e.g. "home" -> "Home")
  const typeStr = (loanType || 'Home').charAt(0).toUpperCase() + (loanType || 'Home').slice(1).toLowerCase();

  const wasSubmitted = status !== 'draft' || applicationDate !== null;

  // Step 1: Application submitted
  const step1Status = wasSubmitted ? 'completed' : 'pending';
  const step1Date = wasSubmitted ? (applicationDate || app.createdAt) : null;
  steps.push({
    id: randomUUID(),
    title: 'Application submitted',
    description: `Your application for a ₹${reqAmount.toLocaleString('en-IN')} ${typeStr} Loan has been received successfully.`,
    status: step1Status,
    date: step1Date
  });

  // Step 2: Document verification by loan officer
  let step2Status = 'pending';
  let step2Date = null;
  let step2Desc = 'Pending document upload and verification.';
  if (wasSubmitted) {
    if (status === 'draft') {
      // Returned to borrower for corrections
      step2Status = 'inProgress';
      step2Desc = `Corrections required by officer: ${officerRemarks || 'Please edit the form and resubmit.'}`;
      step2Date = updatedAt;
    } else if (status === 'submitted') {
      step2Status = 'inProgress';
      step2Desc = 'Loan officer is verifying your uploaded documents.';
    } else {
      step2Status = 'completed';
      // Verification date (updatedAt or 1 day after submission)
      const baseDate = step1Date ? new Date(step1Date) : new Date();
      step2Date = status === 'under_review' ? updatedAt : new Date(baseDate.getTime() + 24 * 60 * 60 * 1000);
      step2Desc = 'Verification of your identity proofs, income proofs, and bank statements is complete.';
    }
  }
  steps.push({
    id: randomUUID(),
    title: 'Document verification by loan officer',
    description: step2Desc,
    status: step2Status,
    date: step2Date
  });

  // Step 4: Loan Disbursal
  let step4Status = 'pending';
  let step4Date = null;
  let step4Desc = 'Direct bank transfer of approved funds to your registered account.';
  if (status === 'approved') {
    step4Status = 'inProgress';
    step4Desc = 'Direct bank transfer of approved funds is in progress.';
  } else if (status === 'disbursed') {
    step4Status = 'completed';
    step4Date = disbursementDate || updatedAt;
    step4Desc = 'Direct bank transfer of approved funds to your registered account is complete.';
  } else if (status === 'rejected') {
    step4Desc = 'Disbursal cancelled due to application rejection.';
  }
  steps.push({
    id: randomUUID(),
    title: 'Loan Disbursal',
    description: step4Desc,
    status: step4Status,
    date: step4Date
  });

  return steps;
};

export class ApplicationController {
  private async getSignedUrlSafe(key: string | null): Promise<string | null> {
    if (!key) return null;
    try {
      if (key.startsWith('http')) return key;
      const { s3Service } = require('../../services/aws.service');
      return await s3Service.getSignedUrl(key);
    } catch (error) {
      console.error('Error generating signed URL:', error);
      return key;
    }
  }

  getApplications = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
      include: { kycProfile: { include: { documents: true } } },
    });

    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    const applications = await prisma.loanApplication.findMany({
      where: { borrowerId: borrower.id },
      include: {
        documents: true,
        loanProduct: {
          include: {
            requiredDocuments: true,
            formTemplate: {
              include: {
                pages: {
                  include: {
                    fields: true,
                  },
                },
              },
            },
          },
        },
      },
    });

    const { decrypt } = require('../../utils/crypto');

    let kycDocsToInject: any[] = [];
    if (borrower.kycProfile) {
      const kyc = borrower.kycProfile;
      const hasLivePhotoDoc = kyc.documents?.some((d: any) => d.documentType === 'live_photo' || d.documentType === 'Live Photograph');
      if (kyc.userPhotoUrl && !hasLivePhotoDoc) {
        kycDocsToInject.push({
          id: randomUUID(),
          documentType: 'live_photo',
          name: 'Live Photo',
          documentUrl: (await this.getSignedUrlSafe(kyc.userPhotoUrl)) || kyc.userPhotoUrl,
          uploadedBy: userId,
          uploadedAt: kyc.updatedAt,
          verified: kyc.overallStatus === 'verified',
          verifiedBy: kyc.officerAssignedId,
          remarks: null
        });
      }
      const hasSignatureDoc = kyc.documents?.some((d: any) => d.documentType === 'signature' || d.documentType === 'Digital Signature');
      if (kyc.digitalSignatureUrl && !hasSignatureDoc) {
        kycDocsToInject.push({
          id: randomUUID(),
          documentType: 'signature',
          name: 'Digital Signature',
          documentUrl: (await this.getSignedUrlSafe(kyc.digitalSignatureUrl)) || kyc.digitalSignatureUrl,
          uploadedBy: userId,
          uploadedAt: kyc.updatedAt,
          verified: kyc.overallStatus === 'verified',
          verifiedBy: kyc.officerAssignedId,
          remarks: null
        });
      }
      if (kyc.documents) {
        for (const doc of kyc.documents) {
          kycDocsToInject.push({
            id: doc.id,
            documentType: doc.documentType,
            name: doc.filename || doc.documentType,
            documentUrl: (await this.getSignedUrlSafe(doc.documentUrl)) || doc.documentUrl,
            uploadedBy: userId,
            uploadedAt: doc.uploadedAt,
            verified: doc.verificationStatus === 'approved',
            verifiedBy: doc.verifiedBy,
            remarks: null
          });
        }
      }
    }

    const applicationsWithTracking = await Promise.all(applications.map(async app => {
      // Process application specific documents
      for (const doc of app.documents) {
        if (doc.documentUrl) {
          doc.documentUrl = (await this.getSignedUrlSafe(doc.documentUrl)) || doc.documentUrl;
        }
      }

      const appDocs = [...app.documents];
      for (const kycDoc of kycDocsToInject) {
        appDocs.push({ ...kycDoc, applicationId: app.id });
      }

      return {
        ...app,
        documents: appDocs,
        trackingSteps: getTrackingSteps(app)
      };
    }));

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Applications retrieved successfully', applicationsWithTracking));
  });

  createApplication = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { productId, loanType, requestedAmount, tenureMonths, ifscCode } = req.body;

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
      include: { kycProfile: true },
    });

    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    let product = await prisma.loanProduct.findUnique({
      where: { id: productId },
    });

    if (!product && loanType) {
      product = await prisma.loanProduct.findFirst({
        where: { loanType: loanType }
      });
    }

    if (!product) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Loan product not found');
    }

    const reqAmount = Number(requestedAmount);
    const reqTenure = Number(tenureMonths);

    if (reqAmount < product.minimumAmount || reqAmount > product.maximumAmount) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, `Requested amount must be between ₹${product.minimumAmount} and ₹${product.maximumAmount}.`);
    }

    if (reqTenure < product.minimumTenure || reqTenure > product.maximumTenure) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, `Tenure must be between ${product.minimumTenure} and ${product.maximumTenure} months.`);
    }

    if (borrower.kycProfile) {
      const kyc = borrower.kycProfile;
      if (product.minimumCreditScore > 0 && (kyc.creditScore || 0) < product.minimumCreditScore) {
        throw new ApiError(HTTP_CODES.BAD_REQUEST, `Your credit score (${kyc.creditScore || 0}) does not meet the minimum requirement (${product.minimumCreditScore}) for this product.`);
      }
      if (product.minimumSalary > 0 && (kyc.monthlyIncome || 0) < product.minimumSalary) {
        throw new ApiError(HTTP_CODES.BAD_REQUEST, `Your monthly income (₹${kyc.monthlyIncome || 0}) does not meet the minimum requirement (₹${product.minimumSalary}) for this product.`);
      }
    }

    const existingApp = await prisma.loanApplication.findFirst({
      where: {
        borrowerId: borrower.id,
        loanType: product.loanType,
        status: { notIn: ['rejected', 'closed'] },
        OR: [
          { activeLoans: { none: {} } },
          { activeLoans: { some: { loanStatus: { notIn: ['closed', 'prepaid'] } } } }
        ]
      }
    });

    if (existingApp) {
      throw new ApiError(HTTP_CODES.CONFLICT, `You already have an active or pending application for a ${product.loanType} loan.`);
    }

    const application = await prisma.loanApplication.create({
      data: {
        borrowerId: borrower.id,
        loanProductId: product.id,
        loanType: product.loanType,
        requestedAmount: Number(requestedAmount),
        tenureMonths: Number(tenureMonths),
        status: 'draft' as ApplicationStatus,
        ifscCode: ifscCode || borrower.ifscCode,
      },
      include: {
        documents: true,
        loanProduct: true,
      },
    });

    // Audit: application created
    auditService.log({
      action: 'loan_application_created',
      actorId: userId,
      actorName: borrower.firstName + ' ' + borrower.lastName,
      actorRole: 'borrower',
      entityType: 'application',
      entityId: application.id,
      entityRef: `APP-${application.id.slice(0, 8).toUpperCase()}`,
      details: `${product.loanType} loan of ₹${requestedAmount} requested for ${tenureMonths} months`,
      req,
    });

    res.status(HTTP_CODES.CREATED).json(new ApiResponse(HTTP_CODES.CREATED, 'Application created successfully', {
      ...application,
      trackingSteps: getTrackingSteps(application)
    }));
  });

  updateApplication = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { id } = req.params;
    const { status, requestedAmount, tenureMonths } = req.body;

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
      include: { user: true, kycProfile: true },
    });

    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    const application = await prisma.loanApplication.findFirst({
      where: { id, borrowerId: borrower.id },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found');
    }

    let assignedOfficerId = application.assignedOfficerId;
    let assignedManagerId = application.assignedManagerId;

    if (status === 'submitted' && application.status !== 'submitted') {
      if (!borrower.kycProfile || borrower.kycProfile.overallStatus !== 'verified') {
        throw new ApiError(HTTP_CODES.FORBIDDEN, 'Your KYC must be verified by a loan officer before you can submit a loan application.');
      }

      const appIfsc = application.ifscCode || borrower.ifscCode;

      // ── Officer: prefer the officer who completed this borrower's KYC
      if (borrower.assignedLoanOfficerId) {
        assignedOfficerId = borrower.assignedLoanOfficerId;
      } else if (appIfsc) {
        // Fallback: branch load-balancing only when no KYC officer is set
        const officer = await prisma.bankEmployee.findFirst({
          where: { role: 'officer', ifscCode: appIfsc, status: 'active' },
          orderBy: { officerApplications: { _count: 'asc' } },
        });
        if (officer) assignedOfficerId = officer.id;
      }

      // ── Manager: always branch load-balanced
      if (appIfsc) {
        const manager = await prisma.bankEmployee.findFirst({
          where: { role: 'manager', ifscCode: appIfsc, status: 'active' },
          orderBy: { managerApplications: { _count: 'asc' } },
        });
        if (manager) assignedManagerId = manager.id;
      }
    }

    const updated = await prisma.loanApplication.update({
      where: { id },
      data: {
        ...(status && { status: status as ApplicationStatus }),
        ...(requestedAmount && { requestedAmount: Number(requestedAmount) }),
        ...(tenureMonths && { tenureMonths: Number(tenureMonths) }),
        ...(status === 'submitted' && { applicationDate: new Date() }),
        ...(assignedOfficerId && { assignedOfficerId }),
        ...(assignedManagerId && { assignedManagerId }),
      },
      include: {
        documents: true,
        loanProduct: true,
      },
    });

    if (status === 'submitted' && application.status !== 'submitted') {
      // Audit: application submitted
      auditService.log({
        action: 'loan_application_created',
        actorId: userId,
        actorName: borrower.firstName + ' ' + borrower.lastName,
        actorRole: 'borrower',
        entityType: 'application',
        entityId: application.id,
        entityRef: `APP-${application.id.slice(0, 8).toUpperCase()}`,
        details: `${updated.loanProduct.loanType} loan application submitted`,
        req,
      });

      const { createNotification } = require('../../services/notification.service');
      await createNotification({
        recipientId: userId,
        type: 'general',
        title: 'Application Submitted',
        message: `Your ${updated.loanProduct.loanType} loan application (APP-${application.id.slice(0, 8).toUpperCase()}) has been successfully submitted and is under review.`,
        metadata: { applicationId: application.id },
        recipientEmail: borrower.user.email,
        recipientName: borrower.user.name || borrower.firstName,
      });

      if (assignedOfficerId) {
        const officer = await prisma.bankEmployee.findUnique({
          where: { id: assignedOfficerId },
          include: { user: true },
        });
        if (officer && officer.user) {
          await createNotification({
            recipientId: officer.userId,
            type: 'loan_update',
            title: 'New Application Assigned',
            message: `A new ${updated.loanProduct.loanType} loan application (APP-${application.id.slice(0, 8).toUpperCase()}) has been assigned to you.`,
            metadata: { applicationId: application.id },
            recipientEmail: officer.user.email,
            recipientName: officer.name,
          });
        }
      }
    }

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Application updated successfully', {
      ...updated,
      trackingSteps: getTrackingSteps(updated)
    }));
  });

  addDocument = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { id } = req.params;
    const { documentType, name, documentUrl } = req.body;

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
    });

    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    const application = await prisma.loanApplication.findFirst({
      where: { id, borrowerId: borrower.id },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found');
    }

    // Check if document of this type already exists
    const existingDoc = await prisma.loanDocument.findFirst({
      where: { applicationId: id, documentType }
    });

    let document;
    if (existingDoc) {
      document = await prisma.loanDocument.update({
        where: { id: existingDoc.id },
        data: {
          name,
          documentUrl,
          uploadedBy: userId,
          verified: false, // Reset verification on new upload
          verifiedBy: null,
          remarks: null,
        }
      });
    } else {
      document = await prisma.loanDocument.create({
        data: {
          applicationId: id,
          documentType,
          name,
          documentUrl,
          uploadedBy: userId,
        },
      });
    }

    // Audit: document uploaded
    auditService.log({
      action: 'loan_document_uploaded',
      actorId: userId,
      actorName: borrower.firstName + ' ' + borrower.lastName,
      actorRole: 'borrower',
      entityType: 'application',
      entityId: id,
      entityRef: `APP-${id.slice(0, 8).toUpperCase()}`,
      details: `Document uploaded: ${name} (type: ${documentType})`,
      req,
    });

    res.status(HTTP_CODES.CREATED).json(new ApiResponse(HTTP_CODES.CREATED, 'Document added to application successfully', document));
  });
  deleteApplication = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { id } = req.params;

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
    });

    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    const application = await prisma.loanApplication.findFirst({
      where: { id, borrowerId: borrower.id },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found');
    }

    if (application.status !== 'draft') {
      throw new ApiError(HTTP_CODES.FORBIDDEN, 'Only draft applications can be deleted by the borrower.');
    }

    // Delete associated documents first
    await prisma.loanDocument.deleteMany({ where: { applicationId: id } });
    await prisma.loanApplication.delete({ where: { id } });

    auditService.log({
      action: 'loan_application_deleted' as any,
      actorId: userId,
      actorName: borrower.firstName + ' ' + borrower.lastName,
      actorRole: 'borrower',
      entityType: 'application',
      entityId: id,
      entityRef: `APP-${id.slice(0, 8).toUpperCase()}`,
      details: 'Draft application deleted by borrower',
      req,
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Draft application deleted successfully', {}));
  });

  // GET /api/v1/applications/:id/documents
  getApplicationDocuments = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { id } = req.params;

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
      include: {
        kycProfile: { include: { documents: true } }
      }
    });

    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    // Ensure the application belongs to this borrower
    const application = await prisma.loanApplication.findFirst({
      where: { id, borrowerId: borrower.id },
      include: { documents: true },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found');
    }

    const isApprovedState = ['approved', 'sanctioned', 'disbursed', 'active', 'closed'].includes(application.status);

    if (borrower.kycProfile) {
      const kyc = borrower.kycProfile;
      if (kyc.documents) {
        for (const doc of kyc.documents) {
          // Map KYCDocument to look like LoanDocument so it appears in the same UI list
          application.documents.push({
            id: doc.id,
            applicationId: application.id,
            documentType: doc.documentType,
            name: doc.filename || doc.documentType,
            documentUrl: doc.documentUrl,
            uploadedBy: application.borrowerId,
            uploadedAt: doc.uploadedAt,
            verified: isApprovedState || doc.verificationStatus === 'approved',
            verifiedBy: doc.verifiedBy,
            remarks: doc.officerNotes
          } as any);
        }
      }
      
      const hasLivePhotoDoc = kyc.documents?.some((d: any) => d.documentType === 'live_photo' || d.documentType === 'Live Photograph');
      if (kyc.userPhotoUrl && !hasLivePhotoDoc) {
        application.documents.push({
          id: randomUUID(),
          applicationId: application.id,
          documentType: 'live_photo',
          name: 'Live Photo',
          documentUrl: kyc.userPhotoUrl,
          uploadedBy: application.borrowerId,
          uploadedAt: kyc.updatedAt,
          verified: kyc.overallStatus === 'verified',
          verifiedBy: kyc.officerAssignedId,
          remarks: null
        } as any);
      }
      
      const hasSignatureDoc = kyc.documents?.some((d: any) => d.documentType === 'signature' || d.documentType === 'Digital Signature');
      if (kyc.digitalSignatureUrl && !hasSignatureDoc) {
        application.documents.push({
          id: randomUUID(),
          applicationId: application.id,
          documentType: 'signature',
          name: 'Digital Signature',
          documentUrl: kyc.digitalSignatureUrl,
          uploadedBy: application.borrowerId,
          uploadedAt: kyc.updatedAt,
          verified: kyc.overallStatus === 'verified',
          verifiedBy: kyc.officerAssignedId,
          remarks: null
        } as any);
      }
    }

    // Resolve signed S3 URLs for each document
    const resolvedDocs = await Promise.all(
      application.documents.map(async (doc) => {
        let url = doc.documentUrl;
        if (url) {
          let key = url;
          if (url.includes('.amazonaws.com/')) {
            key = url.split('.amazonaws.com/')[1].split('?')[0];
          }
          if (key && !key.startsWith('http://') && !key.startsWith('https://')) {
            try {
              url = await uploadService.getS3SignedUrl(key);
            } catch {
              // Fall back to raw url if signing fails
            }
          }
        }
        return { 
          ...doc, 
          documentUrl: url,
          verified: isApprovedState ? true : doc.verified
        };
      })
    );

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Application documents retrieved', resolvedDocs)
    );
  });

  dismissApplication = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { id } = req.params;

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
    });

    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    const application = await prisma.loanApplication.findFirst({
      where: { id, borrowerId: borrower.id, status: 'rejected' },
      include: { documents: true }
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Rejected application not found');
    }

    const currentRemarks = application.remarks || "";
    if (currentRemarks.includes("[DISMISSED]")) {
      return res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Application already dismissed', {
        ...application,
        trackingSteps: getTrackingSteps(application)
      }));
    }

    const updated = await prisma.loanApplication.update({
      where: { id },
      data: {
        remarks: currentRemarks ? `${currentRemarks} [DISMISSED]` : "[DISMISSED]",
      },
      include: {
        documents: true
      }
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Application dismissed from dashboard', {
      ...updated,
      trackingSteps: getTrackingSteps(updated)
    }));
  });

  // POST /api/v1/applications/suggest-rate
  suggestInterestRate = asyncHandler(async (req: Request, res: Response) => {
    const { productId, amount, documents } = req.body;
    const userId = req.user!.userId;

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
      include: {
        kycProfile: true,
      },
    });

    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    const loanProduct = await prisma.loanProduct.findUnique({
      where: { id: productId }
    });

    if (!loanProduct) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Loan product not found');
    }

    const creditScore = borrower.kycProfile?.creditScore || 700;
    const riskScore = Math.max(0, Math.min(100, Math.round((900 - creditScore) / 6)));
    
    const profile = {
      loanType: loanProduct.name,
      amount: Number(amount) || 0,
      creditScore: creditScore,
      incomeStability: borrower.kycProfile?.occupation || 'Stable',
      repaymentHistory: 'Good',
      debtToIncomeRatio: borrower.kycProfile?.existingDebts && borrower.kycProfile?.monthlyIncome 
        ? borrower.kycProfile.existingDebts / borrower.kycProfile.monthlyIncome 
        : 0.35,
      existingLoans: borrower.kycProfile?.existingDebts ? 1 : 0,
      riskScore: riskScore,
      productBaseRate: loanProduct.interestRate || 8.0,
      penaltyRate: loanProduct.penaltyRate || 2.0,
      documents: documents || [],
    };

    const aiSuggestion = await suggestInterestRateFromService(profile);

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Suggested rate generated', aiSuggestion)
    );
  });
}

export const applicationController = new ApplicationController();
