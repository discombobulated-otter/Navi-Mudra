import { Router } from 'express';
import { loanController } from './loan.controller';
import { authenticate, authorize } from '../../middlewares/auth.middleware';

const router = Router();

router.use(authenticate);
router.use(authorize(['borrower']));

router.get('/', loanController.getActiveLoans);
router.post('/create-razorpay-order', loanController.createRazorpayOrder);
router.post('/verify-razorpay-payment', loanController.verifyEMIPayment);
router.get('/payment-history', loanController.getPaymentHistory);
router.post('/pay-emi', loanController.payEMI);
router.get('/:loanId/emi/:emiId/receipt', loanController.downloadEmiReceipt);

export default router;