import { Request, Response } from 'express';
import bcrypt from 'bcryptjs';
import { authService } from './auth.service';
import { authRepository } from './auth.repository';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { HTTP_CODES } from '../../constants/http-codes';
import { ApiError } from '../../utils/ApiError';

export class AuthController {
  // ==========================================
  // BORROWER CONTROLLERS
  // ==========================================

  borrowerRegisterInitiate = asyncHandler(async (req: Request, res: Response) => {
    const {
      email, password, name, firstName, lastName,
      middleName, dateOfBirth, gender, educationQualification, nationality, phone
    } = req.body;

    const passwordHash = await bcrypt.hash(password, 10);

    const result = await authService.initiateBorrowerRegister({
      email,
      passwordHash,
      name,
      firstName,
      lastName,
      middleName,
      dateOfBirth,
      gender,
      educationQualification,
      nationality,
      phone,
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, result.message, result));
  });

  borrowerRegisterVerify = asyncHandler(async (req: Request, res: Response) => {
    const { email, otp } = req.body;
    const data = await authService.verifyBorrowerRegister(email, otp);

    res.status(HTTP_CODES.CREATED).json(new ApiResponse(HTTP_CODES.CREATED, 'Borrower registration completed successfully', data));
  });

  borrowerLogin = asyncHandler(async (req: Request, res: Response) => {
    const { email, password } = req.body;
    const data = await authService.loginBorrower({ email, passwordHash: password });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Borrower login successful', data));
  });

  // ==========================================
  // EMPLOYEE CONTROLLERS
  // ==========================================

  employeeLogin = asyncHandler(async (req: Request, res: Response) => {
    const { email, password } = req.body;
    const data = await authService.loginEmployee({ email, passwordHash: password });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Employee login successful', data));
  });

  employeeChangePassword = asyncHandler(async (req: Request, res: Response) => {
    const { currentPassword, newPassword } = req.body;
    const userId = req.user?.userId;
    const email = req.user?.email;

    if (!userId || !email) {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'Unauthorized');
    }

    const data = await authService.changeEmployeePassword(userId, email, currentPassword, newPassword);
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Password changed successfully', data));
  });

  // ==========================================
  // PASSWORD RESET CONTROLLERS (SHARED)
  // ==========================================

  forgotPassword = asyncHandler(async (req: Request, res: Response) => {
    const { email } = req.body;
    const result = await authService.initiateForgotPassword(email);

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, result.message, result));
  });

  verifyForgotPasswordOtp = asyncHandler(async (req: Request, res: Response) => {
    const { email, otp } = req.body;
    const result = await authService.verifyForgotPasswordOtp(email, otp);

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, result.message, result));
  });

  verifyResetToken = asyncHandler(async (req: Request, res: Response) => {
    const { token } = req.body;
    const result = await authService.verifyResetToken(token);

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, result.message, result));
  });

  resetPassword = asyncHandler(async (req: Request, res: Response) => {
    const { newPassword } = req.body;
    const authHeader = req.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'Missing or invalid reset token');
    }
    const token = authHeader.split(' ')[1];
    const result = await authService.resetPassword(token, newPassword);

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, result.message, result));
  });

  // ==========================================
  // REFRESH & PROFILE CONTROLLERS (SHARED / GLOBAL)
  // ==========================================

  refreshToken = asyncHandler(async (req: Request, res: Response) => {
    const { refreshToken } = req.body;
    const tokens = await authService.refreshToken(refreshToken);

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Tokens refreshed successfully', tokens));
  });

  logout = asyncHandler(async (req: Request, res: Response) => {
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Logged out successfully'));
  });

  me = asyncHandler(async (req: Request, res: Response) => {
    if (req.user?.role === 'manager' || req.user?.role === 'officer' || req.user?.role === 'admin') {
      const employee = await authRepository.findBankEmployeeByUserId(req.user.id);
      if (employee) {
        return res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Profile retrieved successfully', {
          id: employee.id,
          userId: req.user.id,
          email: employee.email,
          name: employee.name,
          role: employee.role,
          employeeCode: employee.employeeCode,
          branchName: employee.branch || 'Head Office',
          branchId: employee.ifscCode || 'BR001',
          region: 'National',
          phone: employee.phone || 'N/A'
        }));
      }
    }
    
    // Default fallback
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Profile retrieved successfully', {
      userId: req.user?.id,
      id: req.user?.id,
      ...req.user
    }));
  });
}

export const authController = new AuthController();
