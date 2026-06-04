import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();

async function run() {
  const apps = await prisma.loanApplication.findMany({ select: { id: true, loanProductId: true }});
  console.log("Apps:");
  console.table(apps);

  const products = await prisma.loanProduct.findMany({ select: { id: true, name: true, isActive: true, isClosed: true }});
  console.log("Products:");
  console.table(products);
}
run();
