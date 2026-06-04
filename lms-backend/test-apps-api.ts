import { PrismaClient } from '@prisma/client';
import axios from 'axios';
import { generateTokens } from './src/utils/jwt';

const prisma = new PrismaClient();

async function run() {
  const user = await prisma.user.findFirst({ where: { role: 'borrower' }});
  if (!user) { console.log('No borrower found'); return; }
  
  const tokens = generateTokens(user.id, user.role);
  try {
    const res = await axios.get('http://localhost:3000/api/v1/borrower/applications', {
      headers: { Authorization: `Bearer ${tokens.accessToken}` }
    });
    console.log("Success:", res.data.success);
    console.log("Apps count:", res.data.data.length);
  } catch (err: any) {
    console.log('Error:', err.response?.data || err.message);
  }
}
run();
