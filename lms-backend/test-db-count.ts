import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();

async function main() {
  const tables = [
    'otp', 'user', 'bankEmployee', 'borrowerProfile', 'supportTicket',
    'borrowerSession', 'kycProfile', 'kycDocument', 'loanProduct',
    'loanProductDocument', 'loanFormTemplate', 'loanFormPage',
    'loanFormField', 'loanApplication', 'loanPageValue', 'loanFieldValue',
    'loanDocument', 'loanMessage', 'notification', 'activeLoan',
    'emiEntry', 'sanctionLetter', 'branch'
  ];

  for (const table of tables) {
    try {
      const count = await (prisma[table as any] as any).count();
      console.log(`${table}: ${count}`);
      if (count > 0 && ['user', 'bankEmployee', 'borrowerProfile', 'loanProduct', 'loanApplication', 'branch'].includes(table)) {
        const items = await (prisma[table as any] as any).findMany({ take: 5 });
        console.log(`  Sample:`, JSON.stringify(items, null, 2));
      }
    } catch (e: any) {
      console.log(`Failed to query ${table}: ${e.message}`);
    }
  }
}

main().catch(console.error).finally(() => prisma.$disconnect());
