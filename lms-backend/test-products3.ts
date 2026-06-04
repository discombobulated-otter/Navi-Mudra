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
  console.log(JSON.stringify(products.map(p => ({
    name: p.name, 
    hasTemplate: !!p.formTemplate, 
    hasPages: !!(p.formTemplate?.pages?.length),
    fieldCount: p.formTemplate?.pages?.[0]?.fields?.length,
    docCount: p.requiredDocuments?.length
  })), null, 2));
}
run();
