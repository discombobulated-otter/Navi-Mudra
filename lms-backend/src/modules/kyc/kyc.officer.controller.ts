import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { uploadService } from '../upload/upload.service';
import { KYCProfileStatus, KYCDocumentStatus } from '@prisma/client';
import { auditService } from '../audit/audit.service';

export class KycOfficerController {
  
  private async getSignedUrlSafe(key: string | null): Promise<string | null> {
    if (!key) return null;
    if (key.startsWith('http://') || key.startsWith('https://')) return key;
    try {
      return await uploadService.getS3SignedUrl(key);
    } catch (e) {
      return key;
    }
  }

  // GET /api/v1/officer/kyc
  listAssignedKYC = asyncHandler(async (req: Request, res: Response) => {
    const officerId = req.user!.userId; 
    
    const officer = await prisma.bankEmployee.findUnique({
      where: { userId: officerId },
    });

    if (!officer) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    // Return all KYCs for the officer's branch (IFSC on KYCProfile) or assigned explicitly
    const kycProfiles = await prisma.kYCProfile.findMany({
      where: { 
        OR: [
          { ifscCode: officer.ifscCode },
          { officerAssignedId: officer.id }
        ]
      },
      include: {
        borrower: {
          include: {
            user: { select: { email: true } },
          }
        },
        documents: true,
      },
      orderBy: { updatedAt: 'desc' }
    });

    const resolvedProfiles = await Promise.all(
      kycProfiles.map(async (profile) => {
        if (profile.userPhotoUrl) {
          profile.userPhotoUrl = (await this.getSignedUrlSafe(profile.userPhotoUrl)) || profile.userPhotoUrl;
        }
        if (profile.digitalSignatureUrl) {
          profile.digitalSignatureUrl = (await this.getSignedUrlSafe(profile.digitalSignatureUrl)) || profile.digitalSignatureUrl;
        }
        if (profile.documents) {
          for (const doc of profile.documents) {
            if (doc.documentUrl) {
              doc.documentUrl = (await this.getSignedUrlSafe(doc.documentUrl)) || doc.documentUrl;
            }
          }
        }
        return profile;
      })
    );

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Assigned KYC profiles retrieved', resolvedProfiles));
  });

  // GET /api/v1/officer/kyc/:kycId
  getKYCDetails = asyncHandler(async (req: Request, res: Response) => {
    const { kycId } = req.params;
    const officerId = req.user!.userId;

    const officer = await prisma.bankEmployee.findUnique({
      where: { userId: officerId },
    });

    if (!officer) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    const profile = await prisma.kYCProfile.findFirst({
      where: { 
        id: kycId,
        OR: [
          { officerAssignedId: officer.id },
          { ifscCode: officer.ifscCode }
        ]
      },
      include: {
        borrower: {
          include: {
            user: { select: { email: true } }
          }
        },
        documents: true,
      },
    });

    if (!profile) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'KYC Profile not found or not assigned to you');
    }

    // Resolve URLs
    if (profile.userPhotoUrl) {
      profile.userPhotoUrl = (await this.getSignedUrlSafe(profile.userPhotoUrl)) || profile.userPhotoUrl;
    }
    if (profile.digitalSignatureUrl) {
      profile.digitalSignatureUrl = (await this.getSignedUrlSafe(profile.digitalSignatureUrl)) || profile.digitalSignatureUrl;
    }
    
    if (profile.documents) {
      for (const doc of profile.documents) {
        if (doc.documentUrl) {
          doc.documentUrl = (await this.getSignedUrlSafe(doc.documentUrl)) || doc.documentUrl;
        }
      }
    }

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'KYC Profile details retrieved', profile));
  });

  // PATCH /api/v1/officer/kyc/document/:documentId
  updateDocumentStatus = asyncHandler(async (req: Request, res: Response) => {
    const { documentId } = req.params;
    const { verificationStatus, officerNotes } = req.body; // e.g. "verified" or "rejected"
    const officerId = req.user!.userId;

    const officer = await prisma.bankEmployee.findUnique({
      where: { userId: officerId },
    });

    if (!officer) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    // Ensure the document belongs to a KYC profile assigned to this officer (by ID or IFSC)
    const document = await prisma.kYCDocument.findFirst({
      where: { id: documentId },
      include: { 
        kycProfile: {
          include: { borrower: { include: { user: true } } }
        } 
      }
    });

    if (!document) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Document not found');
    }

    const isAssigned = document.kycProfile.officerAssignedId === officer.id;
    const isSameBranch = document.kycProfile.ifscCode && document.kycProfile.ifscCode === officer.ifscCode;
    if (!isAssigned && !isSameBranch) {
      throw new ApiError(HTTP_CODES.FORBIDDEN, 'Not authorized to update this document');
    }

    // Auto-assign officer if not yet assigned
    if (!document.kycProfile.officerAssignedId && isSameBranch) {
      await prisma.kYCProfile.update({
        where: { id: document.kycProfileId },
        data: { officerAssignedId: officer.id },
      });
    }

    const updatedDocument = await prisma.kYCDocument.update({
      where: { id: documentId },
      data: {
        verificationStatus: verificationStatus as KYCDocumentStatus,
        officerNotes,
        verifiedBy: officer.id,
        verifiedAt: new Date(),
        reuploadRequired: verificationStatus === 'rejected',
      },
    });

    if (verificationStatus === 'rejected') {
      await prisma.kYCProfile.update({
        where: { id: document.kycProfileId },
        data: { overallStatus: 'reupload_required' },
      });

      const { createNotification } = require('../../services/notification.service');
      await createNotification({
        recipientId: document.kycProfile.borrower.userId,
        type: 'general',
        title: 'Document Re-upload Required',
        message: `Your document (${document.documentType}) was rejected. Notes: ${officerNotes || 'Please upload a clearer version.'}`,
        recipientEmail: (document as any).kycProfile.borrower.user.email,
        recipientName: (document as any).kycProfile.borrower.user.name || (document as any).kycProfile.borrower.firstName,
      });
    } else if (verificationStatus === 'approved') {
      // Check if all documents for this profile are now approved
      const allDocs = await prisma.kYCDocument.findMany({
        where: { kycProfileId: document.kycProfileId },
      });
      
      const allApproved = allDocs.every(d => d.verificationStatus === 'approved');
      
      if (allApproved) {
        await prisma.kYCProfile.update({
          where: { id: document.kycProfileId },
          data: {
            overallStatus: 'verified',
            verifiedAt: new Date(),
          },
        });

        const { createNotification } = require('../../services/notification.service');
        await createNotification({
          recipientId: document.kycProfile.borrower.userId,
          type: 'general',
          title: 'KYC Approved',
          message: 'All your KYC documents have been successfully verified.',
          recipientEmail: (document as any).kycProfile.borrower.user.email,
          recipientName: (document as any).kycProfile.borrower.user.name || (document as any).kycProfile.borrower.firstName,
        });
      }
    }

    // Audit
    const auditAction = verificationStatus === 'approved' ? 'kyc_document_verified' : 'kyc_document_rejected';
    auditService.log({
      action: auditAction,
      actorId: req.user!.userId,
      actorName: officer.name,
      actorRole: 'officer',
      entityType: 'kyc',
      entityId: document.kycProfileId,
      entityRef: `KYC-DOC-${documentId.slice(0, 8).toUpperCase()}`,
      details: `Document type: ${document.documentType}. Status set to: ${verificationStatus}${officerNotes ? `. Notes: ${officerNotes}` : ''}`,
      req,
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Document status updated', updatedDocument));
  });

  // PATCH /api/v1/officer/kyc/:kycId/status
  updateKYCStatus = asyncHandler(async (req: Request, res: Response) => {
    const { kycId } = req.params;
    const { status } = req.body; // e.g. "verified" or "reuploadRequired"
    const officerId = req.user!.userId;

    const officer = await prisma.bankEmployee.findUnique({
      where: { userId: officerId },
    });

    if (!officer) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    const profile = await prisma.kYCProfile.findFirst({
      where: { 
        id: kycId,
        OR: [
          { officerAssignedId: officer.id },
          { ifscCode: officer.ifscCode }
        ]
      },
      include: {
        borrower: { include: { user: true } }
      }
    });

    if (!profile) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'KYC Profile not found or not assigned to you');
    }

    // Auto-assign officer if not yet assigned
    if (!profile.officerAssignedId) {
      await prisma.kYCProfile.update({
        where: { id: kycId },
        data: { officerAssignedId: officer.id },
      });
    }

    const updatedProfile = await prisma.kYCProfile.update({
      where: { id: kycId },
      data: {
        overallStatus: status as KYCProfileStatus,
        verifiedAt: status === 'verified' ? new Date() : null,
      },
    });

    const { createNotification } = require('../../services/notification.service');

    if (status === 'verified') {
      // Auto-approve any documents that were left pending when the whole profile is approved
      await prisma.kYCDocument.updateMany({
        where: { kycProfileId: kycId, verificationStatus: 'pending' },
        data: { verificationStatus: 'approved', verifiedAt: new Date(), verifiedBy: officer.id },
      });

      await createNotification({
        recipientId: profile.borrower.userId,
        type: 'general',
        title: 'KYC Approved',
        message: 'Your KYC documents have been successfully verified.',
        recipientEmail: (profile as any).borrower.user.email,
        recipientName: (profile as any).borrower.user.name || (profile as any).borrower.firstName,
      });
    } else if (status === 'reupload_required') {
      // Notify borrower that documents need re-upload
      const rejectedDocs = await prisma.kYCDocument.findMany({
        where: { kycProfileId: kycId, verificationStatus: 'rejected' },
      });
      const docNames = rejectedDocs.map(d => d.documentType).join(', ');

      await createNotification({
        recipientId: profile.borrower.userId,
        type: 'general',
        title: 'KYC Documents Need Re-upload',
        message: `Some of your KYC documents require re-upload: ${docNames || 'Please check your KYC status.'}`,
        recipientEmail: (profile as any).borrower.user.email,
        recipientName: (profile as any).borrower.user.name || (profile as any).borrower.firstName,
      });
    }

    // Audit
    const kycAuditAction =
      status === 'verified' ? 'kyc_approved' :
      status === 'rejected' ? 'kyc_rejected' : 'kyc_reupload_required';
    auditService.log({
      action: kycAuditAction,
      actorId: req.user!.userId,
      actorName: officer.name,
      actorRole: 'officer',
      entityType: 'kyc',
      entityId: kycId,
      entityRef: `KYC-${kycId.slice(0, 8).toUpperCase()}`,
      details: `KYC profile status set to: ${status}`,
      req,
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'KYC Profile status updated', updatedProfile));
  });
}

export const kycOfficerController = new KycOfficerController();
