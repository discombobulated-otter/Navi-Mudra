import { v2 as cloudinary, UploadApiResponse } from 'cloudinary';
import { S3Client, PutObjectCommand, GetObjectCommand } from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { Readable } from 'stream';
import { randomUUID } from 'crypto';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';

// Configure Cloudinary
cloudinary.config({
  cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
  api_key: process.env.CLOUDINARY_API_KEY,
  api_secret: process.env.CLOUDINARY_API_SECRET,
});

// Configure AWS S3 Client
const s3Client = new S3Client({
  region: process.env.AWS_REGION || 'us-west-2',
  credentials: {
    accessKeyId: process.env.AWS_ACCESS_KEY || process.env.AWS_ACCESS_KEY_ID || '',
    secretAccessKey: process.env.AWS_SECRET_ACCESS_KEY || '',
  },
});

export class UploadService {
  async uploadToCloudinary(fileBuffer: Buffer, folder: string = 'lms'): Promise<string> {
    return new Promise((resolve, reject) => {
      const uploadStream = cloudinary.uploader.upload_stream(
        { folder },
        (error, result: UploadApiResponse | undefined) => {
          if (error) {
            reject(new ApiError(HTTP_CODES.INTERNAL_SERVER_ERROR, `Cloudinary upload failed: ${error.message}`));
          } else if (result) {
            resolve(result.secure_url);
          } else {
            reject(new ApiError(HTTP_CODES.INTERNAL_SERVER_ERROR, 'Unknown Cloudinary upload error'));
          }
        }
      );

      uploadStream.end(fileBuffer);
    });
  }

  async uploadToS3(fileBuffer: Buffer, originalName: string, mimeType: string, size: number): Promise<string> {
    const bucketName = process.env.AWS_BUCKET_NAME || process.env.AWS_S3_BUCKET_NAME;
    if (!bucketName) {
      throw new ApiError(HTTP_CODES.INTERNAL_SERVER_ERROR, 'AWS_BUCKET_NAME is not configured');
    }

    const fileStream = Readable.from(fileBuffer);
    const key = randomUUID() + "-" + originalName;

    const params = {
      Bucket: bucketName,
      Key: key,
      Body: fileStream,
      ContentType: mimeType,
      ContentLength: size,
    };

    try {
      await s3Client.send(new PutObjectCommand(params));
      return key;
    } catch (error: any) {
      throw new ApiError(HTTP_CODES.INTERNAL_SERVER_ERROR, `Failed to upload to S3: ${error.message}`);
    }
  }

  async getS3SignedUrl(key: string): Promise<string> {
    const bucketName = process.env.AWS_BUCKET_NAME || process.env.AWS_S3_BUCKET_NAME;
    if (!bucketName) {
      throw new ApiError(HTTP_CODES.INTERNAL_SERVER_ERROR, 'AWS_BUCKET_NAME is not configured');
    }

    try {
      const command = new GetObjectCommand({
        Bucket: bucketName,
        Key: decodeURIComponent(key),
      });

      const signedUrl = await getSignedUrl(s3Client, command, { expiresIn: 600 });
      return signedUrl;
    } catch (error: any) {
      throw new ApiError(HTTP_CODES.INTERNAL_SERVER_ERROR, `Could not generate signed URL: ${error.message}`);
    }
  }
}

export const uploadService = new UploadService();
