import { adminRepository } from './admin.repository';
import { authRepository } from '../auth/auth.repository';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import bcrypt from 'bcryptjs';
import { prisma } from '../../config/prisma';
import { sendEmployeeCredentials, sendBorrowerCredentials } from '../../services/email.service';

export class AdminService {
  async inviteEmployee(data: { name: string; email: string; role: string; branch?: string; ifscCode?: string }) {
    console.log('[DEBUG] inviteEmployee payload received:', data);
    // 1. Check if user already exists
    const existingUser = await authRepository.findUserByEmail(data.email);
    if (existingUser) {
      throw new ApiError(HTTP_CODES.CONFLICT, 'User with this email already exists');
    }

    if (data.ifscCode && data.ifscCode.trim().length > 0) {
      const branchExists = await prisma.branch.findUnique({
        where: { ifscCode: data.ifscCode },
      });
      if (!branchExists) {
        throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Invalid Branch/IFSC code. Please select a valid branch configured by your administrator.');
      }
    }

    // 2. Generate a random temporary password (e.g., 8 characters)
    const tempPassword = Math.random().toString(36).slice(-8) + Math.random().toString(36).slice(-2);
    const passwordHash = await bcrypt.hash(tempPassword, 10);

    // Generate employee code (e.g., MGR-523, LO-145)
    const prefix = data.role === 'manager' ? 'MGR' : data.role === 'officer' ? 'LO' : 'EMP';
    const randDigits = Math.floor(100 + Math.random() * 900);
    const employeeCode = `${prefix}-${randDigits}`;

    // 3. Create User + BankEmployee in a transaction
    const result = await prisma.$transaction(async (tx: any) => {
      const user = await tx.user.create({
        data: {
          email: data.email,
          password: passwordHash,
          name: data.name,
        },
      });

      const employee = await tx.bankEmployee.create({
        data: {
          userId: user.id,
          name: data.name,
          email: data.email,
          role: data.role,
          employeeCode,
          branch: data.branch,
          ifscCode: data.ifscCode,
          mustChangePassword: true,
          status: 'active',
        },
      });

      return { user, employee };
    });

    // 4. Send the credentials via email
    try {
      await sendEmployeeCredentials(data.email, data.role, tempPassword);
    } catch (error) {
      console.error('Failed to send employee credentials email:', error);
      // We don't throw here because the user is already created successfully.
      // In a robust system, we might queue this or retry.
    }

    // We also log it for the admin as a fallback
    console.log(`\n========================================`);
    console.log(`NEW EMPLOYEE CREATED:`);
    console.log(`Email: ${data.email}`);
    console.log(`Temporary Password: ${tempPassword}`);
    console.log(`========================================\n`);

    return {
      message: 'Employee invited successfully',
      employee: result.employee,
    };
  }


  async getEmployees(roleFilter?: string) {
    return adminRepository.getEmployees(roleFilter);
  }

  async setEmployeeStatus(id: string, status: string) {
    const validStatuses = ['active', 'suspended', 'deactivated'];
    if (!validStatuses.includes(status)) {
      throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Invalid status');
    }

    return adminRepository.updateEmployeeStatus(id, status);
  }

  async listBorrowers() {
    return prisma.borrowerProfile.findMany({
      include: { user: true },
      orderBy: { createdAt: 'desc' },
    });
  }

  async inviteBorrower(data: {
    firstName: string;
    middleName?: string;
    lastName: string;
    email: string;
    phone?: string;
    gender?: string;
    dateOfBirth?: string;
    educationQualification?: string;
    nationality?: string;
  }) {
    // 1. Check if user already exists
    const existingUser = await authRepository.findUserByEmail(data.email);
    if (existingUser) {
      throw new ApiError(HTTP_CODES.CONFLICT, 'User with this email already exists');
    }

    // 2. Generate a random temporary password
    const tempPassword = Math.random().toString(36).slice(-8) + Math.random().toString(36).slice(-2);
    const passwordHash = await bcrypt.hash(tempPassword, 10);

    const fullName = `${data.firstName}${data.middleName ? ' ' + data.middleName : ''} ${data.lastName}`.trim();

    // 3. Create User + BorrowerProfile in a transaction
    const result = await prisma.$transaction(async (tx: any) => {
      const user = await tx.user.create({
        data: {
          email: data.email,
          password: passwordHash,
          name: fullName,
        },
      });

      const borrowerProfile = await tx.borrowerProfile.create({
        data: {
          userId: user.id,
          firstName: data.firstName,
          middleName: data.middleName,
          lastName: data.lastName,
          phone: data.phone,
          gender: data.gender,
          dateOfBirth: data.dateOfBirth ? new Date(data.dateOfBirth) : null,
          educationQualification: data.educationQualification,
          nationality: data.nationality,
        },
      });

      return { user, borrowerProfile };
    });

    // 4. Send credentials via email
    try {
      await sendBorrowerCredentials(data.email, fullName, tempPassword);
    } catch (error) {
      console.error('Failed to send borrower credentials email:', error);
    }

    console.log(`\n========================================`);
    console.log(`NEW BORROWER CREATED:`);
    console.log(`Email: ${data.email}`);
    console.log(`Temporary Password: ${tempPassword}`);
    console.log(`========================================\n`);

    return {
      message: 'Borrower account created and credentials sent',
      borrower: result.borrowerProfile,
    };
  }

  async createBranch(data: { name: string; ifscCode: string; city?: string | null; state?: string | null }) {
    const existing = await prisma.branch.findUnique({
      where: { ifscCode: data.ifscCode },
    });
    if (existing) {
      throw new ApiError(HTTP_CODES.CONFLICT, 'Branch with this IFSC code already exists');
    }
    return prisma.branch.create({ data });
  }

  async listBranches() {
    return prisma.branch.findMany({
      orderBy: { name: 'asc' },
    });
  }

  async updateBranch(id: string, data: Partial<{ name: string; ifscCode: string; city?: string | null; state?: string | null }>) {
    if (data.ifscCode) {
      const existing = await prisma.branch.findFirst({
        where: { ifscCode: data.ifscCode, NOT: { id } },
      });
      if (existing) {
        throw new ApiError(HTTP_CODES.CONFLICT, 'Branch with this IFSC code already exists');
      }
    }
    return prisma.branch.update({
      where: { id },
      data,
    });
  }

  async deleteBranch(id: string) {
    return prisma.branch.delete({
      where: { id },
    });
  }
}

export const adminService = new AdminService();
