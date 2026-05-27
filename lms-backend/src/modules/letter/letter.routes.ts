import { Router } from 'express';
import { letterController } from './letter.controller';
import { authenticate, authorize } from '../../middlewares/auth.middleware';

const router = Router();

router.use(authenticate);
router.use(authorize(['borrower']));

router.get('/', letterController.getSanctionLetters);
router.post('/:id/accept', letterController.acceptLetter);

export default router;
