import WebSocket from 'ws';
import jwt from 'jsonwebtoken';
import { env } from './src/config/env';
import { prisma } from './src/config/prisma';

async function runTest() {
  const user = await prisma.user.findFirst();
  if (!user) {
    console.error('No users found in DB. Cannot test.');
    process.exit(1);
  }
  const testUserId = user.id;
  const token = jwt.sign({ id: testUserId, role: 'BORROWER' }, env.JWT_ACCESS_SECRET);
  console.log('✅ Generated JWT token for test user');

  // 2. Connect to WebSocket
  const wsUrl = `ws://localhost:${env.PORT}/ws?token=${token}`;
  console.log(`Connecting to ${wsUrl}...`);
  const ws = new WebSocket(wsUrl);

  ws.on('open', async () => {
    console.log('✅ WebSocket Connected!');

    // Wait for the backend to start up just in case
    await new Promise((resolve) => setTimeout(resolve, 2000));

    console.log('Triggering a notification...');
    
    // Import and use createNotification directly
    const { createNotification } = require('./src/services/notification.service');
    await createNotification({
      recipientId: testUserId,
      type: 'general',
      title: 'Test Notification',
      message: 'This is a test notification from the test script!'
    });
  });

  ws.on('message', (data) => {
    console.log('🔔 RECEIVED WEBSOCKET MESSAGE:');
    console.log(data.toString());
    ws.close();
    process.exit(0);
  });

  ws.on('close', () => {
    console.log('WebSocket Closed');
  });

  ws.on('error', (err) => {
    console.error('WebSocket Error:', err);
  });
}

runTest().catch(console.error);
