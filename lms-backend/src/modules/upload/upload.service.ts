import { v2 as cloudinary, UploadApiResponse } from 'cloudinary';
import { S3Client, PutObjectCommand } from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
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
  region: process.env.AWS_REGION || 'us-east-1',
  credentials: {
    accessKeyId: process.env.AWS_ACCESS_KEY_ID || '',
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

  async generateS3PresignedUrl(filename: string, contentType: string): Promise<{ uploadUrl: string; fileUrl: string }> {
    const bucketName = process.env.AWS_S3_BUCKET_NAME;
    if (!bucketName) {
      throw new ApiError(HTTP_CODES.INTERNAL_SERVER_ERROR, 'AWS_S3_BUCKET_NAME is not configured');
    }

    // Create a unique key to prevent overwriting
    const timestamp = Date.now();
    const uniqueKey = `uploads/${timestamp}-${filename.replace(/[^a-zA-Z0-9.-]/g, '_')}`;

    const command = new PutObjectCommand({
      Bucket: bucketName,
      Key: uniqueKey,
      ContentType: contentType,
    });

    try {
      // The presigned URL expires in 15 minutes (900 seconds)
      const uploadUrl = await getSignedUrl(s3Client, command, { expiresIn: 900 });
      
      // The permanent public URL for the file (assuming the bucket allows public read or you use CloudFront)
      const fileUrl = `https://${bucketName}.s3.${process.env.AWS_REGION || 'us-east-1'}.amazonaws.com/${uniqueKey}`;
      
      return { uploadUrl, fileUrl };
    } catch (error: any) {
      throw new ApiError(HTTP_CODES.INTERNAL_SERVER_ERROR, `Failed to generate S3 presigned URL: ${error.message}`);
    }
  }
}

export const uploadService = new UploadService();
