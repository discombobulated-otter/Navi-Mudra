import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();

async function run() {
  const app = await prisma.loanApplication.findFirst({
    where: { status: 'disbursed' },
    include: { 
      documents: true,
      borrower: { include: { kycProfile: { include: { documents: true } } } }
    }
  });
  if (!app) { console.log('no disbursed app'); return; }
  
  console.log("App docs count:", app.documents.length);
  app.documents.forEach(d => console.log(" - App Doc:", d.documentType, d.name));
  
  const kyc = app.borrower?.kycProfile;
  if (kyc) {
    console.log("KYC docs count:", kyc.documents?.length || 0);
    kyc.documents?.forEach(d => console.log(" - KYC Doc:", d.documentType, d.filename));
    console.log("KYC userPhotoUrl:", !!kyc.userPhotoUrl);
    console.log("KYC signatureUrl:", !!kyc.digitalSignatureUrl);
  }
}
run();
