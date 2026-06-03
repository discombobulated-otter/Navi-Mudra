import bcrypt from 'bcryptjs';
import { authRepository } from './auth.repository';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { generateAccessToken, generateRefreshToken, verifyRefreshToken, verifyAccessToken, JwtPayload } from '../../utils/jwt';
import { prisma } from '../../config/prisma';
import { logger } from '../../config/logger';
import { sendOtp } from '../../services/email.service';
import { otpCache as redisOtpCache } from '../../config/redis';
import { auditService } from '../audit/audit.service';

// OTP persistence using Prisma Otp model with TTL
interface OtpCache {
  otp: string;
  expiresAt: number;
  purpose: 'register' | 'reset-password';
  data?: any;
}

export class AuthService {
  // In-memory cache for fallback when Redis is down
  private localOtpCache = new Map<string, OtpCache>();

  // Helper to store OTP in Redis, fallback to DB
  private async storeOtp(email: string, otp: string, purpose: 'register' | 'reset-password', data?: any) {
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000); // 10 minutes
    const cacheData: OtpCache = { otp, expiresAt: expiresAt.getTime(), purpose, data };
    const key = `${purpose}:${email}`;

    // Try Redis first
    const redisSuccess = await redisOtpCache.set(key, cacheData, 10 * 60);

    // If Redis fails, use DB
    if (!redisSuccess) {
      await prisma.otp.create({
        data: {
          email,
          otp,
          expiresAt,
          purpose,
        },
      });
      // In-memory fallback if DB used
      if (purpose === 'register' && data) {
        this.localOtpCache.set(email, cacheData);
      }
    }
  }

  // Helper to retrieve OTP
  private async getOtp(email: string, purpose: 'register' | 'reset-password') {
    const key = `${purpose}:${email}`;

    // Try Redis first
    const cache = await redisOtpCache.get<OtpCache>(key);
    if (cache && cache.purpose === purpose) {
      return cache;
    }

    // If not found in Redis (or Redis failed), try local cache
    if (purpose === 'register') {
      const local = this.localOtpCache.get(email);
      if (local && local.purpose === 'register') {
        return local;
      }
    }

    // Try DB as last fallback
    const record = await prisma.otp.findFirst({
      where: { email, purpose },
      orderBy: { createdAt: 'desc' },
    });

    if (!record) return null;
    return {
      otp: record.otp,
      expiresAt: record.expiresAt.getTime(),
      purpose: record.purpose as any,
    } as OtpCache;
  }

  // Helper to delete OTP records
  private async deleteOtp(email: string, purpose: 'register' | 'reset-password') {
    const key = `${purpose}:${email}`;
    
    // Try Redis first
    await redisOtpCache.del(key);

    // Always clear DB/local just in case
    await prisma.otp.deleteMany({ where: { email, purpose } });
    if (purpose === 'register') {
      this.localOtpCache.delete(email);
    }
  }

  // Helpers
  private generateNumericOtp(): string {
    return Math.floor(100000 + Math.random() * 900000).toString(); // 6 digit OTP
  }

  private getAvatarUrl(name: string | null, email: string): string {
    const queryName = name || email.split('@')[0];
    return `https://ui-avatars.com/api/?name=${encodeURIComponent(queryName)}&background=6366f1&color=fff&bold=true`;
  }

  // ==========================================
  // BORROWER AUTH FLOWS
  // ==========================================

  async initiateBorrowerRegister(data: {
    email: string;
    passwordHash: string;
    name?: string;
    firstName: string;
    middleName?: string;
    lastName: string;
    dateOfBirth?: string | Date;
    gender?: string;
    educationQualification?: string;
    nationality?: string;
    phone?: string;
  }) {
    const existingUser = await authRepository.findUserByEmail(data.email);
    if (existingUser) {
      throw new ApiError(HTTP_CODES.CONFLICT, 'User with this email already exists');
    }

    if (data.phone) {
      const existingPhone = await prisma.borrowerProfile.findUnique({
        where: { phone: data.phone },
      });
      if (existingPhone) {
        throw new ApiError(HTTP_CODES.CONFLICT, 'User with this phone number already exists');
      }
    }

    const otp = this.generateNumericOtp();
    const expiresAt = Date.now() + 10 * 60 * 1000; // 10 minutes

    // Store OTP in DB and cache registration data
    await this.storeOtp(data.email, otp, 'register', data);

    await sendOtp(data.email, otp, 'register');
    
    logger.info({ email: data.email, otp }, '🔑 Registration OTP generated');

    return {
      message: 'OTP sent to email. Please verify to complete registration.',
      // Return OTP in development for testing
      ...(process.env.NODE_ENV !== 'production' && { devOtp: otp }),
    };
  }

  async verifyBorrowerRegister(email: string, otp: string) {
    const cache = await this.getOtp(email, 'register');
    if (!cache || cache.purpose !== 'register' || cache.otp !== otp) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Invalid or expired OTP');
    }
    if (Date.now() > cache.expiresAt) {
      await this.deleteOtp(email, 'register');
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'OTP has expired');
    }

    const { passwordHash, name, firstName, middleName, lastName, dateOfBirth, gender, educationQualification, nationality, phone } = cache.data;

    if (phone) {
      const existingPhone = await prisma.borrowerProfile.findUnique({
        where: { phone },
      });
      if (existingPhone) {
        throw new ApiError(HTTP_CODES.CONFLICT, 'User with this phone number already exists');
      }
    }

    // Transaction to create User and BorrowerProfile
    const result = await prisma.$transaction(async (tx:any) => {
      const user = await tx.user.create({
        data: {
          email,
          password: passwordHash,
          name: name || `${firstName} ${lastName}`,
        },
      });

      const borrower = await tx.borrowerProfile.create({
        data: {
          userId: user.id,
          firstName,
          middleName,
          lastName,
          dateOfBirth: dateOfBirth ? new Date(dateOfBirth) : null,
          gender,
          educationQualification,
          nationality,
          phone,
        },
      });

      return { user, borrower };
    });

    await this.deleteOtp(email, 'register');
    const image = this.getAvatarUrl(result.user.name, result.user.email);
    const payload: JwtPayload = {
      userId: result.user.id,
      role: 'borrower',
      image,
      name: result.user.name,
      email: result.user.email,
    };

    const accessToken = generateAccessToken(payload);
    const refreshToken = generateRefreshToken(payload);

    // Audit: borrower registered
    auditService.log({
      action: 'user_registered',
      actorId: result.user.id,
      actorName: result.user.name ?? email,
      actorRole: 'borrower',
      entityType: 'user',
      entityId: result.user.id,
      entityRef: email,
      details: `New borrower account created: ${result.user.name ?? email}`,
    });

    return {
      user: {
        id: result.user.id,
        email: result.user.email,
        name: result.user.name,
        role: 'borrower',
        image,
      },
      tokens: { accessToken, refreshToken },
    };
  }

  async loginBorrower(data: { email: string; passwordHash: string }) {
    const user = await authRepository.findUserWithBorrowerProfile(data.email);
    if (!user || !user.borrowerProfile) {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'Invalid credentials');
    }

    // Block deleted accounts from logging in
    if (user.isDeleted) {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'Account has been permanently deleted.');
    }

    // Block suspended or deactivated borrowers with specific messages
    const borrowerStatus = user.borrowerProfile.status;
    if (borrowerStatus === 'suspended') {
      throw new ApiError(HTTP_CODES.FORBIDDEN, 'Account Suspended. Please contact support.');
    }
    if (borrowerStatus === 'deactivation_pending' || borrowerStatus === 'deactivated') {
      throw new ApiError(HTTP_CODES.FORBIDDEN, 'Account is deactivated. Contact support if you believe this is an error.');
    }

    const isPasswordValid = await bcrypt.compare(data.passwordHash, user.password);
    if (!isPasswordValid) {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'Invalid credentials');
    }

    const image = this.getAvatarUrl(user.name, user.email);
    const payload: JwtPayload = {
      userId: user.id,
      role: 'borrower',
      image,
      name: user.name,
      email: user.email,
    };

    const accessToken = generateAccessToken(payload);
    const refreshToken = generateRefreshToken(payload);

    return {
      user: {
        id: user.id,
        email: user.email,
        name: user.name,
        role: 'borrower',
        image,
      },
      tokens: { accessToken, refreshToken },
    };
  }

  // ==========================================
  // EMPLOYEE AUTH FLOWS
  // ==========================================

  async loginEmployee(data: { email: string; passwordHash: string }) {
    const user = await authRepository.findUserByEmail(data.email);
    if (!user) {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'Invalid credentials');
    }

    // Block permanently deleted accounts
    if (user.isDeleted) {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'Account has been permanently deleted.');
    }

    const employee = await authRepository.findBankEmployeeByEmail(data.email);
    if (!employee) {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'Access denied. Not a bank employee.');
    }
    
    if (employee.status !== 'active') {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, `Account is ${employee.status}. Contact administrator.`);
    }

    const isPasswordValid = await bcrypt.compare(data.passwordHash, user.password);
    if (!isPasswordValid) {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'Invalid credentials');
    }

    const role = employee.role as 'officer' | 'manager' | 'admin';
    const image = this.getAvatarUrl(user.name, user.email);
    const payload: JwtPayload = {
      userId: user.id,
      role,
      image,
      name: user.name,
      email: user.email,
    };

    const accessToken = generateAccessToken(payload);
    const refreshToken = generateRefreshToken(payload);

    return {
      user: {
        id: user.id,
        email: user.email,
        name: user.name,
        role,
        image,
      },
      tokens: { accessToken, refreshToken },
      mustChangePassword: employee.mustChangePassword,
    };
  }

  async changeEmployeePassword(userId: string, email: string, currentPasswordRaw: string, newPasswordRaw: string) {
    const user = await authRepository.findUserById(userId);
    if (!user) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'User not found');
    }

    const isPasswordValid = await bcrypt.compare(currentPasswordRaw, user.password);
    if (!isPasswordValid) {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'Invalid current password');
    }

    const newPasswordHash = await bcrypt.hash(newPasswordRaw, 10);
    await authRepository.updateBankEmployeePassword(email, newPasswordHash);

    return { message: 'Password changed successfully' };
  }

  // ==========================================
  // PASSWORD RESET FLOWS (GLOBAL / SHARED)
  // ==========================================

  async initiateForgotPassword(email: string) {
    const user = await authRepository.findUserByEmail(email);
    if (!user) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'User with this email does not exist');
    }

    const otp = this.generateNumericOtp();
    await this.storeOtp(email, otp, 'reset-password');

    // Send OTP via email
    await sendOtp(email, otp, 'reset-password');

    logger.info({ email }, '🔑 Password reset OTP generated');

    return {
      message: 'Password reset OTP sent to email.',
      ...(process.env.NODE_ENV !== 'production' && { devOtp: otp }),
    };
  }

  async verifyForgotPasswordOtp(email: string, otp: string) {
    const cache = await this.getOtp(email, 'reset-password');
    if (!cache || cache.purpose !== 'reset-password' || cache.otp !== otp) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Invalid or expired OTP');
    }
    if (Date.now() > cache.expiresAt) {
      await this.deleteOtp(email, 'reset-password');
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'OTP has expired');
    }

    const user = await authRepository.findUserByEmail(email);
    if (!user) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'User not found');
    }

    // Determine role (for token)
    let role = 'borrower';
    const employee = await authRepository.findBankEmployeeByEmail(email);
    if (employee) {
      role = employee.role;
    }

    // Create JWT token for password reset
    const resetPayload: JwtPayload = {
      userId: user.id,
      role: role as any,
      image: this.getAvatarUrl(user.name, user.email),
      name: user.name,
      email: user.email,
      purpose: 'reset',
    };
    const resetToken = generateAccessToken(resetPayload);

    // Delete OTP as it is now successfully verified
    await this.deleteOtp(email, 'reset-password');

    return {
      message: 'OTP verified successfully.',
      token: resetToken,
    };
  }

  // JWT based verification – validates token integrity and expiration.
  async verifyResetToken(token: string) {
    try {
      const payload = verifyAccessToken(token) as JwtPayload;
      if (payload.purpose !== 'reset') {
        throw new Error('Invalid token purpose');
      }
      return { email: payload.email, message: 'Token verified. You can now reset your password.' };
    } catch (error) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Invalid or expired reset token');
    }
  }

  async resetPassword(token: string, newPassword: string) {
    // Verify token and extract email
    const { email } = await this.verifyResetToken(token);
    const passwordHash = await bcrypt.hash(newPassword, 10);
    const user = await authRepository.findUserByEmail(email);
    if (!user) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'User not found');
    }
    await authRepository.updateUserPassword(user.id, passwordHash);
    return { message: 'Password has been successfully updated.' };
  }

  // ==========================================
  // REFRESH TOKEN FLOW
  // ==========================================

  async refreshToken(token: string) {
    try {
      const decoded = verifyRefreshToken(token);
      const user = await authRepository.findUserById(decoded.userId);

      if (!user) {
        throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'User not found');
      }

      const image = this.getAvatarUrl(user.name, user.email);
      const payload: JwtPayload = {
        userId: user.id,
        role: decoded.role,
        image,
        name: user.name,
        email: user.email,
      };

      const newAccessToken = generateAccessToken(payload);
      const newRefreshToken = generateRefreshToken(payload);

      return {
        accessToken: newAccessToken,
        refreshToken: newRefreshToken,
      };
    } catch (error) {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'Invalid refresh token');
    }
  }
}

export const authService = new AuthService();
