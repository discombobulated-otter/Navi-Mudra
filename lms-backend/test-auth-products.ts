import { PrismaClient } from '@prisma/client';
import { generateTokens } from './src/utils/jwt';
import axios from 'axios';

const prisma = new PrismaClient();

async function run() {
  const user = await prisma.user.findFirst({ where: { role: 'borrower' }});
  if (!user) { console.log('No borrower found'); return; }
  
  const tokens = generateTokens(user.id, user.role);
  try {
    const res = await axios.get('http://localhost:3000/api/v1/products', {
      headers: { Authorization: `Bearer ${tokens.accessToken}` }
    });
    console.log(res.data.success, res.data.data.length);
  } catch (err: any) {
    console.log('Error', err.response?.data || err.message);
  }
}
run();
