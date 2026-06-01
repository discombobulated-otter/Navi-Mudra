import { Request, Response, NextFunction } from 'express';
import { ApiError } from '../utils/ApiError';
import { HTTP_CODES } from '../constants/http-codes';

/**
 * Middleware factory that restricts a route to specific roles.
 * Must be used AFTER the `authenticate` middleware (which populates req.user).
 *
 * Usage: router.post('/admin/employees', authenticate, requireRole('admin'), controller.createEmployee)
 */
export const requireRole = (...roles: string[]) => {
  return (req: Request, res: Response, next: NextFunction) => {
    const user = req.user as any;
    if (!user || !roles.includes(user.role)) {
      throw new ApiError(
        HTTP_CODES.FORBIDDEN,
        `Access denied. Required role(s): ${roles.join(', ')}`
      );
    }
    next();
  };
};
