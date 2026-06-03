import { IncomingMessage, Server } from 'http';
import { WebSocket, WebSocketServer } from 'ws';
import { parse as parseUrl } from 'url';
import { verifyAccessToken } from '../utils/jwt';
import { prisma } from './prisma';
import { logger } from './logger';
import { socketService } from '../services/socket.service';

// Registry to track which websocket connections are subscribed to which application ID
// Key: applicationId (UUID string), Value: Set of active WebSocket connections
const roomRegistry = new Map<string, Set<WebSocket>>();

// Track connection mapping back to rooms so we can clean up easily on disconnect
const clientSubscriptions = new Map<WebSocket, Set<string>>();

export const initWebSocket = (server: Server) => {
  const chatWss = new WebSocketServer({ 
    noServer: true,
    perMessageDeflate: false
  });

  const notificationWss = new WebSocketServer({ 
    noServer: true,
    perMessageDeflate: false
  });
  socketService.init(notificationWss);

  // Handle manual HTTP upgrade to WebSocket to perform query token authentication
  server.on('upgrade', (request: IncomingMessage, socket: any, head: Buffer) => {
    const { pathname, query } = parseUrl(request.url || '', true);

    if (pathname === '/api/v1/chat') {
      const tokenQuery = query.token as string;
      if (!tokenQuery) {
        socket.write('HTTP/1.1 401 Unauthorized\r\n\r\n');
        socket.destroy();
        return;
      }

      try {
        // Strips "Bearer " prefix if present in query parameter
        const cleanToken = tokenQuery.startsWith('Bearer ') 
          ? tokenQuery.substring(7) 
          : tokenQuery;

        const decoded = verifyAccessToken(cleanToken);
        
        chatWss.handleUpgrade(request, socket, head, (ws) => {
          // Attach decoded user info to client socket instance
          (ws as any).user = decoded;
          chatWss.emit('connection', ws, request);
        });
      } catch (err: any) {
        logger.warn(`WS connection auth failed: ${err.message}`);
        socket.write('HTTP/1.1 401 Unauthorized\r\n\r\n');
        socket.destroy();
      }
    } else if (pathname === '/ws') {
      notificationWss.handleUpgrade(request, socket, head, (ws) => {
        notificationWss.emit('connection', ws, request);
      });
    } else {
      socket.write('HTTP/1.1 404 Not Found\r\n\r\n');
      socket.destroy();
    }
  });

  chatWss.on('connection', (ws: WebSocket) => {
    const user = (ws as any).user;
    logger.info(`WS Client connected: User ${user.userId} (${user.role})`);

    ws.on('message', async (rawData: string) => {
      try {
        const data = JSON.parse(rawData.toString());
        const { action, applicationId } = data;

        if (action === 'subscribe' && applicationId) {
          const hasAccess = await verifyUserApplicationAccess(user.userId, user.role, applicationId);
          
          if (!hasAccess) {
            ws.send(JSON.stringify({ 
              type: 'error', 
              message: 'Access denied: You are not authorized to access this chat room.' 
            }));
            return;
          }

          // Register client subscription
          if (!roomRegistry.has(applicationId)) {
            roomRegistry.set(applicationId, new Set());
          }
          roomRegistry.get(applicationId)!.add(ws);

          if (!clientSubscriptions.has(ws)) {
            clientSubscriptions.set(ws, new Set());
          }
          clientSubscriptions.get(ws)!.add(applicationId);

          logger.info(`WS Client ${user.userId} subscribed to application room: ${applicationId}`);
          ws.send(JSON.stringify({ type: 'subscribed', applicationId }));
        } else if (action === 'send_message' && applicationId) {
          const { message, messageType } = data;
          if (!message || !message.trim()) {
            ws.send(JSON.stringify({ type: 'error', message: 'Message content is required' }));
            return;
          }

          const hasAccess = await verifyUserApplicationAccess(user.userId, user.role, applicationId);
          if (!hasAccess) {
            ws.send(JSON.stringify({ type: 'error', message: 'Access denied: You are not authorized to send messages to this room.' }));
            return;
          }

          const senderRole = user.role === 'borrower' ? 'borrower' : 'officer';
          
          const newMessage = await prisma.loanMessage.create({
            data: {
              applicationId,
              senderId: user.userId,
              senderRole,
              messageType: messageType || 'text',
              message: message.trim(),
              attachmentUrls: [],
            },
            select: {
              id: true,
              applicationId: true,
              senderId: true,
              senderRole: true,
              messageType: true,
              message: true,
              attachmentUrls: true,
              createdAt: true,
              sender: { select: { name: true, email: true } },
            },
          });

          // Broadcast to the room (this pushes the message to both sender and recipient)
          broadcastToApplicationRoom(applicationId, newMessage);

          // Create notification in the background
          if (senderRole === 'borrower') {
            const app = await prisma.loanApplication.findUnique({
              where: { id: applicationId },
              select: { assignedOfficer: { select: { userId: true } } }
            });
            if (app?.assignedOfficer) {
              await prisma.notification.create({
                data: {
                  recipientId: app.assignedOfficer.userId,
                  type: 'general',
                  title: 'New Message from Borrower',
                  message: 'You have a new message regarding a loan application.',
                  metadata: { applicationId } as any,
                },
              });
            }
          } else {
            const app = await prisma.loanApplication.findUnique({
              where: { id: applicationId },
              select: { borrower: { select: { userId: true } } }
            });
            if (app?.borrower) {
              await prisma.notification.create({
                data: {
                  recipientId: app.borrower.userId,
                  type: 'general',
                  title: 'New Message from Loan Officer',
                  message: 'You have a new message regarding your loan application.',
                  metadata: { applicationId } as any,
                },
              });
            }
          }
        }
      } catch (err: any) {
        logger.error(`WS message error: ${err.message}`);
        ws.send(JSON.stringify({ type: 'error', message: 'Failed to process request' }));
      }
    });

    ws.on('close', () => {
      logger.info(`WS Client disconnected: User ${user.userId}`);
      // Clean up all subscriptions for this socket
      const subs = clientSubscriptions.get(ws);
      if (subs) {
        for (const appId of subs) {
          const room = roomRegistry.get(appId);
          if (room) {
            room.delete(ws);
            if (room.size === 0) {
              roomRegistry.delete(appId);
            }
          }
        }
        clientSubscriptions.delete(ws);
      }
    });
  });
};

/**
 * Broadcasts a message to all active WebSocket clients subscribed to a given application.
 */
export const broadcastToApplicationRoom = (applicationId: string, payload: any) => {
  const room = roomRegistry.get(applicationId);
  if (!room || room.size === 0) {
    logger.info(`WS Broadcast: No active listeners in room ${applicationId}`);
    return;
  }

  const serialized = JSON.stringify({
    type: 'new_message',
    message: payload
  });

  logger.info(`WS Broadcast: Broadcasting message to ${room.size} clients in room ${applicationId}`);
  for (const client of room) {
    if (client.readyState === WebSocket.OPEN) {
      client.send(serialized);
    }
  }
};

/**
 * Validates whether the authenticated user has permission to subscribe/chat on a specific application.
 */
const verifyUserApplicationAccess = async (
  userId: string, 
  role: string, 
  applicationId: string
): Promise<boolean> => {
  try {
    if (role === 'borrower') {
      const borrower = await prisma.borrowerProfile.findUnique({
        where: { userId }
      });
      if (!borrower) return false;

      const app = await prisma.loanApplication.findFirst({
        where: { id: applicationId, borrowerId: borrower.id }
      });
      return app !== null;
    } else if (role === 'officer') {
      const employee = await prisma.bankEmployee.findUnique({
        where: { userId }
      });
      if (!employee) return false;

      const app = await prisma.loanApplication.findFirst({
        where: { id: applicationId, assignedOfficerId: employee.id }
      });
      return app !== null;
    }
    
    return false;
  } catch (err) {
    logger.error(`Error verifying application access: ${err}`);
    return false;
  }
};
