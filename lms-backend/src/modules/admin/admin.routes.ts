import { Router } from 'express';
import { adminController, inviteEmployeeSchema, inviteBorrowerSchema, updateStatusSchema } from './admin.controller';
import { authenticate } from '../../middlewares/auth.middleware';
import { validate } from '../../middlewares/validate.middleware';
import { requireRole } from '../../middlewares/requireRole.middleware';
import auditRouter from '../audit/audit.routes';

const router = Router();

// Only admin can access these routes
router.use(authenticate, requireRole('admin'));

// ── Employee management ────────────────────────────────────────────────────
router.post('/employees', validate(inviteEmployeeSchema), adminController.createEmployee);
router.get('/employees', adminController.listEmployees);
router.patch('/employees/:id/status', validate(updateStatusSchema), adminController.updateEmployeeStatus);

// ── Borrower management ────────────────────────────────────────────────────
router.post('/borrowers', validate(inviteBorrowerSchema), adminController.createBorrower);
router.get('/borrowers', adminController.listBorrowers);
router.patch('/borrowers/:id/status', validate(updateStatusSchema), adminController.updateBorrowerStatus);

// ── User search & permanent deletion ──────────────────────────────────────
router.get('/users/search', adminController.searchUsers);
router.delete('/users/:id', adminController.deleteUser);

// ── Branch management routes ───────────────────────────────────────────────
router.post('/branches', validate(adminController.createBranchSchema), adminController.createBranch);
router.get('/branches', adminController.listBranches);
router.put('/branches/:id', validate(adminController.updateBranchSchema), adminController.updateBranch);
router.delete('/branches/:id', adminController.deleteBranch);

// ── Stats & loan product configuration ────────────────────────────────────
router.get('/stats', adminController.getStats);
router.get('/loan-products', adminController.listLoanProducts);
// IMPORTANT: /seed-documents must be registered before /:id to avoid param collision
router.post('/loan-products/seed-documents', adminController.seedProductDocuments);
router.patch('/loan-products/:id', adminController.updateLoanProduct);

// ── Document checklist ────────────────────────────────────────────────────
router.get('/loan-products/:id/documents', adminController.getProductDocuments);
router.post('/loan-products/:id/documents', adminController.addProductDocument);
router.delete('/loan-products/:id/documents/:docId', adminController.deleteProductDocument);

// ── Audit logs ─────────────────────────────────────────────────────────────
router.use('/audit-logs', auditRouter);

export default router;
