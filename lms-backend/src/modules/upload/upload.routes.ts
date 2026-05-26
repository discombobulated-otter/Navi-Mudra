import { Router } from 'express';
import multer from 'multer';
import { uploadController } from './upload.controller';
import { authenticate } from '../../middlewares/auth.middleware';

const router = Router();

// Configure multer to use memory storage (file is available as req.file.buffer)
const upload = multer({
  storage: multer.memoryStorage(),
  limits: {
    fileSize: 10 * 1024 * 1024, // 10 MB limit
  },
});

// Protect all upload routes
router.use(authenticate);

// Route for Cloudinary upload (expects multipart/form-data with a 'file' field)
router.post('/cloudinary', upload.single('file'), uploadController.uploadToCloudinary);

// Route for S3 upload (expects multipart/form-data with a 'file' field)
router.post('/s3bucket', upload.single('file'), uploadController.uploadToS3);

// Route for getting a signed URL to view a file
router.get('/s3bucket/:key', uploadController.getS3SignedUrl);

export default router;
