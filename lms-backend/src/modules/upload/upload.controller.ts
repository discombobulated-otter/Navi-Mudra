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

  generateS3PresignedUrl = asyncHandler(async (req: Request, res: Response) => {
    const { filename, contentType } = req.body;

    if (!filename || !contentType) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Both filename and contentType are required');
    }

    const { uploadUrl, fileUrl } = await uploadService.generateS3PresignedUrl(filename, contentType);

    res.status(HTTP_CODES.OK).json({
      status: 'success',
      data: { uploadUrl, fileUrl },
      message: 'S3 Presigned URL generated successfully',
    });
  });
}

export const uploadController = new UploadController();
