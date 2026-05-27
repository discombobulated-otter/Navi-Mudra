import { prisma } from '../../config/prisma';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { uploadService } from '../upload/upload.service';

export class KycService {
  private async getSignedUrlSafe(key: string | null): Promise<string | null> {
    if (!key) return null;
    if (key.startsWith('http://') || key.startsWith('https://')) return key;
    try {
      return await uploadService.getS3SignedUrl(key);
    } catch (e) {
      return key;
    }
  }

  async updateBorrowerProfile(userId: string, data: any) {
    // Find BorrowerProfile
    const profile = await prisma.borrowerProfile.findUnique({
      where: { userId },
    });

    if (!profile) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found. Please complete registration first.');
    }

    if (data.ifscCode) {
      const branchExists = await prisma.branch.findUnique({
        where: { ifscCode: data.ifscCode },
      });
      if (!branchExists) {
        throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Invalid Branch/IFSC code. Please select a valid branch configured by your administrator.');
      }
    }

    // Fields that belong to the BorrowerProfile table
    const borrowerFields = [
      'firstName', 'middleName', 'lastName', 'gender', 'dateOfBirth',
      'phone', 'educationQualification', 'nationality', 'ifscCode',
    ];

    // Fields that belong to the KYCProfile table
    const kycFields = [
      'occupation', 'companyName', 'panNumber', 'aadharNumber',
      'monthlyIncome', 'yearlyIncome', 'existingDebts', 'creditScore',
      'guardianName', 'guardianRelation', 'maritalStatus',
      'permanentAddressLine1', 'permanentAddressLine2', 'permanentCity',
      'permanentState', 'permanentPincode', 'permanentCountry',
      'currentAddressLine1', 'currentAddressLine2', 'currentCity',
      'currentState', 'currentPincode', 'currentCountry',
      'userPhotoUrl', 'digitalSignatureUrl', 'ifscCode',
    ];

    // Bucket incoming fields — silently drop unknown ones (id, userId, createdAt, etc.)
    const borrowerData: Record<string, any> = {};
    const kycData: Record<string, any> = {};
    for (const key of Object.keys(data)) {
      if (borrowerFields.includes(key)) borrowerData[key] = data[key];
      else if (kycFields.includes(key)) kycData[key] = data[key];
    }

    // Update BorrowerProfile only when relevant fields are present
    if (Object.keys(borrowerData).length > 0) {
      await prisma.borrowerProfile.update({ where: { userId }, data: borrowerData });
    }

    // Upsert KYCProfile with only KYC-specific fields
    const kycProfile = await prisma.kYCProfile.upsert({
      where: { borrowerId: profile.id },
      update: kycData,
      create: { borrowerId: profile.id, ...kycData },
    });

    if (kycProfile.userPhotoUrl) {
      kycProfile.userPhotoUrl = (await this.getSignedUrlSafe(kycProfile.userPhotoUrl)) || kycProfile.userPhotoUrl;
    }
    if (kycProfile.digitalSignatureUrl) {
      kycProfile.digitalSignatureUrl = (await this.getSignedUrlSafe(kycProfile.digitalSignatureUrl)) || kycProfile.digitalSignatureUrl;
    }

    return { ...profile, kycProfile };
  }

  async uploadDocument(userId: string, documentType: string, documentUrl: string, filename?: string) {
    const profile = await prisma.borrowerProfile.findUnique({
      where: { userId },
      include: { kycProfile: true },
    });

    if (!profile) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    let kycProfileId = profile.kycProfile?.id;

    if (!kycProfileId) {
      const newKyc = await prisma.kYCProfile.create({
        data: { borrowerId: profile.id },
      });
      kycProfileId = newKyc.id;
    }

    const document = await prisma.kYCDocument.create({
      data: {
        kycProfileId,
        documentType,
        documentUrl,
        filename,
      },
    });

    // Update KYC Profile status to submitted
    await prisma.kYCProfile.update({
      where: { id: kycProfileId },
      data: { overallStatus: 'submitted' },
    });

    await this.assignLoanOfficerIfNone(kycProfileId);

    if (document.documentUrl) {
      document.documentUrl = (await this.getSignedUrlSafe(document.documentUrl)) || document.documentUrl;
    }

    return document;
  }

  async reuploadDocument(userId: string, documentId: string, documentType: string, documentUrl: string, filename?: string) {
    const profile = await prisma.borrowerProfile.findUnique({
      where: { userId },
      include: { kycProfile: true },
    });

    if (!profile || !profile.kycProfile) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower or KYC profile not found');
    }

    const document = await prisma.kYCDocument.findFirst({
      where: {
        id: documentId,
        kycProfileId: profile.kycProfile.id,
      },
    });

    if (!document) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Document not found');
    }

    const updatedDocument = await prisma.kYCDocument.update({
      where: { id: documentId },
      data: {
        documentType,
        documentUrl,
        filename,
        verificationStatus: 'pending',
        reuploadRequired: false,
        officerNotes: null,
      },
    });

    // Update KYC Profile status to submitted
    await prisma.kYCProfile.update({
      where: { id: profile.kycProfile.id },
      data: { overallStatus: 'submitted' },
    });

    await this.assignLoanOfficerIfNone(profile.kycProfile.id);

    if (updatedDocument.documentUrl) {
      updatedDocument.documentUrl = (await this.getSignedUrlSafe(updatedDocument.documentUrl)) || updatedDocument.documentUrl;
    }

    return updatedDocument;
  }

  async getDocumentUrl(userId: string, documentId: string) {
    const profile = await prisma.borrowerProfile.findUnique({
      where: { userId },
      include: { kycProfile: true },
    });

    if (!profile || !profile.kycProfile) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower or KYC profile not found');
    }

    const document = await prisma.kYCDocument.findFirst({
      where: {
        id: documentId,
        kycProfileId: profile.kycProfile.id,
      },
    });

    if (!document) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Document not found');
    }

    const signedUrl = await this.getSignedUrlSafe(document.documentUrl);
    return signedUrl;
  }

  private async assignLoanOfficerIfNone(kycProfileId: string) {
    const kyc = await prisma.kYCProfile.findUnique({ where: { id: kycProfileId } });
    if (!kyc || kyc.officerAssignedId) return;

    let officer;

    if (kyc.ifscCode) {
      officer = await prisma.bankEmployee.findFirst({
        where: { role: 'officer', ifscCode: kyc.ifscCode },
        orderBy: {
          kycProfiles: {
            _count: 'asc',
          },
        },
      });
    }

    // Fallback: Find any loan officer if no IFSC match
    if (!officer) {
      officer = await prisma.bankEmployee.findFirst({
        where: { role: 'officer' },
        orderBy: {
          kycProfiles: {
            _count: 'asc',
          },
        },
      });
    }

    if (officer) {
      await prisma.kYCProfile.update({
        where: { id: kycProfileId },
        data: { officerAssignedId: officer.id },
      });
    }
  }
}

export const kycService = new KycService();
