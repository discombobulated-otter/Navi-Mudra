import { Router } from 'express';
import { messageController } from './message.controller';

const router = Router();

router.get('/:applicationId', messageController.getBorrowerMessages);
router.post('/:applicationId', messageController.sendBorrowerMessage);

export default router;
