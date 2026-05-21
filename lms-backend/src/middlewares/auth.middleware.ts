import { Request, Response, NextFunction } from 'express';
import { ApiError } from '../utils/ApiError';
import { HTTP_CODES } from '../constants/http-codes';
import { verifyAccessToken, JwtPayload } from '../utils/jwt';
import { asyncHandler } from '../utils/asyncHandler';
import { prisma } from '../config/prisma';

declare global {
  namespace Express {
    interface Request {
      user?: JwtPayload & { id: string; email: string };
    }
  }
}

export const authenticate = asyncHandler(
  async (req: Request, res: Response, next: NextFunction) => {
    const authHeader = req.headers.authorization;

    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'Authentication token missing or invalid');
    }

    const token = authHeader.split(' ')[1];

    try {
      const decoded = verifyAccessToken(token);

      const user = await prisma.user.findUnique({
        where: { id: decoded.userId },
        select: { id: true, email: true },
      });

      if (!user) {
        throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'User not found');
      }

      req.user = { userId: user.id, id: user.id, email: user.email };
      next();
    } catch (error) {
      throw new ApiError(HTTP_CODES.UNAUTHORIZED, 'Invalid or expired token');
    }
  }
);
