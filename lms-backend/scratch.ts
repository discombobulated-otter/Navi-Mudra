import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();

async function main() {
  const updated = await prisma.kYCProfile.updateMany({
    where: { overallStatus: 'submitted' },
    data: { overallStatus: 'verified' }
  });
  console.log(`Updated ${updated.count} profiles to verified.`);
}
main().catch(console.error).finally(() => prisma.$disconnect());
