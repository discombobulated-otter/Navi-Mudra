import { z } from 'zod';

export const updateProfileSchema = z.object({
  body: z.object({
    occupation: z.string().optional(),
    companyName: z.string().nullable().optional(),
    panNumber: z.string().nullable().optional(),
    aadharNumber: z.string().nullable().optional(),
    monthlyIncome: z.number().nullable().optional(),
    yearlyIncome: z.number().nullable().optional(),
    existingDebts: z.number().nullable().optional(),
    creditScore: z.number().nullable().optional(),
    guardianName: z.string().nullable().optional(),
    guardianRelation: z.string().nullable().optional(),
    maritalStatus: z.string().nullable().optional(),
    permanentAddressLine1: z.string().optional(),
    permanentAddressLine2: z.string().nullable().optional(),
    permanentCity: z.string().optional(),
    permanentState: z.string().optional(),
    permanentPincode: z.string().optional(),
    permanentCountry: z.string().optional(),
    currentAddressLine1: z.string().optional(),
    currentAddressLine2: z.string().nullable().optional(),
    currentCity: z.string().optional(),
    currentState: z.string().optional(),
    currentPincode: z.string().optional(),
    currentCountry: z.string().optional(),
    userPhotoUrl: z.string().nullable().optional(),
    digitalSignatureUrl: z.string().nullable().optional(),
    ifscCode: z.string().nullable().optional(),
  }),
});

export const uploadDocumentSchema = z.object({
  body: z.object({
    documentType: z.string().min(1, 'Document type is required'),
    documentUrl: z.string().min(1, 'Document URL/Key is required'),
    filename: z.string().optional(),
  }),
});

export const reuploadDocumentSchema = z.object({
  params: z.object({
    documentId: z.string().uuid('Valid document ID is required'),
  }),
  body: z.object({
    documentType: z.string().min(1, 'Document type is required'),
    documentUrl: z.string().min(1, 'Document URL/Key is required'),
    filename: z.string().optional(),
  }),
});
