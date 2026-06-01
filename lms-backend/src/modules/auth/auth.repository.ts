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

  /** Used during employee login to get the BankEmployee record alongside the user. */
  async findUserWithBankEmployee(email: string) {
    return prisma.user.findUnique({
      where: { email },
      include: { bankEmployee: true },
    });
  }

  async createBorrowerProfile(borrowerData: Prisma.BorrowerProfileCreateInput): Promise<BorrowerProfile> {
    return prisma.borrowerProfile.create({ data: borrowerData });
  }

  async findBankEmployeeByEmail(email: string): Promise<BankEmployee | null> {
    return prisma.bankEmployee.findUnique({ where: { email } });
  }

  async findBankEmployeeByUserId(userId: string): Promise<BankEmployee | null> {
    return prisma.bankEmployee.findUnique({ where: { userId } });
  }

  async updateUserPassword(userId: string, passwordHash: string): Promise<User> {
    return prisma.user.update({
      where: { id: userId },
      data: { password: passwordHash },
    });
  }

  /**
   * Updates the user's password AND clears the mustChangePassword flag on BankEmployee.
   * Called when an employee changes their temporary password.
   */
  async updateBankEmployeePassword(email: string, passwordHash: string): Promise<void> {
    await prisma.$transaction([
      prisma.user.update({
        where: { email },
        data: { password: passwordHash },
      }),
      prisma.bankEmployee.update({
        where: { email },
        data: { mustChangePassword: false },
      }),
    ]);
  }
}

export const authRepository = new AuthRepository();
