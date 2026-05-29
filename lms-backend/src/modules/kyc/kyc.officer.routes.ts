import { Router } from 'express';
import { kycOfficerController } from './kyc.officer.controller';
import { validate } from '../../middlewares/validate.middleware';
import { z } from 'zod';
import { KYCDocumentStatus, KYCProfileStatus } from '@prisma/client';

const router = Router();

// Validation schemas
const updateDocumentSchema = z.object({
  params: z.object({
    documentId: z.string().uuid(),
  }),
  body: z.object({
    verificationStatus: z.nativeEnum(KYCDocumentStatus),
    officerNotes: z.string().nullable().optional(),
  }),
});

const updateKYCStatusSchema = z.object({
  params: z.object({
    kycId: z.string().uuid(),
  }),
  body: z.object({
    status: z.nativeEnum(KYCProfileStatus),
  }),
});

// GET /api/v1/officer/kyc
router.get('/', kycOfficerController.listAssignedKYC);

// GET /api/v1/officer/kyc/:kycId
router.get('/:kycId', kycOfficerController.getKYCDetails);

// PATCH /api/v1/officer/kyc/document/:documentId
router.patch(
  '/document/:documentId',
  validate(updateDocumentSchema),
  kycOfficerController.updateDocumentStatus
);

// PATCH /api/v1/officer/kyc/:kycId/status
router.patch(
  '/:kycId/status',
  validate(updateKYCStatusSchema),
  kycOfficerController.updateKYCStatus
);

export default router;
