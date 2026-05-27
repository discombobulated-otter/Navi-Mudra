import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

const branches = [
  { name: 'Magna', ifscCode: 'MAGNA0001', city: 'Mumbai', state: 'Maharashtra' },
  { name: 'Arena', ifscCode: 'ARENA0002', city: 'Delhi', state: 'Delhi' },
  { name: 'Flaoting', ifscCode: 'FLOAT0003', city: 'Bangalore', state: 'Karnataka' },
  { name: 'Enroute', ifscCode: 'ENROU0004', city: 'Hyderabad', state: 'Telangana' },
  { name: 'Fiesta', ifscCode: 'FIEST0005', city: 'Chennai', state: 'Tamil Nadu' },
  { name: 'Oasis', ifscCode: 'OASIS0006', city: 'Pune', state: 'Maharashtra' },
  { name: 'Maitri', ifscCode: 'MAITR0007', city: 'Kolkata', state: 'West Bengal' },
  { name: 'Vista', ifscCode: 'VISTA0008', city: 'Ahmedabad', state: 'Gujarat' },
];

async function main() {
  console.log('Deleting existing branches...');
  await prisma.branch.deleteMany({});
  
  console.log('Seeding new branches...');
  for (const branch of branches) {
    await prisma.branch.create({
      data: branch
    });
    console.log(`Created branch: ${branch.name}`);
  }
}

main()
  .catch(e => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
