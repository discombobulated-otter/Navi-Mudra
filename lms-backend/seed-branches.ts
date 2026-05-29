import { PrismaClient } from '@prisma/client';
const prisma = new PrismaClient();

async function main() {
  const branches = [
    { name: 'Magna', ifscCode: 'MAGN0001', city: 'Mumbai', state: 'Maharashtra' },
    { name: 'Arena', ifscCode: 'AREN0002', city: 'Delhi', state: 'Delhi' },
    { name: 'Floating', ifscCode: 'FLOT0003', city: 'Bengaluru', state: 'Karnataka' },
    { name: 'Enroute', ifscCode: 'ENRO0004', city: 'Hyderabad', state: 'Telangana' },
    { name: 'Fiesta', ifscCode: 'FEST0005', city: 'Chennai', state: 'Tamil Nadu' },
    { name: 'Oasis', ifscCode: 'OASI0006', city: 'Pune', state: 'Maharashtra' },
    { name: 'Maitri', ifscCode: 'MAIT0007', city: 'Ahmedabad', state: 'Gujarat' },
    { name: 'Vista', ifscCode: 'VIST0008', city: 'Kolkata', state: 'West Bengal' },
  ];

  for (const b of branches) {
    const existing = await prisma.branch.findUnique({ where: { ifscCode: b.ifscCode } });
    if (!existing) {
      await prisma.branch.create({ data: b });
      console.log(`Created branch: ${b.name}`);
    } else {
      console.log(`Branch already exists: ${b.name}`);
    }
  }
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
