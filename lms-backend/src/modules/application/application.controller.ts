import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { ApplicationStatus } from '@prisma/client';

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
      const appIfsc = application.ifscCode || borrower.ifscCode;
      
      let officer;
      if (appIfsc) {
        officer = await prisma.bankEmployee.findFirst({
          where: { role: 'officer', ifscCode: appIfsc },
          orderBy: { officerApplications: { _count: 'asc' } },
        });
      } else {
        officer = await prisma.bankEmployee.findFirst({
          where: { role: 'officer' },
          orderBy: { officerApplications: { _count: 'asc' } },
        });
      }
      if (officer) assignedOfficerId = officer.id;

      let manager;
      if (appIfsc) {
        manager = await prisma.bankEmployee.findFirst({
          where: { role: 'manager', ifscCode: appIfsc },
          orderBy: { managerApplications: { _count: 'asc' } },
        });
      } else {
        manager = await prisma.bankEmployee.findFirst({
          where: { role: 'manager' },
          orderBy: { managerApplications: { _count: 'asc' } },
        });
      }
      if (manager) assignedManagerId = manager.id;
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

    res.status(HTTP_CODES.CREATED).json(new ApiResponse(HTTP_CODES.CREATED, 'Document added to application successfully', document));
  });
}

export const applicationController = new ApplicationController();
