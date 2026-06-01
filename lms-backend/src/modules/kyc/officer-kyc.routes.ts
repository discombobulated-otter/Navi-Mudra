import { Router } from 'express';
import { officerKycController } from './officer-kyc.controller';
import { validate } from '../../middlewares/validate.middleware';
import { authenticate, authorize } from '../../middlewares/auth.middleware';
import {
  verifyDocumentSchema,
  completeKYCReviewSchema,
  kycProfileIdParamSchema,
  documentIdParamSchema,
} from './officer-kyc.schema';

const router = Router();

// Protect all officer KYC routes
router.use(authenticate);
router.use(authorize(['officer']));

router.get(
  '/',
  officerKycController.getSubmissions
);

router.get(
  '/submissions',
  officerKycController.getSubmissions
);

router.get(
  '/:kycProfileId',
  validate(kycProfileIdParamSchema),
  officerKycController.getSubmissionDetail
);

router.get(
  '/submissions/:kycProfileId',
  validate(kycProfileIdParamSchema),
  officerKycController.getSubmissionDetail
);

router.put(
  '/documents/:documentId/verify',
  validate(verifyDocumentSchema),
  officerKycController.verifyDocument
);

router.put(
  '/:kycProfileId/complete',
  validate(completeKYCReviewSchema),
  officerKycController.completeKYCReview
);

router.put(
  '/submissions/:kycProfileId/complete',
  validate(completeKYCReviewSchema),
  officerKycController.completeKYCReview
);

router.get(
  '/documents/:documentId/view',
  validate(documentIdParamSchema),
  officerKycController.getDocumentUrl
);

export default router;
