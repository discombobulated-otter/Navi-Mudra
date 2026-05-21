import { Request, Response } from 'express';
import { authService } from './auth.service';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { HTTP_CODES } from '../../constants/http-codes';

export class AuthController {
  register = asyncHandler(async (req: Request, res: Response) => {
    const data = await authService.register(req.body);
    res.status(HTTP_CODES.CREATED).json(new ApiResponse(HTTP_CODES.CREATED, 'User registered successfully', data));
  });

  login = asyncHandler(async (req: Request, res: Response) => {
    const data = await authService.login(req.body);
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Login successful', data));
  });

  refreshToken = asyncHandler(async (req: Request, res: Response) => {
    const { refreshToken } = req.body;
    const tokens = await authService.refreshToken(refreshToken);
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Token refreshed successfully', tokens));
  });

  logout = asyncHandler(async (req: Request, res: Response) => {
    // Implement token blacklisting or just clear cookies if using them
    // For now, client just deletes the token
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Logged out successfully'));
  });

  me = asyncHandler(async (req: Request, res: Response) => {
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'User details retrieved', req.user));
  });
}

export const authController = new AuthController();
