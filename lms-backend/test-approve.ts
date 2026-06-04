import { PrismaClient } from '@prisma/client';
import axios from 'axios';
const { generateAccessToken } = require('./src/utils/jwt');

const prisma = new PrismaClient();

async function run() {
  let token;
  let kycId;
  try {
    const officer = await prisma.bankEmployee.findFirst({ where: { role: 'officer' } });
    if (!officer) { console.log('No officer'); return; }
    token = generateAccessToken({ userId: officer.userId, role: 'officer', image: null, name: officer.name, email: officer.email });
    
    const kyc = await prisma.kYCProfile.findFirst({ where: { overallStatus: 'submitted' } });
    if (!kyc) { console.log('No submitted KYC'); return; }
    kycId = kyc.id;
  } catch (err: any) {
    console.log('DB error:', err);
    return;
  } finally {
    await prisma.$disconnect();
  }
  
  if (kycId) {
    try {
      console.log('Patching kyc:', kycId);
      const res = await axios.patch(`http://localhost:3000/api/v1/officer/kyc/${kycId}/status`, 
        { status: 'verified' },
        { headers: { Authorization: `Bearer ${token}` } }
      );
      console.log("Success:", res.data.success);
      console.log("Data:", res.data.data);
    } catch (err: any) {
      console.log('Error Code:', err.response?.status);
      console.log('Error Data:', err.response?.data);
    }
  }
}
run();
