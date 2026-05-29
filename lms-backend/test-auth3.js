const { PrismaClient } = require('@prisma/client');
const jwt = require('jsonwebtoken');

async function test() {
  const prisma = new PrismaClient();
  const user = await prisma.user.findUnique({ where: { email: 'nanny199505@gmail.com' }});
  const employee = await prisma.bankEmployee.findUnique({ where: { userId: user.id }});
  
  const token = jwt.sign(
    { id: user.id, userId: user.id, email: user.email, role: employee.role, name: employee.name, image: null },
    'WatchAOT',
    { expiresIn: '1h' }
  );

  const offRes = await fetch('http://localhost:3000/api/v1/manager/applications/officers', {
    headers: { Authorization: 'Bearer ' + token }
  });
  console.log(await offRes.text());
  prisma.$disconnect();
}
test().catch(console.error);
