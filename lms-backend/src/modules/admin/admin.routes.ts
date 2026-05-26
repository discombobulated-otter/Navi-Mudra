import { Router } from 'express';
import { adminController, inviteEmployeeSchema, updateStatusSchema } from './admin.controller';
import { authenticate } from '../../middlewares/auth.middleware';
import { validate } from '../../middlewares/validate.middleware';
import { requireRole } from '../../middlewares/requireRole.middleware';

const router = Router();

// Only admin can access these routes
router.use(authenticate, requireRole('admin'));

router.post('/employees', validate(inviteEmployeeSchema), adminController.createEmployee);
router.get('/employees', adminController.listEmployees);
router.patch('/employees/:id/status', validate(updateStatusSchema), adminController.updateEmployeeStatus);

export default router;
