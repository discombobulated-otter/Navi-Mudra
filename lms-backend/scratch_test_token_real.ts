import 'dotenv/config';
import { PrismaClient } from '@prisma/client';
import { generateAccessToken } from './src/utils/jwt';

const prisma = new PrismaClient();

async function run() {
  const employee = await prisma.bankEmployee.findFirst({ where: { role: 'manager' }});
  if (!employee) {
    console.log("No manager found");
    return;
  }
  const token = generateAccessToken({ 
    userId: employee.userId, 
    role: 'manager', 
    image: '', 
    name: 'test', 
    email: 'test@test.com' 
  });
  console.log(token);
}
run();
