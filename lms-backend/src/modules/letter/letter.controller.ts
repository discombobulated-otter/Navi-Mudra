import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { SanctionLetterStatus, ApplicationStatus, ActiveLoanStatus, EMIStatus } from '@prisma/client';

export class LetterController {
  getSanctionLetters = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
    });

    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    // Auto-generate a mock sanction letter for any application in 'submitted', 'under_review', 'approved', 'sanctioned', or 'disbursed'
    // that doesn't have a sanction letter yet. This guarantees borrower can complete the flow.
    const pendingApps = await prisma.loanApplication.findMany({
      where: {
        borrowerId: borrower.id,
        status: { in: ['submitted', 'under_review', 'approved', 'sanctioned', 'disbursed'] as ApplicationStatus[] },
        sanctionLetters: { none: {} },
      },
      include: {
        loanProduct: true,
      },
    });

    for (const app of pendingApps) {
      const sanctionAmount = app.requestedAmount;
      const sanctionInterestRate = app.loanProduct.interestRate;
      const tenureMonths = app.tenureMonths;
      
      // Calculate EMI
      const r = (sanctionInterestRate / 100.0) / 12.0;
      const emi = r > 0 
        ? (sanctionAmount * r * Math.pow(1 + r, tenureMonths)) / (Math.pow(1 + r, tenureMonths) - 1)
        : sanctionAmount / tenureMonths;

      const totalRepayableAmount = emi * tenureMonths;
      const processingFee = app.loanProduct.processingFee;
      
      const isApprovedOrDisbursed = ['approved', 'sanctioned', 'disbursed'].includes(app.status);

      await prisma.sanctionLetter.create({
        data: {
          applicationId: app.id,
          borrowerId: borrower.id,
          sanctionAmount,
          sanctionInterestRate,
          tenureMonths,
          monthlyEmi: emi,
          totalRepayableAmount,
          processingFee,
          sanctionDate: new Date(),
          validUntilDate: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000), // Valid for 7 days
          status: (isApprovedOrDisbursed ? 'accepted' : 'sent') as SanctionLetterStatus,
          sentAt: new Date(),
          acceptedAt: isApprovedOrDisbursed ? new Date() : null,
        },
      });
    }

    const letters = await prisma.sanctionLetter.findMany({
      where: { borrowerId: borrower.id },
      include: {
        application: true,
      },
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Sanction letters retrieved successfully', letters));
  });

  acceptLetter = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { id } = req.params;

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
    });

    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    const letter = await prisma.sanctionLetter.findFirst({
      where: { id, borrowerId: borrower.id },
    });

    if (!letter) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Sanction letter not found');
    }

    const result = await prisma.$transaction(async (tx: any) => {
      // 1. Accept letter
      const updatedLetter = await tx.sanctionLetter.update({
        where: { id },
        data: {
          status: 'accepted' as SanctionLetterStatus,
          acceptedAt: new Date(),
        },
      });

      // 2. Approve and disburse application (transits immediately to disbursed in db so active loans are available)
      const updatedApp = await tx.loanApplication.update({
        where: { id: letter.applicationId },
        data: {
          status: 'disbursed' as ApplicationStatus,
          approvalDate: new Date(),
          approvedAmount: letter.sanctionAmount,
          interestRate: letter.sanctionInterestRate,
          tenureMonths: letter.tenureMonths,
          emiAmount: letter.monthlyEmi,
          totalRepayment: letter.totalRepayableAmount,
          disbursementDate: new Date(),
          disbursedAmount: letter.sanctionAmount,
          outstandingBalance: letter.totalRepayableAmount,
        },
      });

      // 3. Create active loan
      const activeLoan = await tx.activeLoan.create({
        data: {
          applicationId: letter.applicationId,
          borrowerId: borrower.id,
          loanStatus: 'active' as ActiveLoanStatus,
          disbursedAmount: letter.sanctionAmount,
          disbursedDate: new Date(),
          expectedClosureDate: new Date(Date.now() + letter.tenureMonths * 30 * 24 * 60 * 60 * 1000),
          totalRepaidAmount: 0,
        },
      });

      // 4. Generate EMI schedule
      const emiAmount = letter.monthlyEmi;
      const principalShare = letter.sanctionAmount / letter.tenureMonths;
      const interestShare = emiAmount - principalShare;

      for (let i = 1; i <= letter.tenureMonths; i++) {
        const dueDate = new Date();
        dueDate.setMonth(dueDate.getMonth() + i);

        await tx.eMIEntry.create({
          data: {
            loanId: activeLoan.id,
            emiNumber: i,
            dueDate,
            amount: emiAmount,
            principalAmount: principalShare,
            interestAmount: interestShare,
            pendingAmount: emiAmount,
            status: 'upcoming' as EMIStatus,
          },
        });
      }

      // Create user notification
      await tx.notification.create({
        data: {
          recipientId: userId,
          type: 'approval',
          title: 'Loan Disbursed',
          message: `Your ${updatedApp.loanType} loan of ₹${Intl.NumberFormat('en-IN').format(letter.sanctionAmount)} has been disbursed successfully.`,
          metadata: { loanId: activeLoan.id, applicationId: letter.applicationId } as any,
        },
      });

      return { letter: updatedLetter, application: updatedApp, activeLoan };
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Sanction letter accepted and loan disbursed', result));
  });
}

export const letterController = new LetterController();
