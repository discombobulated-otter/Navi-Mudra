import { Router } from 'express';
import { loanController } from './loan.controller';
import { authenticate, authorize } from '../../middlewares/auth.middleware';

const router = Router();

router.use(authenticate);
router.use(authorize(['borrower']));

router.get('/', loanController.getActiveLoans);
router.post('/pay-emi', loanController.payEMI);

export default router;
