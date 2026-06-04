import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();

async function run() {
  const app = await prisma.loanApplication.findFirst({
    include: { borrower: { include: { kycProfile: { include: { documents: true } } } } }
  });
  if (app && app.borrower.kycProfile && app.borrower.kycProfile.documents.length > 0) {
    console.log("App ID:", app.id);
    console.log("KYC Doc ID:", app.borrower.kycProfile.documents[0].id);
  }
}
run();
