import { Request, Response } from 'express';
import { asyncHandler } from '../../utils/asyncHandler';
import { officerKycService } from './officer-kyc.service';
import { HTTP_CODES } from '../../constants/http-codes';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';

class OfficerKycController {
  getSubmissions = asyncHandler(async (req: Request, res: Response) => {
    const officerEmail = req.user!.email;

    const submissions = await officerKycService.getAssignedSubmissions(officerEmail);

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Assigned submissions retrieved successfully', submissions));
  });

  getSubmissionDetail = asyncHandler(async (req: Request, res: Response) => {
    const officerEmail = req.user!.email;
    const { kycProfileId } = req.params;

    const submission = await officerKycService.getSubmissionDetail(officerEmail, kycProfileId);

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Submission detail retrieved successfully', submission));
  });

  verifyDocument = asyncHandler(async (req: Request, res: Response) => {
    const officerEmail = req.user!.email;
    const { documentId } = req.params;
    const { action, notes } = req.body;

    const document = await officerKycService.verifyDocument(officerEmail, documentId, action, notes);

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Document verification updated successfully', document));
  });

  completeKYCReview = asyncHandler(async (req: Request, res: Response) => {
    const officerEmail = req.user!.email;
    const { kycProfileId } = req.params;
    const { status } = req.body;

    const result = await officerKycService.completeKYCReview(officerEmail, kycProfileId, status);

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'KYC review completed successfully', result));
  });

  getDocumentUrl = asyncHandler(async (req: Request, res: Response) => {
    const officerEmail = req.user!.email;
    const { documentId } = req.params;

    const url = await officerKycService.getDocumentUrl(officerEmail, documentId);

    if (!url) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Document URL not found');
    }

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Document URL retrieved successfully', { url }));
  });
}

export const officerKycController = new OfficerKycController();
