import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();

async function run() {
  const manager = await prisma.bankEmployee.findFirst({
    where: { role: 'manager' },
  });
  console.log("Manager:", manager?.id, "IFSC:", manager?.ifscCode);

  const apps = await prisma.loanApplication.findMany({
    select: { id: true, status: true, assignedManagerId: true, assignedOfficerId: true, ifscCode: true }
  });
  console.log("Apps total:", apps.length);
  if (apps.length > 0) {
    console.log("Sample apps:", apps.slice(0, 3));
  }
}
run();
