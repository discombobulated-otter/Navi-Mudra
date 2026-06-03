import { Router } from 'express';
import { messageController } from './message.controller';

const router = Router();

router.get('/', messageController.getConversations);
router.get('/:applicationId', messageController.getMessages);
router.post('/:applicationId', messageController.sendMessage);

export default router;
