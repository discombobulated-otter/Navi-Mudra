const { PrismaClient } = require('@prisma/client');
const prisma = new PrismaClient();
async function run() {
  const apps = await prisma.loanApplication.findMany({ where: { borrowerId: null } });
  console.log('Apps with null borrowerId:', apps.length);
}
run().finally(() => prisma.$disconnect());
