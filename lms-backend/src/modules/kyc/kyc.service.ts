import { prisma } from '../../config/prisma';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { uploadService } from '../upload/upload.service';
import { encrypt, decrypt } from '../../utils/crypto';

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

  private getRawS3Key(urlStr: string | null | undefined): string | null | undefined {
    if (!urlStr) return urlStr;
    if (!urlStr.startsWith('http://') && !urlStr.startsWith('https://')) return urlStr;
    try {
      const url = new URL(urlStr);
      let key = decodeURIComponent(url.pathname);
      const bucketName = process.env.AWS_BUCKET_NAME || process.env.AWS_S3_BUCKET_NAME;
      if (bucketName && key.startsWith(`/${bucketName}/`)) {
        key = key.substring(bucketName.length + 2);
      } else if (key.startsWith('/')) {
        key = key.substring(1);
      }
      return key;
    } catch (e) {
      return urlStr;
    }
  }

  async getBorrowerProfile(userId: string) {
    const profile = await prisma.borrowerProfile.findUnique({
      where: { userId },
      include: {
        user: {
          select: {
            email: true,
          },
        },
        kycProfile: {
          include: {
            documents: true,
          },
        },
      },
    });

    if (!profile) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    const email = profile.user.email;
    
    if (profile.kycProfile) {
      if (profile.kycProfile.panNumber) profile.kycProfile.panNumber = decrypt(profile.kycProfile.panNumber) as string;
      if (profile.kycProfile.aadharNumber) profile.kycProfile.aadharNumber = decrypt(profile.kycProfile.aadharNumber) as string;

      if (profile.kycProfile.userPhotoUrl) {
        profile.kycProfile.userPhotoUrl = (await this.getSignedUrlSafe(profile.kycProfile.userPhotoUrl)) || profile.kycProfile.userPhotoUrl;
      }
      if (profile.kycProfile.digitalSignatureUrl) {
        profile.kycProfile.digitalSignatureUrl = (await this.getSignedUrlSafe(profile.kycProfile.digitalSignatureUrl)) || profile.kycProfile.digitalSignatureUrl;
      }
      
      if (profile.kycProfile.documents) {
        for (const doc of profile.kycProfile.documents) {
          if (doc.documentUrl) {
            doc.documentUrl = (await this.getSignedUrlSafe(doc.documentUrl)) || doc.documentUrl;
          }
        }
      }
    }

    const { user, kycProfile, ...rest } = profile;

    let flatKycData = {};
    if (kycProfile) {
      const { id, borrowerId, createdAt, updatedAt, documents, overallStatus, verifiedAt, officerAssignedId, ...otherKycProps } = kycProfile;
      flatKycData = otherKycProps;
    }

    return {
      ...rest,
      ...flatKycData,
      email,
      kycProfile,
    };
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
    const userData: Record<string, any> = {};

    for (const key of Object.keys(data)) {
      if (borrowerFields.includes(key)) borrowerData[key] = data[key];
      else if (kycFields.includes(key)) kycData[key] = data[key];
    }

    if (data.email) userData.email = data.email;
    
    if (data.name) {
      userData.name = data.name;
    } else if (borrowerData.firstName || borrowerData.lastName) {
      const fn = borrowerData.firstName || profile.firstName;
      const ln = borrowerData.lastName || profile.lastName;
      userData.name = `${fn} ${ln}`.trim();
    }

    if (kycData.panNumber) kycData.panNumber = encrypt(kycData.panNumber);
    if (kycData.aadharNumber) kycData.aadharNumber = encrypt(kycData.aadharNumber);

    // Update User table if email or name changed
    if (Object.keys(userData).length > 0) {
      if (userData.email) {
        const existingUser = await prisma.user.findFirst({
          where: { email: userData.email, id: { not: userId } }
        });
        if (existingUser) {
          throw new ApiError(HTTP_CODES.CONFLICT, 'Email is already in use by another account');
        }
      }
      await prisma.user.update({
        where: { id: userId },
        data: userData
      });
    }

    // Update BorrowerProfile only when relevant fields are present
    if (Object.keys(borrowerData).length > 0) {
      await prisma.borrowerProfile.update({ where: { userId }, data: borrowerData });
    }

    // Clean up signed URLs if passed by the client (so they are stored as raw S3 keys)
    if (kycData.userPhotoUrl) {
      kycData.userPhotoUrl = this.getRawS3Key(kycData.userPhotoUrl);
    }
    if (kycData.digitalSignatureUrl) {
      kycData.digitalSignatureUrl = this.getRawS3Key(kycData.digitalSignatureUrl);
    }

    // Upsert KYCProfile with only KYC-specific fields
    const kycProfile = await prisma.kYCProfile.upsert({
      where: { borrowerId: profile.id },
      update: kycData,
      create: { borrowerId: profile.id, ...kycData },
    });

    if (kycProfile.userPhotoUrl) {
      const existing = await prisma.kYCDocument.findFirst({
        where: { kycProfileId: kycProfile.id, documentType: 'Live Photograph' }
      });
      if (existing) {
        const existingKey = this.getRawS3Key(existing.documentUrl);
        if (existingKey !== kycProfile.userPhotoUrl) {
          await prisma.kYCDocument.update({
            where: { id: existing.id },
            data: { documentUrl: kycProfile.userPhotoUrl, verificationStatus: 'pending', reuploadRequired: false }
          });
        } else if (existing.documentUrl && (existing.documentUrl.startsWith('http://') || existing.documentUrl.startsWith('https://'))) {
          // If the document record itself had a signed URL from prior bugs, clean it up to the raw key, leaving verification status intact.
          await prisma.kYCDocument.update({
            where: { id: existing.id },
            data: { documentUrl: kycProfile.userPhotoUrl }
          });
        }
      } else {
        await prisma.kYCDocument.create({
          data: { kycProfileId: kycProfile.id, documentType: 'Live Photograph', documentUrl: kycProfile.userPhotoUrl, filename: 'photo.jpg' }
        });
      }
      kycProfile.userPhotoUrl = (await this.getSignedUrlSafe(kycProfile.userPhotoUrl)) || kycProfile.userPhotoUrl;
    }

    if (kycProfile.digitalSignatureUrl) {
      const existing = await prisma.kYCDocument.findFirst({
        where: { kycProfileId: kycProfile.id, documentType: 'Digital Signature' }
      });
      if (existing) {
        const existingKey = this.getRawS3Key(existing.documentUrl);
        if (existingKey !== kycProfile.digitalSignatureUrl) {
          await prisma.kYCDocument.update({
            where: { id: existing.id },
            data: { documentUrl: kycProfile.digitalSignatureUrl, verificationStatus: 'pending', reuploadRequired: false }
          });
        } else if (existing.documentUrl && (existing.documentUrl.startsWith('http://') || existing.documentUrl.startsWith('https://'))) {
          // Clean up the signed URL to the raw key, leaving verification status intact.
          await prisma.kYCDocument.update({
            where: { id: existing.id },
            data: { documentUrl: kycProfile.digitalSignatureUrl }
          });
        }
      } else {
        await prisma.kYCDocument.create({
          data: { kycProfileId: kycProfile.id, documentType: 'Digital Signature', documentUrl: kycProfile.digitalSignatureUrl, filename: 'signature.png' }
        });
      }
      kycProfile.digitalSignatureUrl = (await this.getSignedUrlSafe(kycProfile.digitalSignatureUrl)) || kycProfile.digitalSignatureUrl;
    }

    // Ensure KYC profile's ifscCode is synced so officer assignment can use it
    if (data.ifscCode && kycProfile) {
      await prisma.kYCProfile.update({
        where: { id: kycProfile.id },
        data: { ifscCode: data.ifscCode },
      });
      kycProfile.ifscCode = data.ifscCode;
    }

    if (kycProfile) {
      await this.checkAndSetKycSubmittedStatus(kycProfile.id);
    }

    const updatedKycProfile = kycProfile
      ? await prisma.kYCProfile.findUnique({ where: { id: kycProfile.id } })
      : null;

    return { ...profile, kycProfile: updatedKycProfile || kycProfile };
  }

  async checkAndSetKycSubmittedStatus(kycProfileId: string): Promise<boolean> {
    const kyc = await prisma.kYCProfile.findUnique({
      where: { id: kycProfileId },
      include: { documents: true },
    });

    if (!kyc) return false;

    // Check all required profile fields are present and non-empty
    const hasRequiredFields = !!(
      kyc.occupation && kyc.occupation.trim() !== '' &&
      kyc.ifscCode && kyc.ifscCode.trim() !== '' &&
      kyc.permanentAddressLine1 && kyc.permanentAddressLine1.trim() !== '' &&
      kyc.permanentCity && kyc.permanentCity.trim() !== '' &&
      kyc.permanentState && kyc.permanentState.trim() !== '' &&
      kyc.permanentPincode && kyc.permanentPincode.trim() !== '' &&
      kyc.currentAddressLine1 && kyc.currentAddressLine1.trim() !== '' &&
      kyc.currentCity && kyc.currentCity.trim() !== '' &&
      kyc.currentState && kyc.currentState.trim() !== '' &&
      kyc.currentPincode && kyc.currentPincode.trim() !== ''
    );

    if (!hasRequiredFields) {
      return false;
    }

    // Check all 5 required documents
    const requiredTypes = [
      'Aadhaar Card Front',
      'Aadhaar Card Back',
      'PAN Card',
      'Live Photograph',
      'Digital Signature'
    ];

    const hasAllDocs = requiredTypes.every(type => {
      const doc = kyc.documents.find(d => d.documentType === type);
      return doc && !doc.reuploadRequired;
    });

    if (hasAllDocs) {
      if (kyc.overallStatus !== 'verified') {
        await prisma.kYCProfile.update({
          where: { id: kycProfileId },
          data: { overallStatus: 'submitted' },
        });
      }
      await this.assignLoanOfficerIfNone(kycProfileId);
      return true;
    }
    return false;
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

    const existingDocument = await prisma.kYCDocument.findFirst({
      where: { kycProfileId, documentType },
    });

    let document;
    if (existingDocument) {
      document = await prisma.kYCDocument.update({
        where: { id: existingDocument.id },
        data: {
          documentUrl,
          filename,
          verificationStatus: 'pending',
          reuploadRequired: false,
          officerNotes: null,
        },
      });
    } else {
      document = await prisma.kYCDocument.create({
        data: {
          kycProfileId,
          documentType,
          documentUrl,
          filename,
        },
      });
    }

    // Check completeness and update status
    await this.checkAndSetKycSubmittedStatus(kycProfileId);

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

    // Check completeness and update status
    await this.checkAndSetKycSubmittedStatus(profile.kycProfile.id);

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

    // Only assign from the borrower's own branch — never cross-branch
    if (!kyc.ifscCode) return;

    const officer = await prisma.bankEmployee.findFirst({
      where: { role: 'officer', ifscCode: kyc.ifscCode, status: 'active' },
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
      
      await prisma.borrowerProfile.update({
        where: { id: kyc.borrowerId },
        data: { assignedLoanOfficerId: officer.id },
      });

      const officerUser = await prisma.user.findUnique({ where: { id: officer.userId } });
      if (officerUser) {
        const { createNotification } = require('../../services/notification.service');
        await createNotification({
          recipientId: officerUser.id,
          type: 'general',
          title: 'New KYC Assigned',
          message: `A new KYC profile has been assigned to you for review.`,
          recipientEmail: officerUser.email,
          recipientName: officer.name,
        });
      }
    }
  }

  async listBranches(search?: string) {
    if (search && search.trim().length > 0) {
      return prisma.branch.findMany({
        where: {
          OR: [
            { name: { contains: search, mode: 'insensitive' } },
            { ifscCode: { contains: search, mode: 'insensitive' } },
            { city: { contains: search, mode: 'insensitive' } },
            { state: { contains: search, mode: 'insensitive' } },
          ],
        },
        orderBy: { name: 'asc' },
        take: 10,
      });
    }
    return prisma.branch.findMany({
      orderBy: { name: 'asc' },
    });
  }
}


export const kycService = new KycService();
