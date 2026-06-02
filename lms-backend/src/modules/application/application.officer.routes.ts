import { Router } from 'express';
import { applicationOfficerController } from './application.officer.controller';

const router = Router();

// GET /api/v1/officer/applications
router.get('/', applicationOfficerController.listApplications);

// GET /api/v1/officer/applications/:id
router.get('/:id', applicationOfficerController.getApplicationDetail);

// PATCH /api/v1/officer/applications/:id/escalate
router.patch('/:id/escalate', applicationOfficerController.escalateToManager);

// PATCH /api/v1/officer/applications/:id/send-back
router.patch('/:id/send-back', applicationOfficerController.sendBackToBorrower);

// PATCH /api/v1/officer/applications/document/:id
router.patch('/document/:id', applicationOfficerController.verifyApplicationDocument);

export default router;
