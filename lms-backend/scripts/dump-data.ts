/**
 * dump-data.ts
 * Exports all table data as a single JSON file before the audit-log migration.
 * Run with: npx ts-node scripts/dump-data.ts
 * Queries tables sequentially to stay within Aiven's connection limit.
 */
import { prisma } from '../src/config/prisma';
import * as fs from 'fs';
import * as path from 'path';

async function main() {
  console.log('🔄  Connecting to database…');

  // Query sequentially so we only need 1 open connection at a time
  const users               = await prisma.user.findMany();              console.log(`  users                  ${users.length}`);
  const bankEmployees       = await prisma.bankEmployee.findMany();       console.log(`  bankEmployees          ${bankEmployees.length}`);
  const borrowerProfiles    = await prisma.borrowerProfile.findMany();    console.log(`  borrowerProfiles       ${borrowerProfiles.length}`);
  const borrowerSessions    = await prisma.borrowerSession.findMany();    console.log(`  borrowerSessions       ${borrowerSessions.length}`);
  const kycProfiles         = await prisma.kYCProfile.findMany();         console.log(`  kycProfiles            ${kycProfiles.length}`);
  const kycDocuments        = await prisma.kYCDocument.findMany();        console.log(`  kycDocuments           ${kycDocuments.length}`);
  const supportTickets      = await prisma.supportTicket.findMany();      console.log(`  supportTickets         ${supportTickets.length}`);
  const branches            = await prisma.branch.findMany();             console.log(`  branches               ${branches.length}`);
  const loanProducts        = await prisma.loanProduct.findMany();        console.log(`  loanProducts           ${loanProducts.length}`);
  const loanProductDocuments= await prisma.loanProductDocument.findMany();console.log(`  loanProductDocuments   ${loanProductDocuments.length}`);
  const loanFormTemplates   = await prisma.loanFormTemplate.findMany();   console.log(`  loanFormTemplates      ${loanFormTemplates.length}`);
  const loanFormPages       = await prisma.loanFormPage.findMany();       console.log(`  loanFormPages          ${loanFormPages.length}`);
  const loanFormFields      = await prisma.loanFormField.findMany();      console.log(`  loanFormFields         ${loanFormFields.length}`);
  const loanApplications    = await prisma.loanApplication.findMany();    console.log(`  loanApplications       ${loanApplications.length}`);
  const loanPageValues      = await prisma.loanPageValue.findMany();      console.log(`  loanPageValues         ${loanPageValues.length}`);
  const loanFieldValues     = await prisma.loanFieldValue.findMany();     console.log(`  loanFieldValues        ${loanFieldValues.length}`);
  const loanDocuments       = await prisma.loanDocument.findMany();       console.log(`  loanDocuments          ${loanDocuments.length}`);
  const loanMessages        = await prisma.loanMessage.findMany();        console.log(`  loanMessages           ${loanMessages.length}`);
  const notifications       = await prisma.notification.findMany();       console.log(`  notifications          ${notifications.length}`);
  const activeLoans         = await prisma.activeLoan.findMany();         console.log(`  activeLoans            ${activeLoans.length}`);
  const emiEntries          = await prisma.eMIEntry.findMany();           console.log(`  emiEntries             ${emiEntries.length}`);
  const sanctionLetters     = await prisma.sanctionLetter.findMany();     console.log(`  sanctionLetters        ${sanctionLetters.length}`);
  const otps                = await prisma.otp.findMany();               console.log(`  otps                   ${otps.length}`);

  const dump = {
    exportedAt: new Date().toISOString(),
    tables: {
      users,
      bankEmployees,
      borrowerProfiles,
      borrowerSessions,
      kycProfiles,
      kycDocuments,
      supportTickets,
      branches,
      loanProducts,
      loanProductDocuments,
      loanFormTemplates,
      loanFormPages,
      loanFormFields,
      loanApplications,
      loanPageValues,
      loanFieldValues,
      loanDocuments,
      loanMessages,
      notifications,
      activeLoans,
      emiEntries,
      sanctionLetters,
      otps,
    },
  };

  const outputPath = path.join(__dirname, `../db-backup-${Date.now()}.json`);
  fs.writeFileSync(outputPath, JSON.stringify(dump, null, 2), 'utf-8');

  console.log('\n✅  Backup complete!');
  console.log(`📁  Saved to: ${outputPath}`);
}

main()
  .catch((e) => { console.error('❌  Dump failed:', e); process.exit(1); })
  .finally(() => prisma.$disconnect());

