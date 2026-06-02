import { prisma } from '../../config/prisma';
import { AuditAction } from '@prisma/client';
import { Request } from 'express';

export interface AuditLogParams {
  action: AuditAction;
  actorId?: string;
  actorName: string;
  actorRole: string;          // 'admin' | 'manager' | 'officer' | 'borrower' | 'system'
  entityType: string;         // 'application' | 'kyc' | 'user' | 'loan_config' | 'branch' | 'loan'
  entityId?: string;
  entityRef?: string;         // Human-readable reference e.g. "LN-2025-0041"
  details?: string;
  req?: Request;              // Optional: used to extract IP address
}

class AuditService {
  /**
   * Fire-and-forget audit log write.
   * Never throws — audit failure must NEVER block the real request.
   */
  log(params: AuditLogParams): void {
    const ip = params.req
      ? (params.req.headers['x-forwarded-for'] as string)?.split(',')[0]?.trim() ||
        params.req.ip ||
        null
      : null;

    prisma.auditLog
      .create({
        data: {
          action: params.action,
          actorId: params.actorId ?? null,
          actorName: params.actorName,
          actorRole: params.actorRole,
          entityType: params.entityType,
          entityId: params.entityId ?? null,
          entityRef: params.entityRef ?? null,
          details: params.details ?? null,
          ipAddress: ip,
        },
      })
      .catch((err) => {
        // Silently swallow — never let audit failure crash the request
        console.error('[AuditService] Failed to write log:', err?.message ?? err);
      });
  }
}

export const auditService = new AuditService();
