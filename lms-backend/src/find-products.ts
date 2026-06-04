import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();
async function main() {
    const products = await prisma.loanProduct.findMany();
    console.log(products);
}
main().catch(console.error).finally(() => prisma.$disconnect());
