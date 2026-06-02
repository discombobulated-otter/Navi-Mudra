import * as admin from 'firebase-admin';
import { logger } from '../config/logger';

class PushNotificationService {
  private initialized = false;

  constructor() {
    this.init();
  }

  private init() {
    try {
      // Check if credentials exist either as a file path or a JSON string
      // In production, you might set FIREBASE_CREDENTIALS containing the JSON string
      if (process.env.FIREBASE_CREDENTIALS) {
        const serviceAccount = JSON.parse(process.env.FIREBASE_CREDENTIALS);
        admin.initializeApp({
          credential: admin.credential.cert(serviceAccount),
        });
        this.initialized = true;
        logger.info('📲 Firebase Admin initialized successfully');
      } else {
        logger.info('📲 Firebase Admin NOT initialized (FIREBASE_CREDENTIALS not set). Push notifications will be skipped.');
      }
    } catch (error) {
      logger.error({ err: error }, 'Failed to initialize Firebase Admin');
    }
  }

  public async sendPushNotification(fcmToken: string, title: string, body: string, data?: Record<string, string>) {
    if (!this.initialized) {
      logger.debug(`Push notification skipped for token ${fcmToken} (Firebase not initialized)`);
      return;
    }

    try {
      const message: admin.messaging.Message = {
        token: fcmToken,
        notification: {
          title,
          body,
        },
        data,
      };

      const response = await admin.messaging().send(message);
      logger.info(`📲 Successfully sent push notification: ${response}`);
    } catch (error) {
      logger.error({ err: error }, `Failed to send push notification to token ${fcmToken}`);
    }
  }
}

export const pushNotificationService = new PushNotificationService();
