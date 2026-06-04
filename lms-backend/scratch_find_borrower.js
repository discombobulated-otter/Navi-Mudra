const { PrismaClient } = require('@prisma/client');
const prisma = new PrismaClient();
async function main() {
  const borrower = await prisma.borrowerProfile.findFirst({ include: { user: true }});
  const product = await prisma.loanProduct.findFirst();
  console.log(borrower.userId, product.id);
}
main().catch(console.error);
