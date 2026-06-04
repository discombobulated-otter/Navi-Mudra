import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

async function run() {
  const user = await prisma.user.findFirst({
     where: { borrowerProfile: { isNot: null } },
     include: { borrowerProfile: true }
  });
  if (!user || !user.borrowerProfile) return;
  
  const apps = await prisma.loanApplication.findMany({
    where: { borrowerId: user.borrowerProfile.id }
  });
  console.log("Apps found:", apps.length);
  
  const activeLoans = await prisma.activeLoan.findMany({
    where: { borrowerId: user.borrowerProfile.id }
  });
  console.log("Active loans found:", activeLoans.length);
  if (activeLoans.length > 0) {
    console.log("Active loan application ID:", activeLoans[0].applicationId);
    
    const appForLoan = await prisma.loanApplication.findUnique({
      where: { id: activeLoans[0].applicationId }
    });
    console.log("App for loan borrowerId:", appForLoan?.borrowerId);
    console.log("User borrowerId:", user.borrowerProfile.id);
  }
}
run();
