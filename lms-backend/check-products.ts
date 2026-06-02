import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();
async function main() {
  const products = await prisma.loanProduct.findMany({ include: { requiredDocuments: true, formTemplate: { include: { pages: { include: { fields: true } } } } } });
  console.log(JSON.stringify(products, null, 2));
}
main();
