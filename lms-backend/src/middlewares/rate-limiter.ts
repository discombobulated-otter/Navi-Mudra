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
  windowMs: isProd ? 60 * 60 * 1000 : 60 * 1000, // 1 hour in prod, 1 minute in dev
  limit: isProd ? 5 : 1000, // 5 requests in prod, 1000 in dev
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  message: 'Too many authentication attempts from this IP, please try again after an hour',
});
