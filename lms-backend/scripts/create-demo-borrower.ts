import { PrismaClient } from '@prisma/client';
import bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

async function main() {
  const email = 'demo.borrower@example.com';
  const password = 'Password123!';
  const firstName = 'Demo';
  const lastName = 'Borrower';

  console.log(`Checking if demo user ${email} already exists...`);
  const existingUser = await prisma.user.findUnique({ where: { email } });

  if (existingUser) {
    console.log(`User ${email} already exists. Updating password to demo password...`);
    const passwordHash = await bcrypt.hash(password, 10);
    await prisma.user.update({
      where: { id: existingUser.id },
      data: { password: passwordHash },
    });
    console.log(`Demo user password reset. You can now log in.`);
  } else {
    console.log(`Creating demo user ${email}...`);
    const passwordHash = await bcrypt.hash(password, 10);
    
    await prisma.$transaction(async (tx) => {
      const user = await tx.user.create({
        data: {
          email,
          password: passwordHash,
          name: `${firstName} ${lastName}`,
        },
      });

      await tx.borrowerProfile.create({
        data: {
          userId: user.id,
          firstName,
          lastName,
        },
      });
    });

    console.log(`✅ Demo borrower created successfully!`);
  }
  
  console.log('\n--- DEMO CREDENTIALS ---');
  console.log(`Email:    ${email}`);
  console.log(`Password: ${password}`);
  console.log('------------------------\n');
}

main()
  .catch((e) => {
    console.error('❌ Failed to create demo user:', e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
