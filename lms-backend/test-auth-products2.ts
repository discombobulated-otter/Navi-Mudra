import { PrismaClient } from '@prisma/client';
import axios from 'axios';

const prisma = new PrismaClient();

async function run() {
  const user = await prisma.user.findFirst({ where: { role: 'borrower' }});
  if (!user) { console.log('No borrower found'); return; }
  
  try {
    const loginRes = await axios.post('http://localhost:3000/api/v1/auth/login', {
      email: user.email,
      password: 'password123'
    });
    const token = loginRes.data.data.tokens.accessToken;
    const res = await axios.get('http://localhost:3000/api/v1/products', {
      headers: { Authorization: `Bearer ${token}` }
    });
    console.log(res.data.success, res.data.data.length);
  } catch (err: any) {
    console.log('Error', err.response?.data || err.message);
  }
}
run();
