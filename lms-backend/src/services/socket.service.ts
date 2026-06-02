import { WebSocketServer, WebSocket } from 'ws';
import { Server as HttpServer } from 'http';
import jwt from 'jsonwebtoken';
import { env } from '../config/env';
import { logger } from '../config/logger';

interface AuthWebSocket extends WebSocket {
  userId?: string;
}

class SocketService {
  private wss: WebSocketServer | null = null;
  // Map of userId -> Set of WebSockets
  private userSockets: Map<string, Set<AuthWebSocket>> = new Map();

  public init(httpServer: HttpServer) {
    this.wss = new WebSocketServer({ server: httpServer, path: '/ws' });

    this.wss.on('connection', (ws: AuthWebSocket, req) => {
      // Expect token in query string: ?token=XYZ
      const url = new URL(req.url!, `http://${req.headers.host}`);
      const token = url.searchParams.get('token');

      if (!token) {
        logger.warn('WebSocket connection attempt without token');
        ws.close(1008, 'Token required');
        return;
      }

      try {
        const decoded = jwt.verify(token, env.JWT_ACCESS_SECRET) as { id: string, role?: string };
        ws.userId = decoded.id;
        
        logger.info(`🔌 WebSocket connected for user ${ws.userId}`);

        if (!this.userSockets.has(ws.userId)) {
          this.userSockets.set(ws.userId, new Set());
        }
        this.userSockets.get(ws.userId)!.add(ws);

        ws.on('close', () => {
          logger.info(`🔌 WebSocket disconnected for user ${ws.userId}`);
          const userSet = this.userSockets.get(ws.userId!);
          if (userSet) {
            userSet.delete(ws);
            if (userSet.size === 0) {
              this.userSockets.delete(ws.userId!);
            }
          }
        });

      } catch (err) {
        logger.warn('WebSocket connection attempt with invalid token');
        ws.close(1008, 'Invalid token');
      }
    });
  }

  public sendToUser(userId: string, event: string, data: any) {
    if (!this.wss) return;
    const userSet = this.userSockets.get(userId);
    if (userSet && userSet.size > 0) {
      const payload = JSON.stringify({ event, data });
      userSet.forEach((ws) => {
        if (ws.readyState === WebSocket.OPEN) {
          ws.send(payload);
        }
      });
      logger.info(`✉️ WebSocket event '${event}' sent to user ${userId} (${userSet.size} devices)`);
    }
  }
}

export const socketService = new SocketService();
