import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';

export class NotificationController {
  getNotifications = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;

    const notifications = await prisma.notification.findMany({
      where: { recipientId: userId },
      orderBy: { createdAt: 'desc' },
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Notifications retrieved successfully', notifications));
  });

  markAsRead = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { id } = req.params;

    const notification = await prisma.notification.findFirst({
      where: { id, recipientId: userId },
    });

    if (!notification) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Notification not found');
    }

    const updated = await prisma.notification.update({
      where: { id },
      data: {
        isRead: true,
        readAt: new Date(),
      },
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Notification marked as read successfully', updated));
  });

  markAllAsRead = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;

    await prisma.notification.updateMany({
      where: { recipientId: userId, isRead: false },
      data: {
        isRead: true,
        readAt: new Date(),
      },
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'All notifications marked as read successfully'));
  });

  getUnreadCount = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;

    const count = await prisma.notification.count({
      where: { recipientId: userId, isRead: false },
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Unread count retrieved successfully', { count }));
  });

  clearAll = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;

    await prisma.notification.deleteMany({
      where: { recipientId: userId },
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'All notifications cleared successfully'));
  });

  saveDeviceToken = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { token } = req.body;

    if (!token) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Device token is required');
    }

    await prisma.user.update({
      where: { id: userId },
      data: { fcmToken: token },
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Device token saved successfully'));
  });
}

export const notificationController = new NotificationController();
