import rateLimit from 'express-rate-limit';
import { env } from '../config/env';

const isProd = env.NODE_ENV === 'production';

export const apiLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  limit: isProd ? 100 : 10000, // Limit each IP to 100 requests in production, high limit in development
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  message: 'Too many requests from this IP, please try again after 15 minutes',
});

export const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minute window
  limit: isProd ? 10 : 10000, // 10 attempts in prod; effectively unlimited in dev/test
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  // Skip rate limiting entirely in non-production environments.
  // In dev, requests via a tunnel (e.g. Cloudflare) all share the same
  // proxy IP, so even modest test traffic would trip the limiter.
  skip: () => !isProd,
  message: 'Too many authentication attempts from this IP, please try again after 15 minutes',
});
