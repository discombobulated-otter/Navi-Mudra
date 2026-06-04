import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import { EMIStatus, ActiveLoanStatus } from '@prisma/client';
import { auditService } from '../audit/audit.service';
import { buildEMIReceipt, createRazorpayOrder, getRazorpayConfig, verifyRazorpayPayment } from '../../services/razorpay.service';
import PDFDocument from 'pdfkit';
export class LoanController {
  private async recordEMIPayment(
    tx: any,
    loanId: string,
    emiId: string,
    amount: number,
    paymentDetails?: {
      paymentGateway?: string;
      paymentOrderId?: string;
      paymentId?: string;
      paymentSignature?: string;
      paymentStatus?: string;
      paymentMethod?: string;
      paymentReceipt?: string;
      paymentMetadata?: Record<string, unknown>;
    }
  ) {
    const loan = await tx.activeLoan.findFirst({
      where: { id: loanId },
      include: { emiSchedule: true },
    });

    if (!loan) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Active loan not found');
    }

    const emi = loan.emiSchedule.find((entry: any) => entry.id === emiId);
    if (!emi) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'EMI entry not found');
    }

    const paidAmount = Number(emi.paidAmount || 0) + Number(amount);
    const pendingAmount = Math.max(0, Number(emi.pendingAmount || 0) - Number(amount));
    const status = pendingAmount === 0 ? 'paid' as EMIStatus : 'partial' as EMIStatus;

    await tx.eMIEntry.update({
      where: { id: emiId },
      data: {
        status,
        paidDate: new Date(),
        pendingAmount,
        paidAmount,
        transactionId: paymentDetails?.paymentId || emi.transactionId || null,
        paymentGateway: paymentDetails?.paymentGateway || emi.paymentGateway || null,
        paymentOrderId: paymentDetails?.paymentOrderId || emi.paymentOrderId || null,
        paymentId: paymentDetails?.paymentId || emi.paymentId || null,
        paymentSignature: paymentDetails?.paymentSignature || emi.paymentSignature || null,
        paymentStatus: paymentDetails?.paymentStatus || 'captured',
        paymentMethod: paymentDetails?.paymentMethod || emi.paymentMethod || null,
        paymentReceipt: paymentDetails?.paymentReceipt || emi.paymentReceipt || null,
        paymentMetadata: paymentDetails?.paymentMetadata || emi.paymentMetadata || null,
      },
    });

    const allEmis = await tx.eMIEntry.findMany({ where: { loanId } });
    const pendingEmis = allEmis.filter((entry: any) => entry.status !== 'paid');

    let loanStatus = loan.loanStatus;
    let actualClosureDate = loan.actualClosureDate;
    if (pendingEmis.length === 0) {
      loanStatus = 'closed' as ActiveLoanStatus;
      actualClosureDate = new Date();
    }

    return tx.activeLoan.update({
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
  }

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

  createRazorpayOrder = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { loanId, emiNumber, amount } = req.body;
    console.log('[EMI-Razorpay] createRazorpayOrder start', { userId, loanId, emiNumber, amount, headers: req.headers });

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

    const emi = loan.emiSchedule.find((entry) => entry.emiNumber === Number(emiNumber));
    if (!emi) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'EMI entry not found');
    }

    if (emi.status === 'paid') {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'This EMI has already been paid.');
    }

    const paymentAmount = Number(amount || emi.pendingAmount || emi.amount);
    console.log('[EMI-Razorpay] resolved payment amount', { paymentAmount, emiAmount: emi.amount, pendingAmount: emi.pendingAmount, emiStatus: emi.status });
    if (!Number.isFinite(paymentAmount) || paymentAmount <= 0) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'A valid EMI amount is required.');
    }

    try {
      const receipt = buildEMIReceipt(loan.id, emi.emiNumber);
      const order = await createRazorpayOrder(paymentAmount, receipt, {
        loanId,
        emiNumber: String(emi.emiNumber),
        borrowerId: borrower.id,
        userId,
      });

      console.log('[EMI-Razorpay] order created', { orderId: order?.id, receipt: order?.receipt, amount: order?.amount });
      res.status(HTTP_CODES.OK).json(
        new ApiResponse(HTTP_CODES.OK, 'Razorpay order created successfully', {
          order,
          key: getRazorpayConfig(),
          amount: paymentAmount,
          emi,
        })
      );
    } catch (error) {
      console.error('[EMI-Razorpay] order creation failed', error);
      throw error;
    }
  });

  verifyEMIPayment = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const {
      loanId,
      emiNumber,
      razorpay_order_id,
      razorpay_payment_id,
      razorpay_signature,
      amount,
      paymentMethod,
    } = req.body;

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

    const emi = loan.emiSchedule.find((entry) => entry.emiNumber === Number(emiNumber));
    if (!emi) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'EMI entry not found');
    }

    if (emi.status === 'paid') {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'This EMI has already been paid.');
    }

    const paymentAmount = Number(amount || emi.pendingAmount || emi.amount);
    try {
      await verifyRazorpayPayment(razorpay_order_id, razorpay_payment_id, paymentAmount);
    } catch (error) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, error instanceof Error ? error.message : 'Payment verification failed. Please try again or use a different payment method.');
    }

    const updatedLoan = await prisma.$transaction(async (tx) => {
      const updated = await this.recordEMIPayment(
        tx,
        loanId,
        emi.id,
        paymentAmount,
        {
          paymentGateway: 'razorpay',
          paymentOrderId: razorpay_order_id,
          paymentId: razorpay_payment_id,
          paymentSignature: razorpay_signature,
          paymentStatus: 'captured',
          paymentMethod,
          paymentReceipt: buildEMIReceipt(loan.id, emi.emiNumber, razorpay_payment_id),
          paymentMetadata: {
            amount: paymentAmount,
            currency: 'INR',
            verifiedAt: new Date().toISOString(),
            loanId,
            emiNumber: String(emi.emiNumber),
          },
        }
      );

      return updated;
    });

    const { createNotification } = require('../../services/notification.service');
    await createNotification({
      recipientId: userId,
      type: 'emi_reminder',
      title: 'EMI Payment Successful',
      message: `Your EMI #${emiNumber} of ₹${Intl.NumberFormat('en-IN').format(paymentAmount)} has been paid successfully via Razorpay.`,
      metadata: { loanId, emiNumber: String(emiNumber), paymentId: razorpay_payment_id } as any,
      recipientEmail: borrower.user.email,
      recipientName: borrower.user.name || borrower.firstName,
    });

    auditService.log({
      action: 'emi_paid',
      actorId: userId,
      actorName: borrower.firstName + ' ' + borrower.lastName,
      actorRole: 'borrower',
      entityType: 'loan',
      entityId: loanId,
      entityRef: `LOAN-${loanId.slice(0, 8).toUpperCase()}`,
      details: `EMI #${emiNumber} paid via Razorpay. Amount: ₹${Intl.NumberFormat('en-IN').format(paymentAmount)} Payment ID: ${razorpay_payment_id}`,
      req,
    });

    res.status(HTTP_CODES.OK).json(
      new ApiResponse(HTTP_CODES.OK, 'EMI payment verified and recorded successfully', {
        loan: updatedLoan,
        invoice: {
          invoiceNumber: `INV-EMI-${loanId.slice(0, 8).toUpperCase()}-${emi.emiNumber}`,
          paymentId: razorpay_payment_id,
          orderId: razorpay_order_id,
          amount: paymentAmount,
          status: 'captured',
          paidAt: new Date().toISOString(),
        },
      })
    );
  });

  getPaymentHistory = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;

    const borrower = await prisma.borrowerProfile.findUnique({ where: { userId } });
    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    const loans = await prisma.activeLoan.findMany({
      where: { borrowerId: borrower.id },
      include: { emiSchedule: true, application: true },
    });

    const history = loans
      .flatMap((loan) =>
        (loan.emiSchedule || [])
          .filter((emi) => emi.status === 'paid' || emi.paidAmount > 0)
          .map((emi) => ({
            loanId: loan.id,
            loanLabel: `Loan ${loan.id.slice(0, 8).toUpperCase()}`,
            emiNumber: emi.emiNumber,
            amount: emi.paidAmount || emi.amount,
            paidDate: emi.paidDate,
            transactionId: emi.transactionId || emi.paymentId || null,
            paymentGateway: emi.paymentGateway || 'manual',
            paymentOrderId: emi.paymentOrderId || null,
            paymentStatus: emi.paymentStatus || 'paid',
            invoiceNumber: `INV-EMI-${loan.id.slice(0, 8).toUpperCase()}-${emi.emiNumber}`,
            paymentMethod: emi.paymentMethod || null,
          }))
      )
      .sort((a, b) => Number(new Date(b.paidDate || 0)) - Number(new Date(a.paidDate || 0)));

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Payment history retrieved successfully', history));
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

  downloadEmiReceipt = asyncHandler(async (req: Request, res: Response) => {
    const userId = req.user!.userId;
    const { loanId, emiId } = req.params;

    const borrower = await prisma.borrowerProfile.findUnique({
      where: { userId },
      include: { user: true },
    });

    if (!borrower) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower profile not found');
    }

    const loan = await prisma.activeLoan.findFirst({
      where: { id: loanId, borrowerId: borrower.id },
      include: { application: true },
    });

    if (!loan) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'Active loan not found');
    }

    const emi = await prisma.eMIEntry.findFirst({
      where: { id: emiId, loanId },
    });

    if (!emi) {
      throw new ApiError(HTTP_CODES.NOT_FOUND, 'EMI entry not found');
    }

    if (emi.status !== 'paid') {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Receipt is only available for paid EMIs');
    }

    // Generate PDF
    const doc = new PDFDocument({ margin: 50 });
    
    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename="EMI_Receipt_${emi.emiNumber}.pdf"`);
    
    doc.pipe(res);

    // Header
    doc.fontSize(20).text('EMI Payment Receipt', { align: 'center' });
    doc.moveDown(2);

    // Borrower Details
    doc.fontSize(12).text('Borrower Details', { underline: true });
    doc.moveDown(0.5);
    doc.fontSize(10).text(`Name: ${borrower.firstName} ${borrower.lastName}`);
    doc.text(`Email: ${borrower.user.email}`);
    if (borrower.phone) doc.text(`Phone: ${borrower.phone}`);
    doc.moveDown(1.5);

    // Loan Details
    doc.fontSize(12).text('Loan Details', { underline: true });
    doc.moveDown(0.5);
    doc.fontSize(10).text(`Loan ID: ${loan.id}`);
    doc.text(`Application ID: ${loan.applicationId}`);
    doc.text(`Loan Type: ${loan.application.loanType.toUpperCase()}`);
    doc.moveDown(1.5);

    // EMI Details
    doc.fontSize(12).text('Payment Details', { underline: true });
    doc.moveDown(0.5);
    doc.fontSize(10).text(`EMI Number: ${emi.emiNumber}`);
    doc.text(`Amount Paid: ₹${Intl.NumberFormat('en-IN').format(emi.paidAmount)}`);
    doc.text(`Principal Component: ₹${Intl.NumberFormat('en-IN').format(emi.principalAmount)}`);
    doc.text(`Interest Component: ₹${Intl.NumberFormat('en-IN').format(emi.interestAmount)}`);
    if (emi.lateFee > 0) doc.text(`Late Fee Paid: ₹${Intl.NumberFormat('en-IN').format(emi.lateFee)}`);
    
    const paidDate = emi.paidDate ? new Date(emi.paidDate).toLocaleString() : 'N/A';
    doc.text(`Paid Date: ${paidDate}`);
    if (emi.transactionId) doc.text(`Transaction ID: ${emi.transactionId}`);
    if (emi.paymentMethod) doc.text(`Payment Method: ${emi.paymentMethod.toUpperCase()}`);
    
    doc.moveDown(3);
    doc.fontSize(10).text('Thank you for your payment.', { align: 'center' });
    doc.fontSize(8).text('This is a computer generated receipt and does not require a signature.', { align: 'center' });

    doc.end();
  });
}

export const loanController = new LoanController();