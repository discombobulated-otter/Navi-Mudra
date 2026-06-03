import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { createNotification } from '../../services/notification.service';

export class TicketController {
  createTicket = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { title, description, screenshots } = req.body;

    if (!title || !description) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Title and description are required');
    }

    const ticket = await prisma.supportTicket.create({
      data: {
        userId,
        title,
        description,
        screenshots: screenshots || [],
      },
    });

    await createNotification({
      recipientId: userId,
      type: 'general',
      title: 'Support request received',
      message: 'We created a ticket for your request. Our team will respond soon.',
    });

    res.status(HTTP_CODES.CREATED).json(new ApiResponse(HTTP_CODES.CREATED, 'Support ticket created successfully', ticket));
  });
}

export const ticketController = new TicketController();
