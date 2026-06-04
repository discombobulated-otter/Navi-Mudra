import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();

async function run() {
  const apps = await prisma.loanApplication.findMany({
    include: { documents: true }
  });
  console.log("Total apps:", apps.length);
  for (const app of apps) {
    if (app.documents.length > 0) {
      console.log(`App ${app.id} has ${app.documents.length} docs`);
    }
  }
}
run();
