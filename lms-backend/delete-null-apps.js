const { PrismaClient } = require('@prisma/client');
const prisma = new PrismaClient();

async function run() {
  try {
    const result = await prisma.loanApplication.deleteMany({
      where: { borrowerId: null }
    });
    console.log(`Successfully deleted ${result.count} loan applications that had no borrower.`);
  } catch (error) {
    console.error("Error deleting applications:", error);
  } finally {
    await prisma.$disconnect();
  }
}

run();
