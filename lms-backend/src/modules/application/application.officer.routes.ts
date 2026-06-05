import { Router } from 'express';
import { applicationOfficerController } from './application.officer.controller';

const router = Router();

// GET /api/v1/officer/applications
router.get('/', applicationOfficerController.listApplications);

// GET /api/v1/officer/applications/:id
router.get('/:id', applicationOfficerController.getApplicationDetail);

// POST /api/v1/officer/applications/:id/assess-risk
router.post('/:id/assess-risk', applicationOfficerController.assessRisk);

// PATCH /api/v1/officer/applications/:id/save-local-risk
router.patch('/:id/save-local-risk', applicationOfficerController.saveLocalRiskAssessment);

// PATCH /api/v1/officer/applications/:id/escalate
router.patch('/:id/escalate', applicationOfficerController.escalateToManager);

// PATCH /api/v1/officer/applications/:id/send-back
router.patch('/:id/send-back', applicationOfficerController.sendBackToBorrower);

// PATCH /api/v1/officer/applications/document/:id
router.patch('/document/:id', applicationOfficerController.verifyApplicationDocument);

// POST /api/v1/officer/applications/:id/sanction
router.post('/:id/sanction', applicationOfficerController.generateSanctionLetter);

export default router;
