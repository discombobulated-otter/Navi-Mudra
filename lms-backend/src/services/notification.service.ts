import nodemailer from 'nodemailer';
import { prisma } from '../config/prisma';
import { env } from '../config/env';
import { NotificationType } from '@prisma/client';
import { socketService } from './socket.service';
import { pushNotificationService } from './push.service';
import { logger } from '../config/logger';

// ─── Transporter (shared with email.service) ────────────────────────────────

const transporter = nodemailer.createTransport({
  service: 'gmail',
  auth: {
    user: env.EMAIL_USER,
    pass: env.EMAIL_PASS,
  },
});

// ─── Types ───────────────────────────────────────────────────────────────────

interface CreateNotificationOptions {
  recipientId: string;          // users.id (UUID)
  type: NotificationType;
  title: string;
  message: string;
  metadata?: Record<string, string>;
  // When provided, an email is also sent to this address
  recipientEmail?: string;
  recipientName?: string;
}

// ─── Shared email layout ─────────────────────────────────────────────────────

const headerColor: Record<NotificationType, string> = {
  general:               '#6366f1',
  emi_reminder:          '#3b82f6',
  loan_update:           '#8b5cf6',
  approval:              '#10b981',
  rejection:             '#ef4444',
  disbursement:          '#f59e0b',
  // @ts-ignore - Handle possible missing keys gracefully
  kyc_submitted:         '#6366f1',
  // @ts-ignore
  kyc_reuploaded:        '#f59e0b',
  // @ts-ignore
  application_submitted: '#8b5cf6',
  // @ts-ignore
  application_escalated: '#8b5cf6',
};

function buildNotificationEmail(
  type: NotificationType,
  name: string,
  title: string,
  message: string,
): { subject: string; text: string; html: string } {
  const color = headerColor[type] ?? '#6366f1';
  const year  = new Date().getFullYear();

  const subject = title;
  const text    = `Hello ${name},\n\n${message}\n\n© ${year} Navi Mudra LMS`;
  const html    = `<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<title>${title}</title>
<style>
  body{font-family:Arial,sans-serif;background:#f4f7f9;color:#333;margin:0;padding:0;}
  .wrap{max-width:600px;margin:40px auto;background:#fff;border-radius:10px;overflow:hidden;box-shadow:0 2px 12px rgba(0,0,0,0.1);}
  .hdr{background:${color};color:#fff;padding:24px 30px;text-align:center;}
  .hdr h2{margin:0;font-size:20px;}
  .body{padding:28px 30px;}
  .msg{background:#f8fafc;border-left:4px solid ${color};padding:14px 18px;border-radius:0 6px 6px 0;font-size:15px;line-height:1.6;color:#1e293b;}
  .footer{font-size:12px;color:#94a3b8;text-align:center;padding:16px 30px 24px;}
</style>
</head>
<body>
<div class="wrap">
  <div class="hdr"><h2>${title}</h2></div>
  <div class="body">
    <p>Hello <strong>${name}</strong>,</p>
    <div class="msg">${message}</div>
    <p style="font-size:13px;color:#64748b;margin-top:20px;">
      This is an automated notification from Navi Mudra LMS.
      Please do not reply to this email.
    </p>
  </div>
  <div class="footer">© ${year} Navi Mudra LMS · All rights reserved</div>
</div>
</body>
</html>`;

  return { subject, text, html };
}

// ─── Core function ────────────────────────────────────────────────────────────

/**
 * Creates an in-app notification row AND, if `recipientEmail` is supplied,
 * sends a matching email. Email failures are swallowed so they never block
 * the main business flow.
 */
export async function createNotification(opts: CreateNotificationOptions): Promise<void> {
  const { recipientId, type, title, message, metadata, recipientEmail, recipientName } = opts;

  // 1. Persist in-app notification
  const notification = await prisma.notification.create({
    data: {
      recipientId,
      type,
      title,
      message,
      metadata: metadata as any ?? undefined,
    },
  });

  // 2. Emit WebSocket event for real-time update
  socketService.sendToUser(recipientId, 'new_notification', notification);

  // 3. Send Push Notification (Fire-and-forget)
  Promise.resolve().then(async () => {
    try {
      const user = await prisma.user.findUnique({ where: { id: recipientId }, select: { fcmToken: true } });
      if (user?.fcmToken) {
        await pushNotificationService.sendPushNotification(user.fcmToken, title, message, {
          notificationId: notification.id,
          type: notification.type,
        });
      }
    } catch (err) {
      logger.warn({ recipientId }, '[NotificationService] Failed to send push notification');
    }
  });

  // 4. Send email if we have an address (Fire-and-forget)
  if (recipientEmail) {
    const name = recipientName ?? 'User';
    const { subject, text, html } = buildNotificationEmail(type, name, title, message);

    Promise.resolve().then(async () => {
      try {
        await transporter.sendMail({
          from: env.EMAIL_USER,
          to: recipientEmail,
          subject,
          text,
          html,
        });
      } catch (err) {
        // Log but never throw — email is best-effort
        logger.warn({ recipientEmail }, '[NotificationService] Failed to send email');
      }
    });
  }
}
