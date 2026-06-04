import { PrismaClient } from '@prisma/client';
import axios from 'axios';
const { generateAccessToken } = require('./src/utils/jwt');

const prisma = new PrismaClient();

async function run() {
  const user = await prisma.user.findFirst({
     where: { borrowerProfile: { isNot: null } },
     // @ts-ignore
     include: { borrowerProfile: { include: { loanApplications: { where: { status: 'disbursed' } } } } }
  });
  // @ts-ignore
  if (!user || !user.borrowerProfile) { console.log('No borrower found'); return; }
  
  const token = generateAccessToken({ userId: user.id, role: 'borrower', image: null, name: user.name, email: user.email });
  try {
    // @ts-ignore
    const appId = user.borrowerProfile.loanApplications[0]?.id;
    if (!appId) { console.log("No disbursed apps found"); return; }
    const res = await axios.get(`http://localhost:3000/api/v1/applications/${appId}/documents`, {
      headers: { Authorization: `Bearer ${token}` }
    });
    console.log("Success:", res.data.success);
    console.log("Docs count:", res.data.data.length);
  } catch (err: any) {
    console.log('Error:', err.response?.data || err.message);
  }
}
run();
