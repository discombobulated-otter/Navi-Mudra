import { Router } from 'express';
import { messageController } from './message.controller';

const router = Router();

router.get('/:applicationId', messageController.getBorrowerMessages);

export default router;
