import { Request, Response } from 'express';
import { asyncHandler } from '../../utils/asyncHandler';
import { profileService } from './profile.service';
import { ApiResponse } from '../../utils/ApiResponse';
import { HTTP_CODES } from '../../constants/http-codes';

class ProfileController {
  getProfile = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.id;
    const profile = await profileService.getBorrowerProfile(userId);

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Profile retrieved successfully', profile)
    );
  });

  updateProfile = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.id;
    
    // We expect the body to contain profile fields, but NO kyc fields
    const { 
      firstName, lastName, middleName, gender, dateOfBirth, 
      phone, educationQualification, nationality, profilePictureUrl 
    } = req.body;

    const updatedProfile = await profileService.updateBorrowerProfile(userId, {
      firstName,
      lastName,
      middleName,
      gender,
      dateOfBirth: dateOfBirth ? new Date(dateOfBirth) : undefined,
      phone,
      educationQualification,
      nationality,
      profilePictureUrl
    });

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Profile updated successfully', updatedProfile)
    );
  });
}

export const profileController = new ProfileController();
