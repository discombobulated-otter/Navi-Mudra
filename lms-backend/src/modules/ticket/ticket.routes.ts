import { Router } from 'express';
import { ticketController } from './ticket.controller';
import { authenticate } from '../../middlewares/auth.middleware';

const router = Router();

router.use(authenticate);

router.post('/', ticketController.createTicket);

export default router;
