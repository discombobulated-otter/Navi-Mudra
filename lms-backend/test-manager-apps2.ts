import { PrismaClient } from '@prisma/client';
import axios from 'axios';
const { generateAccessToken } = require('./src/utils/jwt');

const prisma = new PrismaClient();

async function run() {
  const manager = await prisma.bankEmployee.findFirst({
    where: { role: 'BRANCH_MANAGER' },
    include: { user: true }
  });
  if (!manager) { console.log('no branch manager'); return; }
  
  const token = generateAccessToken({ userId: manager.userId, role: 'manager', image: null, name: manager.user.name, email: manager.user.email });
  try {
    const res = await axios.get(`http://localhost:3000/api/v1/manager/applications/all`, {
      headers: { Authorization: `Bearer ${token}` }
    });
    console.log("Count:", res.data.data.length);
  } catch (err: any) {
    console.log('Error:', err.response?.data || err.message);
  }
}
run();
