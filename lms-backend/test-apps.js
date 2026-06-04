const { PrismaClient } = require('@prisma/client');
const prisma = new PrismaClient();

async function main() {
  const apps = await prisma.loanApplication.findMany({
    where: {
      activeLoans: {
        some: {
          emiSchedule: {
            some: {
              status: "paid"
            }
          }
        }
      }
    },
    include: {
      activeLoans: {
        include: {
          emiSchedule: true
        }
      }
    }
  });
  if (apps.length > 0) {
    console.log(JSON.stringify(apps[0].activeLoans[0], null, 2));
  }
}

main().catch(console.error).finally(() => prisma.$disconnect());
