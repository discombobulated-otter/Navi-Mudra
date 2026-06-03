import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { ApplicationStatus } from '@prisma/client';
import { broadcastToApplicationRoom } from '../../config/websocket';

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
        assignedOfficerId: officer.id,
        status: {
          in: ['submitted', 'under_review', 'escalated', 'approved', 'disbursed'] as ApplicationStatus[],
        },
      },
      select: {
        id: true,
        loanType: true,
        status: true,
        requestedAmount: true,
        borrower: {
          select: {
            id: true,
            firstName: true,
            lastName: true,
            phone: true,
            user: { select: { email: true } },
          },
        },
        loanProduct: { select: { name: true, loanType: true } },
        messages: {
          orderBy: { createdAt: 'desc' as const },
          take: 1,
          select: {
            id: true,
            applicationId: true,
            senderId: true,
            senderRole: true,
            messageType: true,
            message: true,
            attachmentUrls: true,
            createdAt: true,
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
        assignedOfficerId: officer.id,
      },
      select: {
        id: true,
        loanType: true,
        status: true,
        borrower: {
          select: { firstName: true, lastName: true },
        },
      },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found or not assigned to you');
    }

    const messages = await prisma.loanMessage.findMany({
      where: { applicationId },
      orderBy: { createdAt: 'asc' },
      select: {
        id: true,
        applicationId: true,
        senderId: true,
        senderRole: true,
        messageType: true,
        message: true,
        attachmentUrls: true,
        createdAt: true,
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
        assignedOfficerId: officer.id,
      },
      select: {
        id: true,
        borrower: {
          select: { userId: true },
        },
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
      select: {
        id: true,
        applicationId: true,
        senderId: true,
        senderRole: true,
        messageType: true,
        message: true,
        attachmentUrls: true,
        createdAt: true,
        sender: { select: { name: true, email: true } },
      },
    });

    // Broadcast message via WebSockets to subscribed app clients
    broadcastToApplicationRoom(applicationId, newMessage);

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

  // GET /api/v1/borrower/messages/:applicationId
  // Gets all messages for a borrower's loan application.
  getBorrowerMessages = asyncHandler(async (req: Request, res: Response) => {
    const { applicationId } = req.params;
    const userId = req.user!.userId;

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
    });

    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    // Verify the application belongs to this borrower
    const application = await prisma.loanApplication.findFirst({
      where: { id: applicationId, borrowerId: borrower.id },
      select: {
        id: true,
        loanType: true,
        status: true,
        assignedOfficerId: true,
        borrower: {
          select: { firstName: true, lastName: true },
        },
      },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found');
    }

    if (!application.assignedOfficerId) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'No loan officer is assigned to this application.');
    }

    const messages = await prisma.loanMessage.findMany({
      where: { applicationId },
      orderBy: { createdAt: 'asc' },
      select: {
        id: true,
        applicationId: true,
        senderId: true,
        senderRole: true,
        messageType: true,
        message: true,
        attachmentUrls: true,
        createdAt: true,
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

  // POST /api/v1/borrower/messages/:applicationId
  // Sends a message from the borrower on a given application.
  sendBorrowerMessage = asyncHandler(async (req: Request, res: Response) => {
    const { applicationId } = req.params;
    const { message } = req.body;
    const userId = req.user!.userId;

    if (!message || !message.trim()) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Message content is required');
    }

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
    });

    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    // Verify the application belongs to this borrower
    const application = await prisma.loanApplication.findFirst({
      where: { id: applicationId, borrowerId: borrower.id },
      select: {
        id: true,
        assignedOfficerId: true,
        assignedOfficer: {
          select: { userId: true },
        },
      },
    });

    if (!application) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Application not found');
    }

    if (!application.assignedOfficerId) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Cannot send message. No loan officer is assigned to this application.');
    }

    const newMessage = await prisma.loanMessage.create({
      data: {
        applicationId,
        senderId: userId,
        senderRole: 'borrower',
        messageType: 'text',
        message: message.trim(),
        attachmentUrls: [],
      },
      select: {
        id: true,
        applicationId: true,
        senderId: true,
        senderRole: true,
        messageType: true,
        message: true,
        attachmentUrls: true,
        createdAt: true,
        sender: { select: { name: true, email: true } },
      },
    });

    // Broadcast message via WebSockets to subscribed app clients
    broadcastToApplicationRoom(applicationId, newMessage);

    // Notify the assigned officer about the new message
    if (application.assignedOfficer) {
      await prisma.notification.create({
        data: {
          recipientId: application.assignedOfficer.userId,
          type: 'general',
          title: 'New Message from Borrower',
          message: 'You have a new message regarding a loan application.',
          metadata: { applicationId } as any,
        },
      });
    }

    res.status(HTTP_CODES.CREATED).json(
      new ApiResponse(HTTP_CODES.CREATED, 'Message sent successfully', newMessage)
    );
  });
}

// Trigger dev server reload to reset Prisma query engine connections
export const messageController = new MessageController();

