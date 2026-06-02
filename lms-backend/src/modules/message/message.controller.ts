import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { ApplicationStatus } from '@prisma/client';

export class MessageController {

  // GET /api/v1/officer/messages
  // Lists all loan applications the officer has access to, with latest message & borrower info.
  getConversations = asyncHandler(async (req: Request, res: Response) => {
    const officerId = req.user!.userId;

    const officer = await prisma.bankEmployee.findUnique({
      where: { userId: officerId },
    });

    if (!officer) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    const applications = await prisma.loanApplication.findMany({
      where: {
        OR: [
          { assignedOfficerId: officer.id },
          { ifscCode: officer.ifscCode },
        ],
        status: {
          in: ['submitted', 'under_review', 'escalated', 'approved', 'disbursed'] as ApplicationStatus[],
        },
      },
      include: {
        borrower: {
          include: {
            user: { select: { email: true } },
          },
        },
        loanProduct: { select: { name: true, loanType: true } },
        messages: {
          orderBy: { createdAt: 'desc' },
          take: 1,
          include: {
            sender: { select: { name: true, email: true } },
          },
        },
      },
      orderBy: { updatedAt: 'desc' },
    });

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Conversations retrieved', applications)
    );
  });

  // GET /api/v1/officer/messages/:applicationId
  // Gets all messages for a specific loan application.
  getMessages = asyncHandler(async (req: Request, res: Response) => {
    const { applicationId } = req.params;
    const officerId = req.user!.userId;

    const officer = await prisma.bankEmployee.findUnique({
      where: { userId: officerId },
    });

    if (!officer) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    // Verify officer has access to this application
    const application = await prisma.loanApplication.findFirst({
      where: {
        id: applicationId,
        OR: [
          { assignedOfficerId: officer.id },
          { ifscCode: officer.ifscCode },
        ],
      },
      include: {
        borrower: true,
      },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found or not assigned to you');
    }

    const messages = await prisma.loanMessage.findMany({
      where: { applicationId },
      orderBy: { createdAt: 'asc' },
      include: {
        sender: { select: { name: true, email: true } },
      },
    });

    const borrowerName = application.borrower
      ? `${application.borrower.firstName} ${application.borrower.lastName}`
      : 'Unknown';

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Messages retrieved', {
        messages,
        application: {
          id: application.id,
          loanType: application.loanType,
          status: application.status,
          borrowerName,
        },
      })
    );
  });

  // POST /api/v1/officer/messages/:applicationId
  // Sends a message from the officer to the borrower on a given application.
  sendMessage = asyncHandler(async (req: Request, res: Response) => {
    const { applicationId } = req.params;
    const { message, messageType } = req.body;
    const officerId = req.user!.userId;

    if (!message || !message.trim()) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Message content is required');
    }

    const officer = await prisma.bankEmployee.findUnique({
      where: { userId: officerId },
    });

    if (!officer) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Bank employee profile not found');
    }

    // Verify officer has access
    const application = await prisma.loanApplication.findFirst({
      where: {
        id: applicationId,
        OR: [
          { assignedOfficerId: officer.id },
          { ifscCode: officer.ifscCode },
        ],
      },
      include: {
        borrower: true,
      },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found or not assigned to you');
    }

    const newMessage = await prisma.loanMessage.create({
      data: {
        applicationId,
        senderId: officerId,
        senderRole: 'officer',
        messageType: messageType || 'text',
        message: message.trim(),
        attachmentUrls: [],
      },
      include: {
        sender: { select: { name: true, email: true } },
      },
    });

    // Notify the borrower about the new message
    if (application.borrower) {
      await prisma.notification.create({
        data: {
          recipientId: application.borrower.userId,
          type: 'general',
          title: 'New Message from Loan Officer',
          message: 'You have a new message regarding your loan application.',
          metadata: { applicationId } as any,
        },
      });
    }

    res.status(HTTP_CODES.CREATED).json(
      new ApiResponse(HTTP_CODES.CREATED, 'Message sent successfully', newMessage)
    );
  });
}

export const messageController = new MessageController();
