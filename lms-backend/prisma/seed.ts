import { PrismaClient, LoanType } from '@prisma/client';
import bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

async function main() {
  console.log('🌱 Seeding database...\n');

  // ── 1. Admin user ──────────────────────────────────────────────────────────
  const adminEmail = 'admin@lms.demo';
  const adminPassword = 'Admin@123';

  let adminUser = await prisma.user.findUnique({ where: { email: adminEmail } });
  if (!adminUser) {
    const hash = await bcrypt.hash(adminPassword, 10);
    adminUser = await prisma.user.create({
      data: { name: 'System Admin', email: adminEmail, password: hash },
    });
    await prisma.bankEmployee.create({
      data: {
        userId: adminUser.id,
        name: 'System Admin',
        email: adminEmail,
        role: 'admin',
        employeeCode: 'ADM-001',
        mustChangePassword: false,
        status: 'active',
      },
    });
    console.log(`✅ Admin created`);
    console.log(`   Email   : ${adminEmail}`);
    console.log(`   Password: ${adminPassword}\n`);
  } else {
    console.log(`⏭  Admin already exists (${adminEmail})\n`);
  }

  // ── 2. Branches ────────────────────────────────────────────────────────────
  const branches = [
    { name: 'Magna',    ifscCode: 'NAVI0001001', city: 'Mumbai',    state: 'Maharashtra' },
    { name: 'Arena',    ifscCode: 'NAVI0002001', city: 'New Delhi', state: 'Delhi' },
    { name: 'Floating', ifscCode: 'NAVI0003001', city: 'Bangalore', state: 'Karnataka' },
    { name: 'Enroute',  ifscCode: 'NAVI0004001', city: 'Chennai',   state: 'Tamil Nadu' },
    { name: 'Fiesta',   ifscCode: 'NAVI0005001', city: 'Hyderabad', state: 'Telangana' },
    { name: 'Oasis',    ifscCode: 'NAVI0006001', city: 'Pune',      state: 'Maharashtra' },
    { name: 'Maitri',   ifscCode: 'NAVI0007001', city: 'Kolkata',   state: 'West Bengal' },
    { name: 'Vista',    ifscCode: 'NAVI0008001', city: 'Ahmedabad', state: 'Gujarat' },
  ];

  let branchCount = 0;
  for (const b of branches) {
    await prisma.branch.upsert({
      where:  { ifscCode: b.ifscCode },
      update: { name: b.name },
      create: b,
    });
    branchCount++;
  }
  console.log(`✅ ${branchCount} branches seeded\n`);

  // ── 3. Loan Products ───────────────────────────────────────────────────────
  const products: { name: string; loanType: LoanType; description: string; interestRate: number; processingFee: number; penaltyRate: number; minimumAmount: number; maximumAmount: number; minimumTenure: number; maximumTenure: number; minimumSalary: number; minimumCreditScore: number; isActive: boolean }[] = [
    {
      name: 'Home Loan',
      loanType: LoanType.home,
      description: 'Finance your dream home with competitive rates and flexible tenure.',
      interestRate: 8.5,
      processingFee: 5000,
      penaltyRate: 2.0,
      minimumAmount: 500000,
      maximumAmount: 50000000,
      minimumTenure: 60,
      maximumTenure: 300,
      minimumSalary: 30000,
      minimumCreditScore: 700,
      isActive: true,
    },
    {
      name: 'Personal Loan',
      loanType: LoanType.personal,
      description: 'Quick personal loans for any purpose — no collateral needed.',
      interestRate: 14.5,
      processingFee: 1500,
      penaltyRate: 3.0,
      minimumAmount: 25000,
      maximumAmount: 2000000,
      minimumTenure: 12,
      maximumTenure: 60,
      minimumSalary: 20000,
      minimumCreditScore: 650,
      isActive: true,
    },
    {
      name: 'Business Loan',
      loanType: LoanType.business,
      description: 'Fuel your business growth with tailored financing solutions.',
      interestRate: 12.0,
      processingFee: 3000,
      penaltyRate: 2.5,
      minimumAmount: 100000,
      maximumAmount: 10000000,
      minimumTenure: 12,
      maximumTenure: 84,
      minimumSalary: 50000,
      minimumCreditScore: 680,
      isActive: true,
    },
    {
      name: 'Vehicle Loan',
      loanType: LoanType.vehicle,
      description: 'Drive home your dream car or two-wheeler with easy EMIs.',
      interestRate: 10.5,
      processingFee: 2000,
      penaltyRate: 2.0,
      minimumAmount: 50000,
      maximumAmount: 5000000,
      minimumTenure: 12,
      maximumTenure: 84,
      minimumSalary: 15000,
      minimumCreditScore: 620,
      isActive: true,
    },
    {
      name: 'Education Loan',
      loanType: LoanType.education,
      description: 'Invest in education — cover tuition, living expenses and more.',
      interestRate: 9.5,
      processingFee: 1000,
      penaltyRate: 1.5,
      minimumAmount: 100000,
      maximumAmount: 7500000,
      minimumTenure: 12,
      maximumTenure: 120,
      minimumSalary: 0,
      minimumCreditScore: 600,
      isActive: true,
    },
    {
      name: 'Gold Loan',
      loanType: LoanType.gold,
      description: 'Unlock the value of your gold jewellery for instant liquidity.',
      interestRate: 7.5,
      processingFee: 500,
      penaltyRate: 1.5,
      minimumAmount: 10000,
      maximumAmount: 2000000,
      minimumTenure: 3,
      maximumTenure: 24,
      minimumSalary: 0,
      minimumCreditScore: 0,
      isActive: true,
    },
    {
      name: 'Quick Cash Loan',
      loanType: LoanType.quick,
      description: 'Emergency cash in hand within hours — minimal documentation.',
      interestRate: 18.0,
      processingFee: 999,
      penaltyRate: 4.0,
      minimumAmount: 5000,
      maximumAmount: 200000,
      minimumTenure: 3,
      maximumTenure: 18,
      minimumSalary: 10000,
      minimumCreditScore: 550,
      isActive: true,
    },
    {
      name: 'Government Scheme Loan',
      loanType: LoanType.government,
      description: 'Subsidised loans under Pradhan Mantri schemes for eligible applicants.',
      interestRate: 6.0,
      processingFee: 0,
      penaltyRate: 1.0,
      minimumAmount: 50000,
      maximumAmount: 1000000,
      minimumTenure: 12,
      maximumTenure: 60,
      minimumSalary: 0,
      minimumCreditScore: 0,
      isActive: true,
    },
  ];

  let productCount = 0;
  for (const p of products) {
    const existing = await prisma.loanProduct.findFirst({ where: { name: p.name } });
    if (!existing) {
      await prisma.loanProduct.create({ data: p as any });
      productCount++;
    }
  }
  console.log(`✅ ${productCount} new loan products seeded (${products.length - productCount} already existed)\n`);

  console.log('🎉 Seed complete!');
}

main()
  .catch((e) => { console.error(e); process.exit(1); })
  .finally(() => prisma.$disconnect());
