import { Router } from 'express';
import { applicationManagerController } from './application.manager.controller';

const router = Router();

// GET /api/v1/manager/officers
router.get('/officers', applicationManagerController.listOfficers);

// GET /api/v1/manager/applications/all — must be before /:id
router.get('/all', applicationManagerController.listAllApplications);

// GET /api/v1/manager/applications/reports
router.get('/reports', applicationManagerController.getReports);

// GET /api/v1/manager/applications
router.get('/', applicationManagerController.listEscalatedApplications);

// GET /api/v1/manager/applications/:id
router.get('/:id', applicationManagerController.getApplicationDetail);

// GET /api/v1/manager/applications/:id/suggest-rate
router.get('/:id/suggest-rate', applicationManagerController.suggestInterestRate);

// PATCH /api/v1/manager/applications/:id/reassign
router.patch('/:id/reassign', applicationManagerController.reassignOfficer);

// PATCH /api/v1/manager/applications/:id/disburse
router.patch('/:id/disburse', applicationManagerController.disburseApplication);

// PATCH /api/v1/manager/applications/:id/reject
router.patch('/:id/reject', applicationManagerController.rejectApplication);

// PATCH /api/v1/manager/applications/:id/send-back
router.patch('/:id/send-back', applicationManagerController.sendBackApplication);

export default router;
