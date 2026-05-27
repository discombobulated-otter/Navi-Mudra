import { prisma } from '../../config/prisma';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { uploadService } from '../upload/upload.service';

export class OfficerKycService {
  private async getSignedUrlSafe(key: string | null): Promise<string | null> {
    if (!key) return null;
    if (key.startsWith('http://') || key.startsWith('https://')) return key;
    try {
      return await uploadService.getS3SignedUrl(key);
    } catch (e) {
      return key;
    }
  }

  async getOfficerBankEmployee(userEmail: string) {
    const employee = await prisma.bankEmployee.findUnique({
      where: { email: userEmail },
    });

    if (!employee) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee record not found for this user');
    }

    return employee;
  }

  async getAssignedSubmissions(officerEmail: string) {
    const officer = await this.getOfficerBankEmployee(officerEmail);

    const submissions = await prisma.kYCProfile.findMany({
      where: { officerAssignedId: officer.id },
      include: {
        borrower: {
          select: {
            firstName: true,
            lastName: true,
            phone: true,
          },
        },
        documents: true,
      },
      orderBy: { createdAt: 'desc' },
    });

    // Generate signed URLs for userPhotoUrl
    const result = await Promise.all(
      submissions.map(async (submission) => {
        const userPhotoUrl = await this.getSignedUrlSafe(submission.userPhotoUrl);
        return {
          ...submission,
          userPhotoUrl: userPhotoUrl || submission.userPhotoUrl,
        };
      })
    );

    return result;
  }

  async getSubmissionDetail(officerEmail: string, kycProfileId: string) {
    const officer = await this.getOfficerBankEmployee(officerEmail);

    const submission = await prisma.kYCProfile.findFirst({
      where: {
        id: kycProfileId,
        officerAssignedId: officer.id,
      },
      include: {
        borrower: {
          include: {
            user: {
              select: {
                email: true,
              },
            },
          },
        },
        documents: true,
      },
    });

    if (!submission) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'KYC submission not found or not assigned to you');
    }

    // Generate signed URLs for profile photos
    const userPhotoUrl = await this.getSignedUrlSafe(submission.userPhotoUrl);
    const digitalSignatureUrl = await this.getSignedUrlSafe(submission.digitalSignatureUrl);

    // Generate signed URLs for all documents
    const documents = await Promise.all(
      submission.documents.map(async (doc) => {
        const documentUrl = await this.getSignedUrlSafe(doc.documentUrl);
        return {
          ...doc,
          documentUrl: documentUrl || doc.documentUrl,
        };
      })
    );

    return {
      ...submission,
      userPhotoUrl: userPhotoUrl || submission.userPhotoUrl,
      digitalSignatureUrl: digitalSignatureUrl || submission.digitalSignatureUrl,
      documents,
    };
  }

  async verifyDocument(
    officerEmail: string,
    documentId: string,
    action: 'approved' | 'rejected',
    notes?: string
  ) {
    const officer = await this.getOfficerBankEmployee(officerEmail);

    const document = await prisma.kYCDocument.findUnique({
      where: { id: documentId },
      include: {
        kycProfile: true,
      },
    });

    if (!document) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Document not found');
    }

    // Verify the document belongs to a KYC profile assigned to this officer
    if (document.kycProfile.officerAssignedId !== officer.id) {
      throw new ApiError(HTTP_CODES.FORBIDDEN, 'You are not assigned to this KYC submission');
    }

    const updatedDocument = await prisma.kYCDocument.update({
      where: { id: documentId },
      data: {
        verificationStatus: action,
        verifiedBy: officer.id,
        officerNotes: notes || null,
        verifiedAt: new Date(),
        reuploadRequired: action === 'rejected',
      },
    });

    return updatedDocument;
  }

  async completeKYCReview(
    officerEmail: string,
    kycProfileId: string,
    status: 'verified' | 'rejected' | 'reupload_required'
  ) {
    const officer = await this.getOfficerBankEmployee(officerEmail);

    const kycProfile = await prisma.kYCProfile.findUnique({
      where: { id: kycProfileId },
    });

    if (!kycProfile) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'KYC profile not found');
    }

    // Validate that the officer is assigned to this KYC profile
    if (kycProfile.officerAssignedId !== officer.id) {
      throw new ApiError(HTTP_CODES.FORBIDDEN, 'You are not assigned to this KYC submission');
    }

    const updatedProfile = await prisma.kYCProfile.update({
      where: { id: kycProfileId },
      data: {
        overallStatus: status,
        verifiedAt: status === 'verified' ? new Date() : null,
      },
    });

    return updatedProfile;
  }

  async getDocumentUrl(officerEmail: string, documentId: string) {
    const officer = await this.getOfficerBankEmployee(officerEmail);

    const document = await prisma.kYCDocument.findUnique({
      where: { id: documentId },
      include: {
        kycProfile: true,
      },
    });

    if (!document) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Document not found');
    }

    // Validate the document belongs to a KYC profile assigned to this officer
    if (document.kycProfile.officerAssignedId !== officer.id) {
      throw new ApiError(HTTP_CODES.FORBIDDEN, 'You are not assigned to this KYC submission');
    }

    const signedUrl = await this.getSignedUrlSafe(document.documentUrl);
    return signedUrl;
  }
}

export const officerKycService = new OfficerKycService();
