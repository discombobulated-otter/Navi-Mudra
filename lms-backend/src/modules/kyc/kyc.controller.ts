import { Request, Response } from 'express';
import { asyncHandler } from '../../utils/asyncHandler';
import { kycService } from './kyc.service';
import { HTTP_CODES } from '../../constants/http-codes';

class KycController {
  updateProfile = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const data = req.body;

    const profile = await kycService.updateBorrowerProfile(userId, data);

    res.status(HTTP_CODES.OK).json({
      status: 'success',
      data: profile,
      message: 'Profile updated successfully',
    });
  });

  uploadDocument = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { documentType, documentUrl } = req.body;

    const document = await kycService.uploadDocument(userId, documentType, documentUrl);

    res.status(HTTP_CODES.CREATED).json({
      status: 'success',
      data: document,
      message: 'Document uploaded successfully',
    });
  });

  reuploadDocument = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { documentId } = req.params;
    const { documentType, documentUrl } = req.body;

    const document = await kycService.reuploadDocument(userId, documentId, documentType, documentUrl);

    res.status(HTTP_CODES.OK).json({
      status: 'success',
      data: document,
      message: 'Document reuploaded successfully',
    });
  });
}

export const kycController = new KycController();
