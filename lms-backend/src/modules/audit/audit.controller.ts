import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { HTTP_CODES } from '../../constants/http-codes';
import { AuditAction } from '@prisma/client';
import { parse } from 'json2csv';

export class AuditController {
  private buildWhereClause(query: Record<string, string | undefined>) {
    const { entityType, actorRole, action, from, to, search } = query;
    const where: any = {};

    if (entityType) where.entityType = entityType;
    if (actorRole)  where.actorRole  = actorRole;
    if (action && Object.values(AuditAction).includes(action as AuditAction)) {
      where.action = action as AuditAction;
    }
    if (from || to) {
      where.createdAt = {};
      if (from) where.createdAt.gte = new Date(from);
      if (to)   where.createdAt.lte = new Date(to);
    }
    if (search) {
      where.OR = [
        { actorName: { contains: search, mode: 'insensitive' } },
        { entityRef: { contains: search, mode: 'insensitive' } },
        { details:   { contains: search, mode: 'insensitive' } },
      ];
    }
    return where;
  }
  /**
   * GET /admin/audit-logs
   * Query params:
   *   entityType  – filter by entity type string
   *   actorRole   – filter by actor role string
   *   action      – filter by specific AuditAction enum value
   *   from        – ISO date string (inclusive lower bound)
   *   to          – ISO date string (inclusive upper bound)
   *   search      – free-text search across actorName, entityRef, details
   *   limit       – page size (default 50, max 200)
   *   offset      – number of records to skip (default 0)
   */
  listAuditLogs = asyncHandler(async (req: Request, res: Response) => {
    const {
      entityType,
      actorRole,
      action,
      from,
      to,
      limit: limitStr,
      offset: offsetStr,
    } = req.query as Record<string, string | undefined>;

    const limit  = Math.min(Number(limitStr)  || 50, 200);
    const offset = Number(offsetStr) || 0;

    const where = this.buildWhereClause(req.query as Record<string, string | undefined>);

    const [logs, total] = await Promise.all([
      prisma.auditLog.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        take:   limit,
        skip:   offset,
      }),
      prisma.auditLog.count({ where }),
    ]);

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Audit logs retrieved', {
        logs,
        total,
        limit,
        offset,
        hasMore: offset + limit < total,
      })
    );
  });

  /**
   * GET /admin/audit-logs/export
   * Query params: same filters, plus `limit` which defaults to 1000 and is capped at 5000.
   */
  exportAuditLogs = asyncHandler(async (req: Request, res: Response) => {
    const { limit: limitStr } = req.query as Record<string, string | undefined>;
    const limit = Math.min(Number(limitStr) || 1000, 5000);

    const where = this.buildWhereClause(req.query as Record<string, string | undefined>);

    const logs = await prisma.auditLog.findMany({
      where,
      orderBy: { createdAt: 'desc' },
      take: limit,
    });

    const fields = [
      { label: 'Date', value: (row: any) => row.createdAt.toISOString() },
      { label: 'Actor Name', value: 'actorName' },
      { label: 'Role', value: 'actorRole' },
      { label: 'Action', value: 'action' },
      { label: 'Entity Type', value: 'entityType' },
      { label: 'Entity Ref', value: 'entityRef' },
      { label: 'IP Address', value: 'ipAddress' },
      { label: 'Details', value: 'details' },
    ];

    const csv = parse(logs, { fields });

    res.header('Content-Type', 'text/csv');
    res.header('Content-Disposition', `attachment; filename="audit_logs_export.csv"`);
    res.send(csv);
  });
}

export const auditController = new AuditController();
