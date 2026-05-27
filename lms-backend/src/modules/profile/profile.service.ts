import { prisma } from '../../config/prisma';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { BorrowerProfile } from '@prisma/client';
export class ProfileService {
  async getBorrowerProfile(userId: string) {
    const profile = await prisma.borrowerProfile.findUnique({
      where: { userId },
      include: {
        kycProfile: true,
      },
    });
    if (!profile) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }
    return profile;
  }
  async updateBorrowerProfile(userId: string, data: Partial<BorrowerProfile>) {
    // Check if profile exists
    const existingProfile = await prisma.borrowerProfile.findUnique({
      where: { userId },
    });
    if (!existingProfile) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }
    // Update the profile with allowed fields
    const updatedProfile = await prisma.borrowerProfile.update({
      where: { userId },
      data: {
        firstName: data.firstName,
        middleName: data.middleName,
        lastName: data.lastName,
        gender: data.gender,
        dateOfBirth: data.dateOfBirth,
        phone: data.phone,
        educationQualification: data.educationQualification,
        nationality: data.nationality,
        profilePictureUrl: data.profilePictureUrl,
      },
      include: {
        kycProfile: true,
      }
    });
    return updatedProfile;
  }
}
export const profileService = new ProfileService();