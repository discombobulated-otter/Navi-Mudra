import bcrypt from 'bcryptjs';
import { authRepository } from './auth.repository';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { generateAccessToken, generateRefreshToken, verifyRefreshToken } from '../../utils/jwt';
import { Prisma } from '@prisma/client';

export class AuthService {
  async register(data: Prisma.UserCreateInput) {
    const existingUser = await authRepository.findUserByEmail(data.email);
    if (existingUser) {
      throw new ApiError(HTTP_CODES.CONFLICT, 'User already exists');
    }

    const hashedPassword = await bcrypt.hash(data.password, 10);
    const user = await authRepository.createUser({ ...data, password: hashedPassword });

    const payload = { userId: user.id };
    const accessToken = generateAccessToken(payload);
    const refreshToken = generateRefreshToken(payload);

    return {
      user: { id: user.id, email: user.email, name: user.name },
      tokens: { accessToken, refreshToken },
    };
  }

  async login(data: Prisma.UserCreateInput) {
    const user = await authRepository.findUserByEmail(data.email);
    if (!user) {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'Invalid credentials');
    }

    const isPasswordValid = await bcrypt.compare(data.password, user.password);
    if (!isPasswordValid) {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'Invalid credentials');
    }

    const payload = { userId: user.id };
    const accessToken = generateAccessToken(payload);
    const refreshToken = generateRefreshToken(payload);

    return {
      user: { id: user.id, email: user.email, name: user.name },
      tokens: { accessToken, refreshToken },
    };
  }

  async refreshToken(token: string) {
    try {
      const decoded = verifyRefreshToken(token);
      const user = await authRepository.findUserById(decoded.userId);

      if (!user) {
        throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'User not found');
      }

      const payload = { userId: user.id };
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
