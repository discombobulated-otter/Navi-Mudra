import { Router } from 'express';
import { applicationController } from './application.controller';
import { authenticate, authorize } from '../../middlewares/auth.middleware';

const router = Router();

router.use(authenticate);
router.use(authorize(['borrower']));

router.post('/suggest-rate', applicationController.suggestInterestRate);

router.get('/', applicationController.getApplications);
router.post('/', applicationController.createApplication);
router.put('/:id/dismiss', applicationController.dismissApplication);
router.put('/:id', applicationController.updateApplication);
router.delete('/:id', applicationController.deleteApplication);
router.get('/:id/documents', applicationController.getApplicationDocuments);
router.post('/:id/documents', applicationController.addDocument);

export default router;
