import { Router, Request, Response } from 'express';
import { authenticate, authorize } from '../../middlewares/auth.middleware';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { prisma } from '../../config/prisma';
import { auditService } from '../audit/audit.service';
import { logger } from '../../config/logger';
import { sendDeactivationRequestConfirmationEmail } from '../../services/email.service';

const userRouter = Router();

// All routes require authenticated borrower
userRouter.use(authenticate, authorize(['borrower']));

/**
 * POST /user/deactivate-request
 *
 * Allows a borrower to request account deactivation.
 * Blocked if the user has any active loans.
 * On success: sets BorrowerProfile.status = 'deactivation_pending', sends confirmation email.
 */
userRouter.post(
  '/deactivate-request',
  asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;

    // Find the borrower profile
    const profile = await prisma.borrowerProfile.findUnique({
      where: { userId },
      include: { user: true },
    });

    if (!profile) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    // Check for active loans
    const activeLoans = await prisma.activeLoan.count({
      where: { borrowerId: profile.id, loanStatus: 'active' },
    });

    if (activeLoans > 0) {
      throw new ApiError(
        422,
        'Account cannot be deactivated: you have active outstanding loans. Please close all loans before requesting deactivation.'
      );
    }

    // Also check for pending EMIs (overdue)
    const pendingApplications = await prisma.loanApplication.count({
      where: {
        borrowerId: profile.id,
        status: { in: ['submitted', 'under_review', 'approved', 'escalated'] },
      },
    });

    if (pendingApplications > 0) {
      throw new ApiError(
        422,
        'Account cannot be deactivated: you have pending loan applications under review.'
      );
    }

    // Update status to deactivation_pending
    await prisma.borrowerProfile.update({
      where: { id: profile.id },
      data: { status: 'deactivation_pending' },
    });

    // Invalidate all sessions immediately
    await prisma.borrowerSession.updateMany({
      where: { borrowerId: profile.id },
      data: { isLoggedIn: false, sessionToken: null },
    });

    // Send confirmation email (non-blocking)
    const name = `${profile.firstName} ${profile.lastName}`;
    sendDeactivationRequestConfirmationEmail(profile.user.email, name).catch((err) =>
      logger.warn({ email: profile.user.email }, 'Deactivation confirmation email failed')
    );

    // Audit log
    auditService.log({
      action: 'user_deactivation_requested',
      actorId: userId,
      actorName: name,
      actorRole: 'borrower',
      entityType: 'user',
      entityId: userId,
      entityRef: profile.user.email,
      details: `Borrower requested account deactivation: ${profile.user.email}`,
      req,
    });

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'Deactivation request submitted. Your account will be processed for deletion.', {
        status: 'deactivation_pending',
      })
    );
  })
);

export default userRouter;
