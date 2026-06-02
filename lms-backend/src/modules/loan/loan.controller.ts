import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { EMIStatus, ActiveLoanStatus } from '@prisma/client';
import { auditService } from '../audit/audit.service';

export class LoanController {
  getActiveLoans = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
    });

    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    const loans = await prisma.activeLoan.findMany({
      where: { borrowerId: borrower.id },
      include: {
        emiSchedule: true,
        application: true,
      },
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Loans retrieved successfully', loans));
  });

  payEMI = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { loanId, emiNumber, amount } = req.body;

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
      include: { user: true },
    });

    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    const loan = await prisma.activeLoan.findFirst({
      where: { id: loanId, borrowerId: borrower.id },
      include: { emiSchedule: true },
    });

    if (!loan) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Active loan not found');
    }

    const emi = loan.emiSchedule.find((e) => e.emiNumber === Number(emiNumber));
    if (!emi) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'EMI entry not found');
    }

    await prisma.eMIEntry.update({
      where: { id: emi.id },
      data: {
        status: 'paid' as EMIStatus,
        paidDate: new Date(),
        pendingAmount: 0,
        paidAmount: Number(amount),
      },
    });

    const allEmis = await prisma.eMIEntry.findMany({
      where: { loanId },
    });
    const pendingEmis = allEmis.filter((e) => e.status !== 'paid');

    let loanStatus = loan.loanStatus;
    let actualClosureDate = loan.actualClosureDate;
    if (pendingEmis.length === 0) {
      loanStatus = 'closed' as ActiveLoanStatus;
      actualClosureDate = new Date();
    }

    const updatedLoan = await prisma.activeLoan.update({
      where: { id: loanId },
      data: {
        totalRepaidAmount: loan.totalRepaidAmount + Number(amount),
        loanStatus,
        actualClosureDate,
      },
      include: {
        emiSchedule: true,
        application: true,
      },
    });

    // Create notification for successful EMI payment
    const { createNotification } = require('../../services/notification.service');
    await createNotification({
      recipientId: userId,
      type: 'emi_reminder',
      title: 'EMI Payment Successful',
      message: `Your EMI #${emiNumber} of ₹${Intl.NumberFormat('en-IN').format(amount)} has been paid successfully.`,
      metadata: { loanId, emiNumber: String(emiNumber) } as any,
      recipientEmail: (borrower as any).user.email,
      recipientName: (borrower as any).user.name || borrower.firstName,
    });

    // Audit
    auditService.log({
      action: 'emi_paid',
      actorId: userId,
      actorName: borrower.firstName + ' ' + borrower.lastName,
      actorRole: 'borrower',
      entityType: 'loan',
      entityId: loanId,
      entityRef: `LOAN-${loanId.slice(0, 8).toUpperCase()}`,
      details: `EMI #${emiNumber} paid. Amount: ₹${Intl.NumberFormat('en-IN').format(amount)}`,
      req,
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'EMI paid successfully', updatedLoan));
  });
}

export const loanController = new LoanController();
