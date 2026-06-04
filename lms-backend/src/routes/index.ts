import { Router } from 'express';
import { authController } from '../modules/auth/auth.controller';
import { validate } from '../middlewares/validate.middleware';
import { authenticate, authorize } from '../middlewares/auth.middleware';
import {
  borrowerRegisterSchema,
  loginSchema,
  verifyOtpSchema,
  forgetPasswordSchema,
  changePasswordSchema,
  resetPasswordSchema,
  refreshTokenSchema,
} from '../modules/auth/auth.schema';
import { asyncHandler } from '../utils/asyncHandler';
import { ApiResponse } from '../utils/ApiResponse';

const router = Router();

// ==========================================
// BORROWER ROUTES (/api/v1/borrower)
// ==========================================
const borrowerRouter = Router();

borrowerRouter.post(
  '/register',
  validate(borrowerRegisterSchema),
  authController.borrowerRegisterInitiate
);
borrowerRouter.post(
  '/verify-otp',
  validate(verifyOtpSchema),
  authController.borrowerRegisterVerify
);
borrowerRouter.post(
  '/login',
  validate(loginSchema),
  authController.borrowerLogin
);
borrowerRouter.post(
  '/forget-password',
  validate(forgetPasswordSchema),
  authController.forgotPassword
);
borrowerRouter.post(
  '/verify-forgot-password-otp',
  validate(verifyOtpSchema),
  authController.verifyForgotPasswordOtp
);
borrowerRouter.post(
  '/change-password',
  validate(resetPasswordSchema),
  authController.resetPassword
);

import { prisma } from '../config/prisma';
borrowerRouter.get(
  '/branches',
  asyncHandler(async (req, res) => {
    const branches = await prisma.branch.findMany({
      select: { name: true, ifscCode: true, city: true, state: true }
    });
    res.status(200).json(new ApiResponse(200, 'Branches retrieved successfully', branches));
  })
);

// ==========================================
// EMPLOYEE ROUTES (/api/v1/employee)
// ==========================================
const employeeRouter = Router();

employeeRouter.post(
  '/login',
  validate(loginSchema),
  authController.employeeLogin
);
employeeRouter.post(
  '/change-password',
  authenticate,
  authController.employeeChangePassword
);
employeeRouter.post(
  '/forget-password',
  validate(forgetPasswordSchema),
  authController.forgotPassword
);
employeeRouter.post(
  '/verify-forgot-password-otp',
  validate(verifyOtpSchema),
  authController.verifyForgotPasswordOtp
);
employeeRouter.post(
  '/reset-password',
  validate(resetPasswordSchema),
  authController.resetPassword
);

// ==========================================
// GLOBAL AUTH ROUTES (/api/v1/auth)
// ==========================================
const globalAuthRouter = Router();

globalAuthRouter.post(
  '/refresh',
  validate(refreshTokenSchema),
  authController.refreshToken
);
globalAuthRouter.post(
  '/logout',
  authenticate,
  authController.logout
);
globalAuthRouter.get(
  '/me',
  authenticate,
  authController.me
);

import kycRouter from '../modules/kyc/kyc.routes';
import utilityRouter from '../utils/pincode';
import uploadRouter from '../modules/upload/upload.routes';
import adminRouter from '../modules/admin/admin.routes';
import kycOfficerRouter from '../modules/kyc/kyc.officer.routes';
import applicationRouter from '../modules/application/application.routes';
import loanRouter from '../modules/loan/loan.routes';
import productRouter from '../modules/product/product.routes';
import officerApplicationRouter from '../modules/application/application.officer.routes';
import managerApplicationRouter from '../modules/application/application.manager.routes';
import messageRouter from '../modules/message/message.routes';
import borrowerMessageRouter from '../modules/message/borrower-message.routes';
import notificationRouter from '../modules/notification/notification.routes';
import { employeeChangePasswordSchema } from '../modules/auth/auth.schema';
import letterRouter from '../modules/letter/letter.routes';
import userRouter from '../modules/auth/user.routes';

// Employee authenticated routes (e.g., change password)
employeeRouter.post(
  '/change-password-auth',
  authenticate,
  validate(employeeChangePasswordSchema),
  authController.employeeChangePassword
);

// Mount Sub-routers
router.use('/admin', adminRouter);
router.use('/borrower', borrowerRouter);
router.use('/employee', employeeRouter);
router.use('/auth', globalAuthRouter);
router.use('/kyc', kycRouter);
router.use('/utility', utilityRouter);
router.use('/upload', uploadRouter);
router.use('/products', productRouter);

// Borrower application and loan routes
router.use('/applications', applicationRouter);
router.use('/loans', loanRouter);
router.use('/letters', letterRouter);
// Protected officer routes
router.use('/officer/kyc', authenticate, authorize(['officer']), kycOfficerRouter);
router.use('/officer/applications', authenticate, authorize(['officer']), officerApplicationRouter);

// Protected manager routes
router.use('/manager/applications', authenticate, authorize(['manager']), managerApplicationRouter);

// Officer chat/message routes
router.use('/officer/messages', authenticate, authorize(['officer']), messageRouter);
router.use('/borrower/messages', authenticate, authorize(['borrower']), borrowerMessageRouter);

// Notification routes (authenticated, all roles)
router.use('/notifications', authenticate, notificationRouter);

// Borrower self-service account routes
router.use('/user', userRouter);

export default router;
