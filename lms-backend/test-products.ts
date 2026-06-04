import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();
async function run() {
  const products = await prisma.loanProduct.findMany({
    where: { isActive: true },
    include: {
      requiredDocuments: true,
      formTemplate: {
        include: {
          pages: {
            include: { fields: true },
          },
        },
      },
    },
  });
  console.log(JSON.stringify(products, null, 2));
}
run();
