import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();
async function run() {
  const borrower = await prisma.borrowerProfile.findFirst({
      include: { kycProfile: { include: { documents: true } } },
    });
  if (!borrower) return;
  const applications = await prisma.loanApplication.findMany({
      where: { borrowerId: borrower.id },
      include: {
        documents: true,
      },
    });
  console.log('Apps:', applications.length);
}
run();
