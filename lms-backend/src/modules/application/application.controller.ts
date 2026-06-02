import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { ApplicationStatus } from '@prisma/client';
import { auditService } from '../audit/audit.service';

export class ApplicationController {
  getApplications = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    
    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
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

    const applicationsWithTracking = applications.map(app => ({
      ...app,
      trackingSteps: []
    }));

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Applications retrieved successfully', applicationsWithTracking));
  });

  createApplication = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { productId, loanType, requestedAmount, tenureMonths, ifscCode } = req.body;

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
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
      trackingSteps: []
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
      trackingSteps: []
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
}

export const applicationController = new ApplicationController();
