import { Request, Response } from 'express';
import { asyncHandler } from '../../utils/asyncHandler';
import { uploadService } from './upload.service';
import { HTTP_CODES } from '../../constants/http-codes';
import { ApiError } from '../../utils/ApiError';

class UploadController {
  uploadToCloudinary = asyncHandler(async (req: Request, res: Response) => {
    if (!req.file) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'No file provided for upload');
    }

    const secureUrl = await uploadService.uploadToCloudinary(req.file.buffer, 'lms/documents');

    res.status(HTTP_CODES.OK).json({
      status: 'success',
      data: { url: secureUrl },
      message: 'File uploaded to Cloudinary successfully',
    });
  });

  uploadToS3 = asyncHandler(async (req: Request, res: Response) => {
    if (!req.file) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'No file provided for upload');
    }

    const key = await uploadService.uploadToS3(
      req.file.buffer,
      req.file.originalname,
      req.file.mimetype,
      req.file.size
    );

    res.status(HTTP_CODES.OK).json({
      status: 'success',
      data: { filename: key },
      message: 'File uploaded to S3 successfully',
    });
  });

  getS3SignedUrl = asyncHandler(async (req: Request, res: Response) => {
    const { key } = req.params;

    if (!key) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Missing file key');
    }

    const signedUrl = await uploadService.getS3SignedUrl(key);

    res.status(HTTP_CODES.OK).json({
      status: 'success',
      data: { url: signedUrl },
      message: 'S3 Presigned URL generated successfully',
    });
  });
}

export const uploadController = new UploadController();
