import { PrismaClient } from '@prisma/client';
import axios from 'axios';
const { generateAccessToken } = require('./src/utils/jwt');

const prisma = new PrismaClient();

async function run() {
  const app = await prisma.loanApplication.findFirst({
    where: { status: 'disbursed' },
    include: { borrower: { include: { user: true } } }
  });
  if (!app) { console.log('no disbursed app'); return; }
  
  const user = app.borrower!.user;
  
  const token = generateAccessToken({ userId: user.id, role: 'borrower', image: null, name: user.name, email: user.email });
  try {
    const res = await axios.get(`http://localhost:3000/api/v1/applications`, {
      headers: { Authorization: `Bearer ${token}` }
    });
    const data = res.data.data;
    if (data.length > 0) {
      console.log("Documents count in getApplications:", data.find((a:any) => a.id === app.id).documents.length);
      console.log(data.find((a:any) => a.id === app.id).documents.map((d:any) => d.documentType));
    }
  } catch (err: any) {
    console.log('Error:', err.response?.data || err.message);
  }
}
run();
