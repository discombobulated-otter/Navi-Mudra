import { PrismaClient } from '@prisma/client';
import axios from 'axios';
const { generateAccessToken } = require('./src/utils/jwt');

const prisma = new PrismaClient();

async function run() {
  const manager = await prisma.bankEmployee.findUnique({
    where: { id: 'f471cd72-f80a-45d3-9d8a-6c6d25b2124d' },
    include: { user: true }
  });
  if (!manager) { console.log('no manager'); return; }
  
  const token = generateAccessToken({ userId: manager.userId, role: 'manager', image: null, name: manager.user.name, email: manager.user.email });
  try {
    const res = await axios.get(`http://localhost:3000/api/v1/manager/applications/all`, {
      headers: { Authorization: `Bearer ${token}` }
    });
    console.log("Keys in first app:", Object.keys(res.data.data[0] || {}));
    console.log("Documents in first app:", res.data.data[0]?.documents?.length);
  } catch (err: any) {
    console.log('Error:', err.response?.data || err.message);
  }
}
run();
