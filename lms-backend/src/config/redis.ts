import Redis from 'ioredis';
import { env } from './env';
import { logger } from './logger';

const redisUrl = env.REDIS_URL || 'redis://localhost:6379';

export const redis = new Redis(redisUrl, {
  maxRetriesPerRequest: 3,
  retryStrategy(times) {
    const delay = Math.min(times * 200, 2000);
    return delay;
  },
  lazyConnect: true,
});

redis.on('connect', () => {
  logger.info('✅ Redis connected');
});

redis.on('error', (err) => {
  logger.error({ err }, '❌ Redis connection error');
});

// Connect on import — fire and forget, errors are logged
redis.connect().catch(() => {
  logger.warn('⚠️ Redis unavailable — OTP cache will fall back to database');
});

/**
 * OTP Cache helper — stores OTP data in Redis with automatic TTL expiration.
 * Falls back gracefully if Redis is unavailable.
 */
export const otpCache = {
  /**
   * Store an OTP entry in Redis with TTL (in seconds).
   */
  async set(key: string, value: any, ttlSeconds: number): Promise<boolean> {
    try {
      if (redis.status !== 'ready') throw new Error('Redis not ready');
      await redis.set(key, JSON.stringify(value), 'EX', ttlSeconds);
      return true;
    } catch (err) {
      logger.warn({ err, key }, 'Redis SET failed — falling back to DB');
      return false;
    }
  },

  /**
   * Retrieve an OTP entry from Redis.
   * Returns null if not found or Redis is unavailable.
   */
  async get<T = any>(key: string): Promise<T | null> {
    try {
      if (redis.status !== 'ready') throw new Error('Redis not ready');
      const raw = await redis.get(key);
      if (!raw) return null;
      return JSON.parse(raw) as T;
    } catch (err) {
      logger.warn({ err, key }, 'Redis GET failed — falling back to DB');
      return null;
    }
  },

  /**
   * Delete an OTP entry from Redis.
   */
  async del(key: string): Promise<boolean> {
    try {
      if (redis.status !== 'ready') throw new Error('Redis not ready');
      await redis.del(key);
      return true;
    } catch (err) {
      logger.warn({ err, key }, 'Redis DEL failed');
      return false;
    }
  },
};
