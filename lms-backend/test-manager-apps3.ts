import { PrismaClient } from '@prisma/client';
import axios from 'axios';
const { generateAccessToken } = require('./src/utils/jwt');

const prisma = new PrismaClient();

async function run() {
  const employee = await prisma.bankEmployee.findFirst({
    where: { role: { in: ['MANAGER', 'branch_manager', 'manager'] } },
    include: { user: true }
  });
  if (!employee) { console.log('no manager'); return; }
  
  console.log("Manager role is:", employee.role);
  
  const token = generateAccessToken({ userId: employee.userId, role: 'manager', image: null, name: employee.user.name, email: employee.user.email });
  try {
    const res = await axios.get(`http://localhost:3000/api/v1/manager/applications/all`, {
      headers: { Authorization: `Bearer ${token}` }
    });
    console.log("Count:", res.data.data.length);
  } catch (err: any) {
    console.log('Error:', err.response?.data || err.message);
  }
}
run();
