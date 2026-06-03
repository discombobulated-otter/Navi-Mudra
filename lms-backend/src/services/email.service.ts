import nodemailer from 'nodemailer';
import { env } from '../config/env';

// Simple email service using Gmail SMTP (app password or OAuth2 token via env variables)
// For production, consider using OAuth2 flow for better security.

const transporter = nodemailer.createTransport({
  service: 'gmail',
  auth: {
    user: env.EMAIL_USER,
    pass: env.EMAIL_PASS,
  },
});

type OtpPurpose = 'register' | 'reset-password';

export const sendOtp = async (to: string, otp: string, purpose: OtpPurpose) => {
  const subject =
    purpose === 'register' ? 'Your Registration OTP' : 'Password Reset OTP';
  const heading = purpose === 'register' ? 'Welcome! Verify Your Email' : 'Password Reset Request';
  const message = purpose === 'register' ? 'Use the code below to complete your registration.' : 'Use the code below to reset your password.';
  const text = `${message}\n\nOTP: ${otp}\n\nThis code expires in 10 minutes.`;
  const html = `<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>${subject}</title>
<style>
body {font-family:Arial,sans-serif;background:#f4f7f9;color:#333;margin:0;padding:0;}
.container {max-width:600px;margin:40px auto;background:#fff;padding:30px;border-radius:8px;box-shadow:0 2px 8px rgba(0,0,0,0.1);}
.header {background:#6366f1;color:#fff;padding:20px;text-align:center;border-radius:8px 8px 0 0;}
.code {font-size:32px;font-weight:bold;background:#e5e7eb;padding:15px;margin:20px 0;text-align:center;border-radius:6px;letter-spacing:4px;}
.footer {font-size:12px;color:#777;text-align:center;margin-top:30px;}
</style>
</head>
<body>
<div class="container">
<div class="header"><h2>${heading}</h2></div>
<p>${message}</p>
<div class="code">${otp}</div>
<p style="font-size:12px;color:#555">This code will expire in <strong>10 minutes</strong>.</p>
<div class="footer">© ${new Date().getFullYear()} Team-06 LMS</div>
</div>
</body>
</html>`;
  const mailOptions = {
    from: env.EMAIL_USER,
    to,
    subject,
    text,
    html,
  };
  await transporter.sendMail(mailOptions);
};

export const sendEmployeeCredentials = async (to: string, role: string, tempPassword: string) => {
  const roleName = role.charAt(0).toUpperCase() + role.slice(1);
  const subject = `Welcome to LMS! Your ${roleName} Account Credentials`;
  const text = `Welcome!\n\nYou have been invited as a ${roleName}.\n\nYour temporary password is: ${tempPassword}\n\nPlease log in and change your password immediately.`;
  const html = `<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>${subject}</title>
<style>
body {font-family:Arial,sans-serif;background:#f4f7f9;color:#333;margin:0;padding:0;}
.container {max-width:600px;margin:40px auto;background:#fff;padding:30px;border-radius:8px;box-shadow:0 2px 8px rgba(0,0,0,0.1);}
.header {background:#6366f1;color:#fff;padding:20px;text-align:center;border-radius:8px 8px 0 0;}
.code {font-size:24px;font-weight:bold;background:#e5e7eb;padding:15px;margin:20px 0;text-align:center;border-radius:6px;letter-spacing:2px;color:#1f2937;}
.footer {font-size:12px;color:#777;text-align:center;margin-top:30px;}
</style>
</head>
<body>
<div class="container">
<div class="header"><h2>Welcome to LMS!</h2></div>
<p>You have been invited to join the platform as a <strong>${roleName}</strong>.</p>
<p>Here is your temporary password. You will be required to change it upon your first login:</p>
<div class="code">${tempPassword}</div>
<p style="font-size:14px;color:#555">Please log in to the Admin Portal to complete your setup.</p>
<div class="footer">© ${new Date().getFullYear()} Team-06 LMS</div>
</div>
</body>
</html>`;
  
  const mailOptions = {
    from: env.EMAIL_USER,
    to,
    subject,
    text,
    html,
  };
  await transporter.sendMail(mailOptions);
};

export const sendBorrowerCredentials = async (to: string, name: string, tempPassword: string) => {
  const subject = 'Welcome to LMS! Your Borrower Account Credentials';
  const text = `Welcome, ${name}!\n\nAn account has been created for you on LMS.\n\nYour temporary password is: ${tempPassword}\n\nPlease log in to the LMS app and change your password immediately.`;
  const html = `<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>${subject}</title>
<style>
body {font-family:Arial,sans-serif;background:#f4f7f9;color:#333;margin:0;padding:0;}
.container {max-width:600px;margin:40px auto;background:#fff;padding:30px;border-radius:8px;box-shadow:0 2px 8px rgba(0,0,0,0.1);}
.header {background:#10b981;color:#fff;padding:20px;text-align:center;border-radius:8px 8px 0 0;}
.code {font-size:24px;font-weight:bold;background:#e5e7eb;padding:15px;margin:20px 0;text-align:center;border-radius:6px;letter-spacing:2px;color:#1f2937;}
.footer {font-size:12px;color:#777;text-align:center;margin-top:30px;}
</style>
</head>
<body>
<div class="container">
<div class="header"><h2>Welcome to LMS, ${name}!</h2></div>
<p>Your borrower account has been created by the LMS administration team.</p>
<p>Here is your temporary password. Please log in using the LMS mobile app and change it immediately:</p>
<div class="code">${tempPassword}</div>
<p style="font-size:14px;color:#555">Download the LMS app and use your email and the password above to get started.</p>
<div class="footer">© ${new Date().getFullYear()} Team-06 LMS</div>
</div>
</body>
</html>`;

  const mailOptions = {
    from: env.EMAIL_USER,
    to,
    subject,
    text,
    html,
  };
  await transporter.sendMail(mailOptions);
};

export const sendEmiReminder = async (to: string, name: string, amount: number, dueDate: string, maskedLoanId: string) => {
  const subject = `Upcoming EMI Reminder - Loan ${maskedLoanId}`;
  const text = `Hello ${name},\n\nThis is a reminder that your EMI of ₹${amount} for loan account ${maskedLoanId} is due on ${dueDate}.\n\nPlease ensure sufficient funds are available to avoid late fees.`;
  const html = `<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>${subject}</title>
<style>
body {font-family:Arial,sans-serif;background:#f4f7f9;color:#333;margin:0;padding:0;}
.container {max-width:600px;margin:40px auto;background:#fff;padding:30px;border-radius:8px;box-shadow:0 2px 8px rgba(0,0,0,0.1);}
.header {background:#3b82f6;color:#fff;padding:20px;text-align:center;border-radius:8px 8px 0 0;}
.amount {font-size:28px;font-weight:bold;color:#1e40af;text-align:center;margin:20px 0;}
.footer {font-size:12px;color:#777;text-align:center;margin-top:30px;}
</style>
</head>
<body>
<div class="container">
<div class="header"><h2>Upcoming EMI Reminder</h2></div>
<p>Hello ${name},</p>
<p>This is a friendly reminder for your upcoming EMI payment for loan account <strong>${maskedLoanId}</strong>.</p>
<div class="amount">₹${amount.toFixed(2)}</div>
<p>Due Date: <strong>${dueDate}</strong></p>
<p>Please ensure you have sufficient balance in your linked bank account to avoid any late payment penalties.</p>
<div class="footer">© ${new Date().getFullYear()} Team-06 LMS</div>
</div>
</body>
</html>`;

  await transporter.sendMail({ from: env.EMAIL_USER, to, subject, text, html });
};

export const sendEmiOverdueEscalation = async (to: string, name: string, amount: number, dueDate: string, lateFee: number, maskedLoanId: string) => {
  const totalAmount = amount + lateFee;
  const subject = `URGENT: EMI Overdue - Loan ${maskedLoanId}`;
  const text = `Hello ${name},\n\nYour EMI of ₹${amount} for loan account ${maskedLoanId} was due on ${dueDate} and is now OVERDUE.\n\nA late fee of ₹${lateFee} has been applied. Total payable: ₹${totalAmount}.\n\nPlease pay immediately to avoid further penalties.`;
  const html = `<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>${subject}</title>
<style>
body {font-family:Arial,sans-serif;background:#f4f7f9;color:#333;margin:0;padding:0;}
.container {max-width:600px;margin:40px auto;background:#fff;padding:30px;border-radius:8px;box-shadow:0 2px 8px rgba(0,0,0,0.1;border-top: 4px solid #ef4444;}
.header {background:#ef4444;color:#fff;padding:20px;text-align:center;border-radius:4px 4px 0 0;}
.details {background:#fee2e2;padding:15px;margin:20px 0;border-radius:6px;color:#991b1b;}
.amount {font-size:24px;font-weight:bold;margin-top:10px;}
.footer {font-size:12px;color:#777;text-align:center;margin-top:30px;}
</style>
</head>
<body>
<div class="container">
<div class="header"><h2>ACTION REQUIRED: EMI Overdue</h2></div>
<p>Hello ${name},</p>
<p>We noticed that we haven't received your EMI payment for loan account <strong>${maskedLoanId}</strong> which was due on <strong>${dueDate}</strong>.</p>
<div class="details">
  <div>Original EMI Amount: ₹${amount.toFixed(2)}</div>
  <div>Applied Late Fee: ₹${lateFee.toFixed(2)}</div>
  <div class="amount">Total Payable: ₹${totalAmount.toFixed(2)}</div>
</div>
<p>Please make the payment immediately to avoid further late payment charges and negative impacts on your credit score.</p>
<div class="footer">© ${new Date().getFullYear()} Team-06 LMS</div>
</div>
</body>
</html>`;

  await transporter.sendMail({ from: env.EMAIL_USER, to, subject, text, html });
};

export const sendSanctionLetterEmail = async (
  to: string,
  name: string,
  loanType: string,
  amount: number,
  interestRate: number,
  tenureMonths: number,
  monthlyEmi: number,
  processingFee: number,
  pdfUrl?: string
) => {
  const subject = `Your Navi Mudra Loan Sanction Letter - ${loanType.toUpperCase()}`;
  const amountFormatted = Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR', maximumFractionDigits: 0 }).format(amount);
  const emiFormatted = Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR', maximumFractionDigits: 0 }).format(monthlyEmi);
  const feeFormatted = Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR', maximumFractionDigits: 0 }).format(processingFee);

  const text = `Hello ${name},\n\nWe are pleased to inform you that your application for a ${loanType} loan has been approved.\n\nSanctioned Amount: ${amountFormatted}\nInterest Rate: ${interestRate}% p.a.\nTenure: ${tenureMonths} months\nMonthly EMI: ${emiFormatted}\nProcessing Fee: ${feeFormatted}\n\nReview and accept the letter in the app.`;
  const html = `<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>${subject}</title>
<style>
body {font-family:Arial,sans-serif;background:#f4f7f9;color:#333;margin:0;padding:0;}
.container {max-width:600px;margin:40px auto;background:#fff;padding:30px;border-radius:8px;box-shadow:0 2px 8px rgba(0,0,0,0.1);}
.header {background:#4f46e5;color:#fff;padding:20px;text-align:center;border-radius:8px 8px 0 0;}
.terms-table {width: 100%; border-collapse: collapse; margin: 20px 0;}
.terms-table td {padding: 12px; border-bottom: 1px solid #e5e7eb;}
.terms-table td.label {color: #6b7280; font-size: 14px;}
.terms-table td.value {text-align: right; font-weight: bold; color: #111827; font-size: 14px;}
.button-container {text-align: center; margin: 30px 0;}
.btn {background: #4f46e5; color: #fff !important; text-decoration: none; padding: 12px 24px; border-radius: 6px; font-weight: bold;}
.footer {font-size:12px;color:#777;text-align:center;margin-top:30px;}
</style>
</head>
<body>
<div class="container">
<div class="header"><h2>Navi Mudra Loan Approved</h2></div>
<p>Hello <strong>${name}</strong>,</p>
<p>We are pleased to inform you that your application for a <strong>${loanType.charAt(0).toUpperCase() + loanType.slice(1)} Loan</strong> has been approved. The sanction details are summarized below:</p>
<table class="terms-table">
  <tr>
    <td class="label">Sanctioned Amount</td>
    <td class="value">${amountFormatted}</td>
  </tr>
  <tr>
    <td class="label">Interest Rate</td>
    <td class="value">${interestRate}% p.a.</td>
  </tr>
  <tr>
    <td class="label">Tenure</td>
    <td class="value">${tenureMonths} Months</td>
  </tr>
  <tr>
    <td class="label">Monthly EMI</td>
    <td class="value">${emiFormatted}</td>
  </tr>
  <tr>
    <td class="label">Processing Fee</td>
    <td class="value">${feeFormatted}</td>
  </tr>
</table>
<p style="font-size: 14px;">Please open the Navi Mudra app to review, download the official PDF, and accept your loan details to initiate disbursement.</p>
${pdfUrl ? `<div class="button-container"><a href="${pdfUrl}" class="btn">View Digital Letter</a></div>` : ''}
<div class="footer">© ${new Date().getFullYear()} Navi Mudra Cooperative Bank</div>
</div>
</body>
</html>`;

  await transporter.sendMail({ from: env.EMAIL_USER, to, subject, text, html });
};

export const sendAccountSuspensionEmail = async (to: string, name: string) => {
  const subject = 'Your Account Has Been Suspended — LMS';
  const text = `Hello ${name},\n\nYour account has been temporarily suspended by an administrator. You cannot log in while your account is suspended.\n\nIf you believe this is an error, please contact our support team immediately.\n\nThank you,\nTeam-06 LMS`;
  const html = `<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>${subject}</title>
<style>
body {font-family:Arial,sans-serif;background:#f4f7f9;color:#333;margin:0;padding:0;}
.container {max-width:600px;margin:40px auto;background:#fff;padding:30px;border-radius:8px;box-shadow:0 2px 8px rgba(0,0,0,0.1);}
.header {background:#f59e0b;color:#fff;padding:20px;text-align:center;border-radius:8px 8px 0 0;}
.badge {display:inline-block;background:#fef3c7;color:#92400e;font-weight:bold;padding:10px 20px;border-radius:6px;margin:20px 0;font-size:14px;}
.footer {font-size:12px;color:#777;text-align:center;margin-top:30px;}
</style>
</head>
<body>
<div class="container">
<div class="header"><h2>⚠️ Account Suspended</h2></div>
<p>Hello <strong>${name}</strong>,</p>
<p>Your LMS account has been <strong>temporarily suspended</strong> by an administrator.</p>
<div class="badge">Status: Account Suspended</div>
<p>While suspended, you will not be able to log in to your account or access any services.</p>
<p>If you believe this action was taken in error, please contact our support team immediately for assistance.</p>
<div class="footer">© ${new Date().getFullYear()} Team-06 LMS</div>
</div>
</body>
</html>`;
  await transporter.sendMail({ from: env.EMAIL_USER, to, subject, text, html });
};

export const sendAccountReactivationEmail = async (to: string, name: string) => {
  const subject = 'Your Account Has Been Reactivated — LMS';
  const text = `Hello ${name},\n\nGreat news! Your account has been reactivated by an administrator. You can now log in and access all LMS services as usual.\n\nThank you,\nTeam-06 LMS`;
  const html = `<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>${subject}</title>
<style>
body {font-family:Arial,sans-serif;background:#f4f7f9;color:#333;margin:0;padding:0;}
.container {max-width:600px;margin:40px auto;background:#fff;padding:30px;border-radius:8px;box-shadow:0 2px 8px rgba(0,0,0,0.1);}
.header {background:#10b981;color:#fff;padding:20px;text-align:center;border-radius:8px 8px 0 0;}
.badge {display:inline-block;background:#d1fae5;color:#065f46;font-weight:bold;padding:10px 20px;border-radius:6px;margin:20px 0;font-size:14px;}
.footer {font-size:12px;color:#777;text-align:center;margin-top:30px;}
</style>
</head>
<body>
<div class="container">
<div class="header"><h2>✅ Account Reactivated</h2></div>
<p>Hello <strong>${name}</strong>,</p>
<p>Your LMS account has been <strong>reactivated</strong>. You can now log in and access all platform services.</p>
<div class="badge">Status: Active</div>
<p>Welcome back! If you have any questions or need assistance, please contact our support team.</p>
<div class="footer">© ${new Date().getFullYear()} Team-06 LMS</div>
</div>
</body>
</html>`;
  await transporter.sendMail({ from: env.EMAIL_USER, to, subject, text, html });
};

export const sendDeactivationRequestConfirmationEmail = async (to: string, name: string) => {
  const subject = 'Account Deactivation Request Received — LMS';
  const text = `Hello ${name},\n\nWe have received your request to deactivate your LMS account.\n\nYour account status is now set to "Deactivation Pending". Our team will process your request, and your personal data will be removed in accordance with our data retention policy.\n\nPlease note: Your loan records will be retained for regulatory compliance purposes.\n\nIf you did not request this, please contact support immediately.\n\nThank you,\nTeam-06 LMS`;
  const html = `<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>${subject}</title>
<style>
body {font-family:Arial,sans-serif;background:#f4f7f9;color:#333;margin:0;padding:0;}
.container {max-width:600px;margin:40px auto;background:#fff;padding:30px;border-radius:8px;box-shadow:0 2px 8px rgba(0,0,0,0.1);}
.header {background:#6366f1;color:#fff;padding:20px;text-align:center;border-radius:8px 8px 0 0;}
.badge {display:inline-block;background:#ede9fe;color:#4c1d95;font-weight:bold;padding:10px 20px;border-radius:6px;margin:20px 0;font-size:14px;}
.info-box {background:#f3f4f6;border-left:4px solid #6366f1;padding:14px;margin:16px 0;border-radius:4px;font-size:13px;}
.footer {font-size:12px;color:#777;text-align:center;margin-top:30px;}
</style>
</head>
<body>
<div class="container">
<div class="header"><h2>Account Deactivation Request</h2></div>
<p>Hello <strong>${name}</strong>,</p>
<p>We have received your request to <strong>deactivate your LMS account</strong>.</p>
<div class="badge">Status: Deactivation Pending</div>
<div class="info-box">
  <strong>What happens next:</strong><br/>
  • Your personal data (name, contact details, identity documents) will be securely removed.<br/>
  • Your loan records will be retained as required by banking regulations.<br/>
  • Your account access has been immediately revoked.
</div>
<p>If you did not initiate this request, please contact our support team immediately.</p>
<div class="footer">© ${new Date().getFullYear()} Team-06 LMS</div>
</div>
</body>
</html>`;
  await transporter.sendMail({ from: env.EMAIL_USER, to, subject, text, html });
};
