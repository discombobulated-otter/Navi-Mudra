import { Request, Response } from 'express';
import { asyncHandler } from '../../utils/asyncHandler';
import { kycService } from './kyc.service';
import { HTTP_CODES } from '../../constants/http-codes';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';

class KycController {
  updateProfile = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const data = req.body;

    const profile = await kycService.updateBorrowerProfile(userId, data);

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Profile updated successfully', profile));
  });

  uploadDocument = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { documentType, documentUrl, filename } = req.body;

    const document = await kycService.uploadDocument(userId, documentType, documentUrl, filename);

    res.status(HTTP_CODES.CREATED).json(new ApiResponse(HTTP_CODES.CREATED, 'Document uploaded successfully', document));
  });

  reuploadDocument = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { documentId } = req.params;
    const { documentType, documentUrl, filename } = req.body;

    const document = await kycService.reuploadDocument(userId, documentId, documentType, documentUrl, filename);

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Document reuploaded successfully', document));
  });

  viewDocument = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { documentId } = req.params;

    const url = await kycService.getDocumentUrl(userId, documentId);

    if (!url) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Document URL not found');
    }

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Document URL retrieved successfully', { url }));
  });
}

export const kycController = new KycController();
