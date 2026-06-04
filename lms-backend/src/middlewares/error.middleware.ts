import { Request, Response, NextFunction } from 'express';
import { Prisma } from '@prisma/client';
import { ApiError } from '../utils/ApiError';
import { HTTP_CODES } from '../constants/http-codes';
import { logger } from '../config/logger';

// Map Prisma known-request error codes to user-friendly messages + HTTP status codes
const mapPrismaKnownError = (err: Prisma.PrismaClientKnownRequestError): ApiError => {
  switch (err.code) {
    case 'P2002': {
      // Unique constraint violation
      const field = Array.isArray(err.meta?.target) ? (err.meta!.target as string[]).join(', ') : 'field';
      return new ApiError(HTTP_CODES.CONFLICT, `A record with this ${field} already exists.`);
    }
    case 'P2025':
      // Record not found
      return new ApiError(HTTP_CODES.NOT_FOUND, 'The requested record was not found.');
    case 'P2003':
      // Foreign key constraint violation
      return new ApiError(HTTP_CODES.BAD_REQUEST, 'Related record does not exist. Please check your input.');
    case 'P2014':
    case 'P2011':
      // Required relation / null constraint
      return new ApiError(HTTP_CODES.BAD_REQUEST, 'Missing required field. Please check your input.');
    case 'P2016':
      // Query interpretation error
      return new ApiError(HTTP_CODES.BAD_REQUEST, 'Invalid query — please check the provided data.');
    case 'P2034':
      // Transaction conflict / write conflict
      return new ApiError(HTTP_CODES.CONFLICT, 'A conflict occurred. Please try again.');
    default:
      // Unknown Prisma known request error — don't expose details
      return new ApiError(HTTP_CODES.INTERNAL_SERVER_ERROR, 'A database error occurred. Please try again later.', false);
  }
};

export const errorHandler = (
  err: Error,
  req: Request,
  res: Response,
  next: NextFunction
) => {
  let error: ApiError;

  // ── Prisma Error Handling ─────────────────────────────────────────────────

  if (err instanceof Prisma.PrismaClientKnownRequestError) {
    error = mapPrismaKnownError(err);
    logger.warn({ prismaCode: err.code, meta: err.meta }, `Prisma known error [${err.code}]`);
  } else if (err instanceof Prisma.PrismaClientValidationError) {
    // Validation errors: invalid field names, types, enum values — never expose the full message
    error = new ApiError(HTTP_CODES.BAD_REQUEST, 'Invalid request data. Please check the values you provided.');
    logger.warn({ err: { message: 'PrismaClientValidationError (details suppressed)' } }, 'Prisma validation error');
  } else if (err instanceof Prisma.PrismaClientInitializationError) {
    error = new ApiError(HTTP_CODES.SERVICE_UNAVAILABLE ?? 503, 'Service temporarily unavailable. Please try again later.', false);
    logger.error({ err }, 'Prisma initialization error');
  } else if (err instanceof Prisma.PrismaClientRustPanicError) {
    error = new ApiError(HTTP_CODES.INTERNAL_SERVER_ERROR, 'An unexpected error occurred.', false);
    logger.error({ err }, 'Prisma Rust panic error');
  } else if (err instanceof Prisma.PrismaClientUnknownRequestError) {
    error = new ApiError(HTTP_CODES.INTERNAL_SERVER_ERROR, 'A database error occurred. Please try again later.', false);
    logger.error({ err }, 'Prisma unknown request error');

  // ── Application / Generic Error Handling ─────────────────────────────────

  } else if (err instanceof ApiError) {
    error = err;
  } else {
    // Unknown / programming error — use a safe generic message
    const message = err.message || 'An unexpected error occurred.';
    error = new ApiError(HTTP_CODES.INTERNAL_SERVER_ERROR, message, false, err.stack);
  }

  // ── Logging ───────────────────────────────────────────────────────────────

  if (error.isOperational) {
    logger.warn({ err: error }, 'Operational error');
  } else {
    logger.error({ err: error }, 'Programming or unknown error');
  }

  // ── Response ──────────────────────────────────────────────────────────────

  const isDev = process.env.NODE_ENV === 'development';

  res.status(error.statusCode).json({
    success: false,
    message: error.message,
    // Only include stack trace in development — NEVER in production
    ...(isDev && !error.isOperational && { stack: err.stack }),
  });
};
