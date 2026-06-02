import app from './app';
import { env } from './config/env';
import { logger } from './config/logger';
import { prisma } from './config/prisma';
import { initEmiReminderJob } from './jobs/emiReminder.job';
import { initWebSocket } from './config/websocket';

import { socketService } from './services/socket.service';

const PORT = env.PORT;

const server = app.listen(PORT, () => {
  logger.info(`🚀 Server running in ${env.NODE_ENV} mode on port ${PORT}`);
  
  // Initialize WebSockets
  socketService.init(server);

  // Initialize Cron Jobs
  initEmiReminderJob();
});

// Initialize WebSocket Server
initWebSocket(server);

// Graceful Shutdown
const unexpectedErrorHandler = (error: Error) => {
  logger.error({ err: error }, 'Unhandled error');
  if (server) {
    server.close(() => {
      logger.info('Server closed');
      process.exit(1);
    });
  } else {
    process.exit(1);
  }
};

process.on('uncaughtException', unexpectedErrorHandler);
process.on('unhandledRejection', unexpectedErrorHandler);

process.on('SIGTERM', () => {
  logger.info('SIGTERM received');
  if (server) {
    server.close(async () => {
      logger.info('Server closed gracefully');
      await prisma.$disconnect();
      process.exit(0);
    });
  }
});

process.on('SIGINT', () => {
  logger.info('SIGINT received');
  if (server) {
    server.close(async () => {
      logger.info('Server closed gracefully');
      await prisma.$disconnect();
      process.exit(0);
    });
  }
});
