import { PrismaClient } from '@prisma/client';
import axios from 'axios';

const prisma = new PrismaClient();

async function run() {
  const borrower = await prisma.borrowerProfile.findFirst({ include: { user: true }});
  if (!borrower || !borrower.user) { console.log('No borrower found'); return; }
  
  try {
    const loginRes = await axios.post('http://localhost:3000/api/v1/auth/login', {
      email: borrower.user.email,
      password: 'password123'
    });
    const token = loginRes.data.data.tokens.accessToken;
    const res = await axios.get('http://localhost:3000/api/v1/borrower/applications', {
      headers: { Authorization: `Bearer ${token}` }
    });
    console.log("Success:", res.data.success);
    console.log("Apps count:", res.data.data.length);
  } catch (err: any) {
    console.log('Error Code:', err.response?.status);
    console.log('Error Data:', err.response?.data);
  }
}
run();
