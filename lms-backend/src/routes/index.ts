import { Router } from 'express';
import { authController } from '../modules/auth/auth.controller';
import { validate } from '../middlewares/validate.middleware';
import { authenticate } from '../middlewares/auth.middleware';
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
  validate(changePasswordSchema),
  authController.resetPassword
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
  '/change-password',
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

// ==========================================
// UTILITY ROUTES (/api/v1/utility)
// ==========================================
const utilityRouter = Router();

utilityRouter.get('/pincode/:code', async (req, res) => {
  const { code } = req.params;

  if (!/^\d{6}$/.test(code)) {
    return res.status(400).json({ error: 'Invalid pincode. Must be 6 digits.' });
  }

  try {
    const response = await fetch(
      `https://api.postalpincode.in/pincode/${code}`
    );
    const data = await response.json();

    if (
      Array.isArray(data) &&
      data[0]?.Status === 'Success' &&
      data[0]?.PostOffice?.length
    ) {
      const office = data[0].PostOffice[0];
      return res.json({
        city: office.District || '',
        state: office.State || '',
        country: office.Country || 'India',
      });
    }

    return res.status(404).json({ error: 'Pincode not found' });
  } catch (err) {
    console.error('Pincode lookup error:', err);
    return res.status(500).json({ error: 'Failed to lookup pincode' });
  }
});

// Mount Sub-routers
router.use('/borrower', borrowerRouter);
router.use('/employee', employeeRouter);
router.use('/auth', globalAuthRouter);
router.use('/utility', utilityRouter);

export default router;
