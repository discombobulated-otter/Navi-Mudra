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
