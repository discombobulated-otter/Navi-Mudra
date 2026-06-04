import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();
async function run() {
  const profile = await prisma.kYCProfile.findFirst({
    where: { borrower: { user: { name: { contains: 'Sumit' } } } },
    include: { documents: true, borrower: { include: { user: true } } }
  });
  if (!profile) { console.log('not found'); return; }
  console.log('Overall Status:', profile.overallStatus);
  console.log('Docs:', profile.documents.map(d => ({ type: d.documentType, status: d.verificationStatus })));
}
run();
