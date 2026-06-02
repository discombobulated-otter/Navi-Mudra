import { Router } from 'express';
import { auditController } from './audit.controller';

const router = Router();

// GET /api/v1/admin/audit-logs
// (Auth + requireRole('admin') applied in the parent admin router)
router.get('/export', auditController.exportAuditLogs);
router.get('/', auditController.listAuditLogs);

export default router;
