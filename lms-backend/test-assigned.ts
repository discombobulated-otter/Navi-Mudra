import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

async function run() {
  try {
    const officer = await prisma.bankEmployee.findFirst({ where: { role: 'officer' } });
    const kyc = await prisma.kYCProfile.findFirst({ where: { id: 'ad809cf9-3296-4ca5-82ab-3f8fef1eb12c' } });
    console.log('Officer:', officer?.id, 'IFSC:', officer?.ifscCode);
    console.log('KYC officer:', kyc?.officerAssignedId, 'IFSC:', kyc?.ifscCode);
  } finally {
    await prisma.$disconnect();
  }
}
run();
