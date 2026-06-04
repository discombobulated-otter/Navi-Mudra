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
      const res = await axios.get(`http://localhost:3000/api/v1/applications`, {
        headers: { Authorization: `Bearer ${token}` }
      });
      const data = res.data.data;
      if (data.length > 0) {
        const foundApp = data.find((a:any) => a.id === app.id);
        if (foundApp) {
          console.log(`App ${app.id} Documents count:`, foundApp.documents.length);
        }
      }
    } catch (err: any) {
      console.log('Error:', err.message);
    }
  }
}
run();
