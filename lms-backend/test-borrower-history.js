const { PrismaClient } = require('@prisma/client');
const jwt = require('jsonwebtoken');

const prisma = new PrismaClient();

async function test() {
  const application = await prisma.loanApplication.findFirst({
    where: { assignedOfficerId: { not: null }, borrowerId: { not: null } },
    include: { borrower: { include: { user: true } } },
  });

  if (!application) {
    console.log("No valid application found");
    return;
  }

  console.log(`Testing with Application ID: ${application.id}`);
  console.log(`Borrower User ID: ${application.borrower.userId}`);

  const user = application.borrower.user;
  const token = jwt.sign(
    { userId: user.id, email: user.email, role: 'borrower' },
    process.env.JWT_ACCESS_SECRET || 'your_secret_key_here',
    { expiresIn: '1h' }
  );

  const url = `http://localhost:3000/api/v1/borrower/messages/${application.id}`;
  console.log(`Fetching ${url} ...`);

  const response = await fetch(url, {
    headers: {
      Authorization: `Bearer ${token}`
    }
  });

  console.log(`Status: ${response.status}`);
  const data = await response.json();
  console.log("Response:", JSON.stringify(data, null, 2));
}

test()
  .catch(console.error)
  .finally(() => prisma.$disconnect());
