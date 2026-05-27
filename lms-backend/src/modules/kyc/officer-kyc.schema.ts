import { z } from 'zod';

export const verifyDocumentSchema = z.object({
  params: z.object({
    documentId: z.string().uuid('Valid document ID is required'),
  }),
  body: z.object({
    action: z.enum(['approved', 'rejected'], {
      required_error: 'Action is required',
      invalid_type_error: 'Action must be either "approved" or "rejected"',
    }),
    notes: z.string().optional(),
  }),
});

export const completeKYCReviewSchema = z.object({
  params: z.object({
    kycProfileId: z.string().uuid('Valid KYC profile ID is required'),
  }),
  body: z.object({
    status: z.enum(['verified', 'rejected', 'reupload_required'], {
      required_error: 'Status is required',
      invalid_type_error: 'Status must be "verified", "rejected", or "reupload_required"',
    }),
  }),
});

export const kycProfileIdParamSchema = z.object({
  params: z.object({
    kycProfileId: z.string().uuid('Valid KYC profile ID is required'),
  }),
});

export const documentIdParamSchema = z.object({
  params: z.object({
    documentId: z.string().uuid('Valid document ID is required'),
  }),
});
