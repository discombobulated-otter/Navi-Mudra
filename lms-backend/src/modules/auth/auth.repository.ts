import { Prisma, User, BorrowerProfile, BankEmployee } from '@prisma/client';
import { prisma } from '../../config/prisma';

export class AuthRepository {
  async createUser(data: Prisma.UserCreateInput): Promise<User> {
    return prisma.user.create({ data });
  }

  async findUserByEmail(email: string): Promise<User | null> {
    return prisma.user.findUnique({ where: { email } });
  }

  async findUserById(id: string): Promise<User | null> {
    return prisma.user.findUnique({ where: { id } });
  }

  async findUserWithBorrowerProfile(email: string) {
    return prisma.user.findUnique({
      where: { email },
      include: {
        borrowerProfile: {
          include: {
            kycProfile: true,
          },
        },
      },
    });
  }

  async createBorrowerProfile(borrowerData: Prisma.BorrowerProfileCreateInput): Promise<BorrowerProfile> {
    return prisma.borrowerProfile.create({ data: borrowerData });
  }

  async findBankEmployeeByEmail(email: string): Promise<BankEmployee | null> {
    return prisma.bankEmployee.findUnique({ where: { email } });
  }

  async updateUserPassword(userId: string, passwordHash: string): Promise<User> {
    return prisma.user.update({
      where: { id: userId },
      data: { password: passwordHash },
    });
  }
}

export const authRepository = new AuthRepository();
