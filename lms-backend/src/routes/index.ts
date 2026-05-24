import { Router } from 'express';
import { authController } from '../modules/auth/auth.controller';
import { validate } from '../middlewares/validate.middleware';
import { authenticate } from '../middlewares/auth.middleware';
import { authLimiter } from '../middlewares/rate-limiter';
import {
  borrowerRegisterSchema,
  loginSchema,
  verifyOtpSchema,
  forgetPasswordSchema,
  changePasswordSchema,
  refreshTokenSchema,
} from '../modules/auth/auth.schema';

const router = Router();

// ==========================================
// BORROWER ROUTES (/api/v1/borrower)
// ==========================================
const borrowerRouter = Router();

borrowerRouter.post(
  '/register',
  authLimiter,
  validate(borrowerRegisterSchema),
  authController.borrowerRegisterInitiate
);
borrowerRouter.post(
  '/verify-otp',
  authLimiter,
  validate(verifyOtpSchema),
  authController.borrowerRegisterVerify
);
borrowerRouter.post(
  '/login',
  authLimiter,
  validate(loginSchema),
  authController.borrowerLogin
);
borrowerRouter.post(
  '/forget-password',
  authLimiter,
  validate(forgetPasswordSchema),
  authController.forgotPassword
);
borrowerRouter.post(
  '/verify-forgot-password-otp',
  authLimiter,
  validate(verifyOtpSchema),
  authController.verifyForgotPasswordOtp
);
borrowerRouter.post(
  '/change-password',
  authLimiter,
  validate(changePasswordSchema),
  authController.resetPassword
);

// ==========================================
// EMPLOYEE ROUTES (/api/v1/employee)
// ==========================================
const employeeRouter = Router();

employeeRouter.post(
  '/login',
  authLimiter,
  validate(loginSchema),
  authController.employeeLogin
);
employeeRouter.post(
  '/forget-password',
  authLimiter,
  validate(forgetPasswordSchema),
  authController.forgotPassword
);
employeeRouter.post(
  '/verify-forgot-password-otp',
  authLimiter,
  validate(verifyOtpSchema),
  authController.verifyForgotPasswordOtp
);
employeeRouter.post(
  '/change-password',
  authLimiter,
  validate(changePasswordSchema),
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

// Mount Sub-routers
router.use('/borrower', borrowerRouter);
router.use('/employee', employeeRouter);
router.use('/auth', globalAuthRouter);

export default router;
