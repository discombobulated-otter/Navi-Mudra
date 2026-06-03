import express, { Express, Request, Response, NextFunction } from 'express';
import helmet from 'helmet';
import cors from 'cors';
import pinoHttp from 'pino-http';
import { logger } from './config/logger';
import { apiLimiter } from './middlewares/rate-limiter';
import { errorHandler } from './middlewares/error.middleware';
import { ApiError } from './utils/ApiError';
import { HTTP_CODES } from './constants/http-codes';
import { env } from './config/env';
import routes from './routes';

const app: Express = express();
app.set('trust proxy', 1); // Trust first proxy (like Cloudflare) to get real client IP

// Security Middlewares
app.use(helmet());
app.use(
  cors({
    origin: env.NODE_ENV === 'production' ? process.env.CORS_ORIGIN : '*',
    credentials: true,
  })
);

// Body Parsing Middlewares
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Logging Middleware
app.use(
  pinoHttp({
    logger,
    customLogLevel: (req, res, err) => {
      if (res.statusCode >= 400 && res.statusCode < 500) {
        return 'warn';
      } else if (res.statusCode >= 500 || err) {
        return 'error';
      }
      return 'info';
    },
    autoLogging: {
      ignore: (req) => req.url === '/health',
    },
  })
);

// Rate Limiting
// app.use('/api', apiLimiter);

// Root Route
app.get('/', (req: Request, res: Response) => {
  res.status(200).json({ message: 'Welcome to the LMS API' });
});

// Health Check
app.get('/health', (req: Request, res: Response) => {
  res.status(200).json({ status: 'OK', message: 'Server is healthy' });
});

import { prisma } from './config/prisma';

// Debug route to see database contents and URL
app.get('/api/v1/debug', async (req: Request, res: Response) => {
  try {
    const userCount = await prisma.user.count();
    const loanCount = await prisma.activeLoan.count();
    const letterCount = await prisma.sanctionLetter.count();
    const loans = await prisma.activeLoan.findMany({
      include: {
        emiSchedule: true,
        application: true,
      }
    });
    res.status(200).json({
      databaseUrl: process.env.DATABASE_URL,
      envDatabaseUrl: env.DATABASE_URL,
      userCount,
      loanCount,
      letterCount,
      loans,
    });
  } catch (error: any) {
    res.status(500).json({ error: error.message });
  }
});

// API Routes
app.use('/api/v1', routes);

// 404 Handler
app.use((req: Request, res: Response, next: NextFunction) => {
  next(new ApiError(HTTP_CODES.NOT_FOUND, `Route not found - ${req.originalUrl}`));
});

// Global Error Handler
app.use(errorHandler);

export default app;
