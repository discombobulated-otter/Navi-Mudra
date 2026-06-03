import Razorpay from 'razorpay';
import { env } from '../config/env';

const keyId = env.RAZORPAY_KEY_ID;
const keySecret = env.RAZORPAY_KEY_SECRET;

const razorpayClient = keyId && keySecret
  ? new Razorpay({ key_id: keyId, key_secret: keySecret })
  : null;

const MAX_RECEIPT_LENGTH = 40;

export const buildEMIReceipt = (loanId: string, emiNumber: number, suffix?: string) => {
  const shortLoanId = loanId.replace(/[^A-Za-z0-9]/g, '').slice(0, 8).toUpperCase();
  const safeSuffix = (suffix || String(Date.now())).replace(/[^A-Za-z0-9]/g, '').slice(-8);
  const receipt = `EMI-${shortLoanId}-${emiNumber}-${safeSuffix}`;

  return receipt.length > MAX_RECEIPT_LENGTH ? receipt.slice(0, MAX_RECEIPT_LENGTH) : receipt;
};

console.log('[EMI-Razorpay] env status', {
  hasKeyId: Boolean(keyId),
  hasKeySecret: Boolean(keySecret),
  keyIdPreview: keyId ? `${keyId.slice(0, 6)}...` : null,
});

export const createRazorpayOrder = async (amount: number, receipt: string, notes: Record<string, string>) => {
  console.log('[EMI-Razorpay] createRazorpayOrder called', { amount, receipt, notes });
  if (!razorpayClient) {
    console.error('[EMI-Razorpay] Razorpay client unavailable');
    throw new Error('Razorpay is not configured. Please set RAZORPAY_KEY_ID and RAZORPAY_KEY_SECRET in your environment.');
  }

  const amountInPaise = Math.round(amount * 100);
  console.log('[EMI-Razorpay] amount in paise', { amountInPaise });

  return razorpayClient.orders.create({
    amount: amountInPaise,
    currency: 'INR',
    receipt,
    notes,
  }).then((order) => {
    console.log('[EMI-Razorpay] order API response', { orderId: order?.id, receipt: order?.receipt, status: order?.status });
    return order;
  });
};

export const verifyRazorpayPayment = async (orderId: string, paymentId: string, amount: number) => {
  if (!razorpayClient) {
    throw new Error('Razorpay is not configured.');
  }

  const payment = await razorpayClient.payments.fetch(paymentId);
  const order = await razorpayClient.orders.fetch(orderId);

  if (payment.status !== 'captured' && payment.status !== 'authorized') {
    throw new Error('Razorpay payment has not been completed successfully.');
  }

  if (payment.order_id !== orderId) {
    throw new Error('Razorpay order mismatch.');
  }

  if (order.id !== orderId) {
    throw new Error('Razorpay order could not be verified.');
  }

  const expectedAmount = Math.round(amount * 100);
  if (Number(payment.amount) !== expectedAmount) {
    throw new Error('Razorpay payment amount mismatch.');
  }

  return { payment, order };
};

export const getRazorpayConfig = () => ({
  keyId,
  enabled: Boolean(keyId && keySecret),
});
