import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();

async function check() {
  const docs = await prisma.kYCDocument.findMany({ take: 5 });
  console.log(docs);
}
check();
