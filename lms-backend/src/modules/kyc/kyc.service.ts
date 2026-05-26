import { prisma } from '../../config/prisma';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';

export class KycService {
  async updateBorrowerProfile(userId: string, data: any) {
    // Find BorrowerProfile
    let profile = await prisma.borrowerProfile.findUnique({
      where: { userId },
    });

    if (!profile) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found. Please complete registration first.');
    }

    // Upsert KYCProfile
    const kycProfile = await prisma.kYCProfile.upsert({
      where: { borrowerId: profile.id },
      update: data,
      create: {
        borrowerId: profile.id,
        ...data,
      },
    });

    return { ...profile, kycProfile };
  }

  async uploadDocument(userId: string, documentType: string, documentUrl: string) {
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
      },
    });

    // Update KYC Profile status to submitted
    await prisma.kYCProfile.update({
      where: { id: kycProfileId },
      data: { overallStatus: 'submitted' },
    });

    await this.assignLoanOfficerIfNone(kycProfileId);

    return document;
  }

  async reuploadDocument(userId: string, documentId: string, documentType: string, documentUrl: string) {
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

    return updatedDocument;
  }

  private async assignLoanOfficerIfNone(kycProfileId: string) {
    const kyc = await prisma.kYCProfile.findUnique({ where: { id: kycProfileId } });
    if (!kyc || kyc.officerAssignedId) return;

    // Find the loan officer with the least number of assigned KYC applications
    const officer = await prisma.bankEmployee.findFirst({
      where: { role: 'officer' },
      orderBy: {
        kycProfiles: {
          _count: 'asc',
        },
      },
    });

    if (officer) {
      await prisma.kYCProfile.update({
        where: { id: kycProfileId },
        data: { officerAssignedId: officer.id },
      });
    }
  }
}

export const kycService = new KycService();
