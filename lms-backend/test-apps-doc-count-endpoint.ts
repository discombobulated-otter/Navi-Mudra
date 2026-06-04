import { PrismaClient } from '@prisma/client';
import axios from 'axios';
const { generateAccessToken } = require('./src/utils/jwt');

const prisma = new PrismaClient();

async function run() {
  const apps = await prisma.loanApplication.findMany({
    where: { status: 'disbursed' },
    include: { borrower: { include: { user: true } } }
  });
  
  for (const app of apps) {
    if (!app.borrower?.user) continue;
    const user = app.borrower.user;
    const token = generateAccessToken({ userId: user.id, role: 'borrower', image: null, name: user.name, email: user.email });
    try {
      const res = await axios.get(`http://localhost:3000/api/v1/applications/${app.id}/documents`, {
        headers: { Authorization: `Bearer ${token}` }
      });
      console.log(`App ${app.id} /documents count:`, res.data.data.length);
      console.log(res.data.data.map((d:any) => d.documentType));
    } catch (err: any) {
      console.log('Error:', err.message);
    }
  }
}
run();
