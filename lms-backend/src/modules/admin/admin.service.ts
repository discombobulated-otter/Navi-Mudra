import { adminRepository } from './admin.repository';
import { authRepository } from '../auth/auth.repository';
import { ApiError } from '../../utils/ApiError';
import { HTTP_CODES } from '../../constants/http-codes';
import bcrypt from 'bcryptjs';
import { prisma } from '../../config/prisma';
import {
  sendEmployeeCredentials,
  sendBorrowerCredentials,
  sendAccountSuspensionEmail,
  sendAccountReactivationEmail,
} from '../../services/email.service';

export class AdminService {
  async inviteEmployee(data: { name: string; email: string; role: string; branch?: string; ifscCode?: string }) {
    console.log('[DEBUG] inviteEmployee payload received:', data);
    const existingUser = await authRepository.findUserByEmail(data.email);
    if (existingUser) {
      throw new ApiError(HTTP_CODES.CONFLICT, 'User with this email already exists');
    }

    if (data.ifscCode && data.ifscCode.trim().length > 0) {
      const branchExists = await prisma.branch.findUnique({ where: { ifscCode: data.ifscCode } });
      if (!branchExists) {
        throw new ApiError(HTTP_CODES.BAD_REQUEST, 'Invalid Branch/IFSC code.');
      }
    }

    const tempPassword = Math.random().toString(36).slice(-8) + Math.random().toString(36).slice(-2);
    const passwordHash = await bcrypt.hash(tempPassword, 10);
    const prefix = data.role === 'manager' ? 'MGR' : data.role === 'officer' ? 'LO' : 'EMP';
    const randDigits = Math.floor(100 + Math.random() * 900);
    const employeeCode = `${prefix}-${randDigits}`;

    const result = await prisma.$transaction(async (tx: any) => {
      const user = await tx.user.create({
        data: { email: data.email, password: passwordHash, name: data.name },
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

    try {
      await sendEmployeeCredentials(data.email, data.role, tempPassword);
    } catch (error) {
      console.error('Failed to send employee credentials email:', error);
    }

    console.log(`\n========================================`);
    console.log(`NEW EMPLOYEE CREATED: ${data.email} / ${tempPassword}`);
    console.log(`========================================\n`);

    return { message: 'Employee invited successfully', employee: result.employee };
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

  // ── Account Lifecycle ──────────────────────────────────────────────────────

  /** Suspend a bank employee and send email notification. */
  async suspendEmployee(id: string, adminId: string) {
    const employee = await prisma.bankEmployee.findUnique({ where: { id } });
    if (!employee) throw new ApiError(HTTP_CODES.NOT_FOUND, 'Employee not found');
    if (employee.role === 'admin') throw new ApiError(HTTP_CODES.FORBIDDEN, 'Cannot suspend another admin');

    await prisma.bankEmployee.update({ where: { id }, data: { status: 'suspended' } });

    try { await sendAccountSuspensionEmail(employee.email, employee.name); }
    catch (err) { console.error('Suspension email failed:', err); }

    return { email: employee.email, name: employee.name };
  }

  /** Reactivate a bank employee and send email notification. */
  async reactivateEmployee(id: string, adminId: string) {
    const employee = await prisma.bankEmployee.findUnique({ where: { id } });
    if (!employee) throw new ApiError(HTTP_CODES.NOT_FOUND, 'Employee not found');

    await prisma.bankEmployee.update({ where: { id }, data: { status: 'active' } });

    try { await sendAccountReactivationEmail(employee.email, employee.name); }
    catch (err) { console.error('Reactivation email failed:', err); }

    return { email: employee.email, name: employee.name };
  }

  /** Suspend a borrower: update status and force logout all sessions. */
  async suspendBorrower(borrowerProfileId: string, adminId?: string, adminName?: string) {
    const profile = await prisma.borrowerProfile.findUnique({
      where: { id: borrowerProfileId },
      include: { user: true },
    });
    if (!profile) throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower not found');

    await prisma.$transaction([
      prisma.borrowerProfile.update({ where: { id: borrowerProfileId }, data: { status: 'suspended' } }),
      prisma.borrowerSession.updateMany({
        where: { borrowerId: borrowerProfileId },
        data: { isLoggedIn: false, sessionToken: null },
      }),
    ]);

    const name = `${profile.firstName} ${profile.lastName}`;
    try { await sendAccountSuspensionEmail(profile.user.email, name); }
    catch (err) { console.error('Suspension email failed:', err); }

    return { email: profile.user.email, name };
  }

  /** Reactivate a borrower account. */
  async reactivateBorrower(borrowerProfileId: string, adminId?: string, adminName?: string) {
    const profile = await prisma.borrowerProfile.findUnique({
      where: { id: borrowerProfileId },
      include: { user: true },
    });
    if (!profile) throw new ApiError(HTTP_CODES.NOT_FOUND, 'Borrower not found');

    await prisma.borrowerProfile.update({ where: { id: borrowerProfileId }, data: { status: 'active' } });

    const name = `${profile.firstName} ${profile.lastName}`;
    try { await sendAccountReactivationEmail(profile.user.email, name); }
    catch (err) { console.error('Reactivation email failed:', err); }

    return { email: profile.user.email, name };
  }

  /** Unified user search (employees + borrowers). */
  async searchUsers(query: string) {
    const q = query.trim();
    const [employees, borrowers] = await Promise.all([
      prisma.bankEmployee.findMany({
        where: {
          OR: [
            { name: { contains: q, mode: 'insensitive' } },
            { email: { contains: q, mode: 'insensitive' } },
          ],
        },
        include: { user: true },
        take: 20,
      }),
      prisma.borrowerProfile.findMany({
        where: {
          user: { isDeleted: false },
          OR: [
            { firstName: { contains: q, mode: 'insensitive' } },
            { lastName: { contains: q, mode: 'insensitive' } },
            { user: { email: { contains: q, mode: 'insensitive' } } },
          ],
        },
        include: { user: true },
        take: 20,
      }),
    ]);
    return { employees, borrowers };
  }

  /**
   * Permanently anonymize a user account.
   * Removes all PII but RETAINS all loan / EMI / sanction records for regulatory compliance.
   */
  async anonymizeAndDeleteUser(userId: string, adminId: string, adminName?: string, req?: any): Promise<void> {
    const user = await prisma.user.findUnique({
      where: { id: userId },
      include: { bankEmployee: true, borrowerProfile: true },
    });
    if (!user) throw new ApiError(HTTP_CODES.NOT_FOUND, 'User not found');
    if (user.id === adminId) throw new ApiError(HTTP_CODES.FORBIDDEN, 'Cannot delete your own account');
    if (user.bankEmployee?.role === 'admin') {
      throw new ApiError(HTTP_CODES.FORBIDDEN, 'Cannot delete an admin account');
    }

    // Block if active loans exist
    if (user.borrowerProfile) {
      const activeLoans = await prisma.activeLoan.count({
        where: { borrowerId: user.borrowerProfile.id, loanStatus: 'active' },
      });
      if (activeLoans > 0) {
        throw new ApiError(
          HTTP_CODES.CONFLICT,
          'Cannot delete account: borrower has active outstanding loans. Close all loans first.'
        );
      }
    }

    const anonymousEmail = `deleted_${user.id}@deleted.lms`;
    const anonymousPassword = await bcrypt.hash(Math.random().toString(36), 10);
    const originalEmail = user.email;

    await prisma.$transaction(async (tx: any) => {
      // 1. Anonymize User record
      await tx.user.update({
        where: { id: userId },
        data: {
          email: anonymousEmail,
          name: '[Deleted User]',
          password: anonymousPassword,
          isDeleted: true,
          deletedAt: new Date(),
          fcmToken: null,
        },
      });

      // 2. Anonymize BorrowerProfile PII — row is kept so loan FK resolves
      if (user.borrowerProfile) {
        await tx.borrowerProfile.update({
          where: { id: user.borrowerProfile.id },
          data: {
            firstName: '[Deleted]',
            middleName: null,
            lastName: '[User]',
            phone: null,
            dateOfBirth: null,
            gender: null,
            educationQualification: null,
            nationality: null,
            ifscCode: null,
            status: 'deactivated',
          },
        });

        // 3. Hard delete KYC (identity documents — not required for loan audit)
        const kycProfile = await tx.kYCProfile.findUnique({ where: { borrowerId: user.borrowerProfile.id } });
        if (kycProfile) {
          await tx.kYCDocument.deleteMany({ where: { kycProfileId: kycProfile.id } });
          await tx.kYCProfile.delete({ where: { id: kycProfile.id } });
        }

        // 4. Hard delete sessions
        await tx.borrowerSession.deleteMany({ where: { borrowerId: user.borrowerProfile.id } });
      }

      // 5. Hard delete bank employee record (non-admin only — guarded above)
      if (user.bankEmployee) {
        await tx.bankEmployee.delete({ where: { id: user.bankEmployee.id } });
      }

      // 6. Delete notifications and support tickets
      await tx.notification.deleteMany({ where: { recipientId: userId } });
      await tx.supportTicket.deleteMany({ where: { userId } });

      // NOTE: LoanApplication, ActiveLoan, EMIEntry, SanctionLetter rows are NOT touched.
      // They remain linked to the (now-anonymized) BorrowerProfile for regulatory records.
    });

    console.log(`[ADMIN] User anonymized: ${originalEmail} (ID: ${userId}) by admin ${adminId}`);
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
    const existingUser = await authRepository.findUserByEmail(data.email);
    if (existingUser) {
      throw new ApiError(HTTP_CODES.CONFLICT, 'User with this email already exists');
    }

    const tempPassword = Math.random().toString(36).slice(-8) + Math.random().toString(36).slice(-2);
    const passwordHash = await bcrypt.hash(tempPassword, 10);
    const fullName = `${data.firstName}${data.middleName ? ' ' + data.middleName : ''} ${data.lastName}`.trim();

    const result = await prisma.$transaction(async (tx: any) => {
      const user = await tx.user.create({
        data: { email: data.email, password: passwordHash, name: fullName },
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

    try {
      await sendBorrowerCredentials(data.email, fullName, tempPassword);
    } catch (error) {
      console.error('Failed to send borrower credentials email:', error);
    }

    console.log(`\n========================================`);
    console.log(`NEW BORROWER CREATED: ${data.email} / ${tempPassword}`);
    console.log(`========================================\n`);

    return { message: 'Borrower account created and credentials sent', borrower: result.borrowerProfile };
  }

  async createBranch(data: { name: string; ifscCode: string; city?: string | null; state?: string | null }) {
    const existing = await prisma.branch.findUnique({ where: { ifscCode: data.ifscCode } });
    if (existing) throw new ApiError(HTTP_CODES.CONFLICT, 'Branch with this IFSC code already exists');
    return prisma.branch.create({ data });
  }

  async listBranches() {
    return prisma.branch.findMany({ orderBy: { name: 'asc' } });
  }

  async updateBranch(id: string, data: Partial<{ name: string; ifscCode: string; city?: string | null; state?: string | null }>) {
    if (data.ifscCode) {
      const existing = await prisma.branch.findFirst({ where: { ifscCode: data.ifscCode, NOT: { id } } });
      if (existing) throw new ApiError(HTTP_CODES.CONFLICT, 'Branch with this IFSC code already exists');
    }
    return prisma.branch.update({ where: { id }, data });
  }

  async deleteBranch(id: string) {
    return prisma.branch.delete({ where: { id } });
  }
}

export const adminService = new AdminService();
