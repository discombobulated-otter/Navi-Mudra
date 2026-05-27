import { Prisma, User, BankEmployee } from '@prisma/client';
import { prisma } from '../../config/prisma';

export class AdminRepository {
  async getEmployees(roleFilter?: string): Promise<(BankEmployee & { user: User })[]> {
    const where = roleFilter ? { role: roleFilter } : {};
    // Only return employees, not borrowers. We can filter borrowers later if needed.
    return prisma.bankEmployee.findMany({
      where,
      include: {
        user: true,
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  async updateEmployeeStatus(id: string, status: string): Promise<BankEmployee> {
    return prisma.bankEmployee.update({
      where: { id },
      data: { status },
    });
  }
}

export const adminRepository = new AdminRepository();
