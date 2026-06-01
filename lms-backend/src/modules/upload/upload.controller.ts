import { Request, Response } from 'express';
import { asyncHandler } from '../../utils/asyncHandler';
import { uploadService } from './upload.service';
import { HTTP_CODES } from '../../constants/http-codes';
import { ApiError } from '../../utils/ApiError';
import { ApiResponse } from '../../utils/ApiResponse';

class UploadController {
  uploadToCloudinary = asyncHandler(async (req: Request, res: Response) => {
    if (!req.file) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'No file provided for upload');
    }

    const secureUrl = await uploadService.uploadToCloudinary(req.file.buffer, 'lms/documents');

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'File uploaded to Cloudinary successfully', { url: secureUrl }));
  });

  uploadToS3 = asyncHandler(async (req: Request, res: Response) => {
    if (!req.file) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'No file provided for upload');
    }

    // Upload the file and get back the S3 object key.
    // We store ONLY the key in the DB — never the signed URL.
    // A time-limited signed URL is generated on-demand when someone needs to view the file.
    const key = await uploadService.uploadToS3(
      req.file.buffer,
      req.file.originalname,
      req.file.mimetype,
      req.file.size
    );

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'File uploaded to S3 successfully', { url: key }));
  });

  getS3SignedUrl = asyncHandler(async (req: Request, res: Response) => {
    const { key } = req.params;

    if (!key) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Missing file key');
    }

    const signedUrl = await uploadService.getS3SignedUrl(key);

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'S3 Presigned URL generated successfully', { url: signedUrl }));
  });
}

export const uploadController = new UploadController();
