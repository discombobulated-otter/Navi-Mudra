import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();

async function main() {
  const employees = await prisma.bankEmployee.findMany({ include: { user: true } });
  console.log("Employees:", employees.map(e => ({
    name: e.name,
    role: e.role,
    employeeCode: e.employeeCode,
    bankEmployeeUserId: e.userId,
    actualUserId: e.user?.id,
    actualUserEmail: e.user?.email,
  })));
}
main().catch(console.error).finally(() => prisma.$disconnect());
