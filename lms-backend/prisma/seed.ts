import { PrismaClient } from '@prisma/client';
import bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

async function main() {
  const adminEmail = 'admin@lms.demo'; // Default admin email
  const adminPassword = 'adminpassword123'; // Default admin password

  console.log(`Checking if admin user (${adminEmail}) exists...`);
  
  let user = await prisma.user.findUnique({
    where: { email: adminEmail },
  });

  if (!user) {
    console.log('Admin user not found. Creating one...');
    const passwordHash = await bcrypt.hash(adminPassword, 10);
    
    user = await prisma.user.create({
      data: {
        name: 'System Admin',
        email: adminEmail,
        password: passwordHash,
      },
    });

    await prisma.bankEmployee.create({
      data: {
        userId: user.id,
        name: 'System Admin',
        email: adminEmail,
        role: 'admin',
        employeeCode: 'ADM-001',
        mustChangePassword: true,
        status: 'active',
      },
    });

    console.log(`Admin user created!`);
    console.log(`Email: ${adminEmail}`);
    console.log(`Password: ${adminPassword}`);
    console.log(`Please login and change your password immediately.`);
  } else {
    console.log('Admin user already exists. Skipping seed.');
  }
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
