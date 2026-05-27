import { Router } from 'express';
import { kycController } from './kyc.controller';
import { validate } from '../../middlewares/validate.middleware';
import { authenticate, authorize } from '../../middlewares/auth.middleware';
import {
  updateProfileSchema,
  uploadDocumentSchema,
  reuploadDocumentSchema,
} from './kyc.schema';

const router = Router();

// Protect all KYC routes
router.use(authenticate);
router.use(authorize(['borrower']));

router.get(
  '/profile',
  kycController.getProfile
);

router.put(
  '/profile',
  validate(updateProfileSchema),
  kycController.updateProfile
);

router.post(
  '/document',
  validate(uploadDocumentSchema),
  kycController.uploadDocument
);

router.put(
  '/document/:documentId',
  validate(reuploadDocumentSchema),
  kycController.reuploadDocument
);

router.get(
  '/document/:documentId/view',
  kycController.viewDocument
);

router.get(
  '/branches',
  kycController.listBranches
);

export default router;
