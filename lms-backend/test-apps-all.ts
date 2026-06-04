import { PrismaClient } from '@prisma/client';
import axios from 'axios';
const { generateAccessToken } = require('./src/utils/jwt');

const prisma = new PrismaClient();

async function run() {
  const user = await prisma.user.findFirst({
     where: { borrowerProfile: { isNot: null } },
     include: { borrowerProfile: true }
  });
  if (!user || !user.borrowerProfile) return;
  const token = generateAccessToken({ userId: user.id, role: 'borrower', image: null, name: user.name, email: user.email });
  
  try {
    const res = await axios.get(`http://localhost:3000/api/v1/applications`, {
      headers: { Authorization: `Bearer ${token}` }
    });
    console.log("Apps returned:", res.data.data.map((a:any) => a.id));
    
    const loansRes = await axios.get(`http://localhost:3000/api/v1/loans/my-loans`, {
      headers: { Authorization: `Bearer ${token}` }
    });
    console.log("Loans returned:", loansRes.data.data.map((l:any) => l.applicationId));
  } catch (err: any) {
    console.log('Error:', err.response?.data || err.message);
  }
}
run();
