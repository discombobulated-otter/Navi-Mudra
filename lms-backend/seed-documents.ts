// seed-documents.ts — run once to populate per-type loan product documents
// Usage: npx ts-node seed-documents.ts

import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

const PER_TYPE_DOCS: Record<string, Array<{ documentType: string; isMandatory: boolean }>> = {
  personal: [],
  quick:    [],
  home: [
    { documentType: 'Property Documents',      isMandatory: true  },
    { documentType: 'Building Plan',           isMandatory: true  },
    { documentType: 'Encumbrance Certificate', isMandatory: true  },
    { documentType: 'NOC Builder',             isMandatory: false },
  ],
  vehicle: [
    { documentType: 'Vehicle Quotation',  isMandatory: true  },
    { documentType: 'RC Book',            isMandatory: false },
    { documentType: 'Insurance Document', isMandatory: false },
  ],
  education: [
    { documentType: 'Admission Letter', isMandatory: true },
    { documentType: 'Fee Structure',    isMandatory: true },
    { documentType: 'Academic Records', isMandatory: true },
  ],
  business: [
    { documentType: 'Business Registration',   isMandatory: true },
    { documentType: 'GST Returns',             isMandatory: true },
    { documentType: 'Business Bank Statement', isMandatory: true },
  ],
  gold: [
    { documentType: 'Gold Valuation',       isMandatory: true  },
    { documentType: 'Gold Ownership Proof', isMandatory: false },
  ],
  insurance: [
    { documentType: 'Insurance Policy',  isMandatory: true },
    { documentType: 'Premium Receipts', isMandatory: true },
  ],
  taxation: [
    { documentType: 'Tax Demand Notice', isMandatory: true },
  ],
  government: [
    { documentType: 'Government ID',       isMandatory: true },
    { documentType: 'Service Certificate', isMandatory: true },
  ],
};

const COMMON_DOCS = [
  { documentType: 'Income Proof',   isMandatory: true },
  { documentType: 'Bank Statement', isMandatory: true },
];

async function main() {
  const products = await prisma.loanProduct.findMany({
    select: { id: true, loanType: true, name: true },
  });

  console.log(`Found ${products.length} products. Seeding...`);
  let totalSeeded = 0;

  for (const product of products) {
    await prisma.loanProductDocument.deleteMany({ where: { loanProductId: product.id } });

    const typeDocs = PER_TYPE_DOCS[product.loanType] ?? [];
    const allDocs = [...COMMON_DOCS, ...typeDocs];

    for (const doc of allDocs) {
      await prisma.loanProductDocument.create({
        data: { loanProductId: product.id, ...doc },
      });
    }

    console.log(`  ✓ ${product.name} (${product.loanType}): ${allDocs.length} docs`);
    totalSeeded += allDocs.length;
  }

  console.log(`\nDone. Seeded ${totalSeeded} documents across ${products.length} products.`);
}

main()
  .catch((e) => { console.error(e); process.exit(1); })
  .finally(() => prisma.$disconnect());
