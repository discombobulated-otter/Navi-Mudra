import { Request, Response } from 'express';
import { adminService } from './admin.service';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { HTTP_CODES } from '../../constants/http-codes';
import { z } from 'zod';
import { validate } from '../../middlewares/validate.middleware';
import { prisma } from '../../config/prisma';
import { auditService } from '../audit/audit.service';

export const inviteEmployeeSchema = z.object({
  body: z.object({
    name: z.string().min(1, 'Name is required'),
    email: z.string().email('Invalid email address'),
    role: z.enum(['admin', 'manager', 'officer']),
    branch: z.string().optional(),
    ifscCode: z.string().optional(),
  }),
});

export const inviteBorrowerSchema = z.object({
  body: z.object({
    firstName: z.string().min(1, 'First name is required'),
    middleName: z.string().optional(),
    lastName: z.string().min(1, 'Last name is required'),
    email: z.string().email('Invalid email address'),
    phone: z.string().optional(),
    gender: z.string().optional(),
    dateOfBirth: z.string().optional(),
    educationQualification: z.string().optional(),
    nationality: z.string().optional(),
  }),
});

export const updateStatusSchema = z.object({
  body: z.object({
    status: z.enum(['active', 'suspended', 'deactivated']),
  }),
});

export const createBranchSchema = z.object({
  body: z.object({
    ifscCode: z.string().min(1, 'IFSC Code is required'),
    name: z.string().min(1, 'Branch Name is required'),
    city: z.string().optional().nullable(),
    state: z.string().optional().nullable(),
  }),
});

export const updateBranchSchema = z.object({
  body: z.object({
    ifscCode: z.string().optional(),
    name: z.string().optional(),
    city: z.string().optional().nullable(),
    state: z.string().optional().nullable(),
  }),
});

export class AdminController {
  createBranchSchema = createBranchSchema;
  updateBranchSchema = updateBranchSchema;

  createBranch = asyncHandler(async (req: Request, res: Response) => {
    const branch = await adminService.createBranch(req.body);
    auditService.log({
      action: 'branch_created',
      actorId: req.user!.userId,
      actorName: req.user!.name ?? 'Admin',
      actorRole: 'admin',
      entityType: 'branch',
      entityId: branch.id,
      entityRef: branch.ifscCode,
      details: `Branch created: ${branch.name} (${branch.ifscCode})`,
      req,
    });
    res.status(HTTP_CODES.CREATED).json(new ApiResponse(HTTP_CODES.CREATED, 'Branch created successfully', branch));
  });

  listBranches = asyncHandler(async (req: Request, res: Response) => {
    const branches = await adminService.listBranches();
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Branches retrieved successfully', branches));
  });

  updateBranch = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const branch = await adminService.updateBranch(id, req.body);
    auditService.log({
      action: 'branch_updated',
      actorId: req.user!.userId,
      actorName: req.user!.name ?? 'Admin',
      actorRole: 'admin',
      entityType: 'branch',
      entityId: branch.id,
      entityRef: branch.ifscCode,
      details: `Branch updated: ${branch.name} (${branch.ifscCode})`,
      req,
    });
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Branch updated successfully', branch));
  });

  deleteBranch = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    await adminService.deleteBranch(id);
    auditService.log({
      action: 'branch_deleted',
      actorId: req.user!.userId,
      actorName: req.user!.name ?? 'Admin',
      actorRole: 'admin',
      entityType: 'branch',
      entityId: id,
      entityRef: id.slice(0, 8).toUpperCase(),
      details: `Branch deleted (ID: ${id})`,
      req,
    });
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Branch deleted successfully', null));
  });

  createEmployee = asyncHandler(async (req: Request, res: Response) => {
    const data = await adminService.inviteEmployee(req.body);
    auditService.log({
      action: 'employee_invited',
      actorId: req.user!.userId,
      actorName: req.user!.name ?? 'Admin',
      actorRole: 'admin',
      entityType: 'user',
      entityRef: req.body.email,
      details: `${req.body.role} invited: ${req.body.name} (${req.body.email})`,
      req,
    });
    res.status(HTTP_CODES.CREATED).json(new ApiResponse(HTTP_CODES.CREATED, data.message, data.employee));
  });

  createBorrower = asyncHandler(async (req: Request, res: Response) => {
    const data = await adminService.inviteBorrower(req.body);
    res.status(HTTP_CODES.CREATED).json(new ApiResponse(HTTP_CODES.CREATED, data.message, data.borrower));
  });

  listBorrowers = asyncHandler(async (req: Request, res: Response) => {
    const borrowers = await adminService.listBorrowers();
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Borrowers retrieved', borrowers));
  });

  listEmployees = asyncHandler(async (req: Request, res: Response) => {
    const { role } = req.query;
    const employees = await adminService.getEmployees(role as string);
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Employees retrieved', employees));
  });

  updateEmployeeStatus = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const { status } = req.body;
    const employee = await adminService.setEmployeeStatus(id, status);

    // Also send email notification for suspend / reactivate
    if (status === 'suspended') {
      adminService.suspendEmployee(id, req.user!.userId).catch(() => {});
    } else if (status === 'active') {
      adminService.reactivateEmployee(id, req.user!.userId).catch(() => {});
    }

    auditService.log({
      action: status === 'suspended' ? 'user_suspended' : status === 'active' ? 'user_reactivated' : 'employee_status_changed',
      actorId: req.user!.userId,
      actorName: req.user!.name ?? 'Admin',
      actorRole: 'admin',
      entityType: 'user',
      entityId: id,
      entityRef: employee.name ?? id,
      details: `Employee status changed to: ${status}`,
      req,
    });
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Employee status updated', employee));
  });

  // ── Borrower status (suspend / reactivate) ─────────────────────────────────

  updateBorrowerStatus = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params; // borrowerProfileId
    const { status } = req.body;

    const validStatuses = ['active', 'suspended', 'deactivated'];
    if (!validStatuses.includes(status)) {
      res.status(HTTP_CODES.BAD_REQUEST).json(new ApiResponse(HTTP_CODES.BAD_REQUEST, 'Invalid status', null));
      return;
    }

    let result: { email: string; name: string };
    if (status === 'suspended') {
      result = await adminService.suspendBorrower(id);
    } else if (status === 'active') {
      result = await adminService.reactivateBorrower(id);
    } else {
      // deactivated — just update status
      const profile = await prisma.borrowerProfile.update({
        where: { id },
        data: { status: 'deactivated' },
        include: { user: true },
      });
      result = { email: profile.user.email, name: `${profile.firstName} ${profile.lastName}` };
    }

    auditService.log({
      action: status === 'suspended' ? 'user_suspended' : status === 'active' ? 'user_reactivated' : 'employee_status_changed',
      actorId: req.user!.userId,
      actorName: req.user!.name ?? 'Admin',
      actorRole: 'admin',
      entityType: 'user',
      entityId: id,
      entityRef: result.name,
      details: `Borrower status changed to: ${status}`,
      req,
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, `Borrower status updated to ${status}`, result));
  });

  // ── User search ────────────────────────────────────────────────────────────

  searchUsers = asyncHandler(async (req: Request, res: Response) => {
    const query = (req.query.q as string) ?? '';
    if (!query.trim()) {
      res.status(HTTP_CODES.BAD_REQUEST).json(new ApiResponse(HTTP_CODES.BAD_REQUEST, 'Search query required', null));
      return;
    }
    const results = await adminService.searchUsers(query);
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Search results', results));
  });

  // ── Permanently delete (anonymize) a user account ─────────────────────────

  deleteUser = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params; // userId
    const adminId = req.user!.userId;

    // Fetch user info for audit log before anonymizing
    const targetUser = await prisma.user.findUnique({
      where: { id },
      select: { id: true, email: true, name: true },
    });
    if (!targetUser) {
      res.status(HTTP_CODES.NOT_FOUND).json(new ApiResponse(HTTP_CODES.NOT_FOUND, 'User not found', null));
      return;
    }

    await adminService.anonymizeAndDeleteUser(id, adminId);

    auditService.log({
      action: 'user_deleted',
      actorId: adminId,
      actorName: req.user!.name ?? 'Admin',
      actorRole: 'admin',
      entityType: 'user',
      entityId: id,
      entityRef: targetUser.email,
      details: `User account permanently anonymized: ${targetUser.name ?? targetUser.email} (${targetUser.email}). PII removed; loan records retained.`,
      req,
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'User account permanently deleted', null));
  });

  // ── Bank-wide aggregate stats ──────────────────────────────────────────────
  getStats = asyncHandler(async (_req: Request, res: Response) => {
    const [
      totalApplications,
      totalBorrowers,
      totalBranches,
      employees,
      statusGroups,
      loanTypeGroups,
      disbursedAgg,
      activeLoansCount,
      npaLoansCount,
    ] = await Promise.all([
      prisma.loanApplication.count(),
      prisma.borrowerProfile.count({ where: { user: { isDeleted: false } } }),
      prisma.branch.count(),
      prisma.bankEmployee.findMany({ select: { role: true, status: true } }),
      prisma.loanApplication.groupBy({ by: ['status'], _count: { status: true } }),
      prisma.loanApplication.groupBy({ by: ['loanType'], _count: { loanType: true } }),
      prisma.loanApplication.aggregate({
        where: { status: { in: ['disbursed', 'active', 'closed'] } },
        _sum: { disbursedAmount: true },
      }),
      prisma.activeLoan.count({ where: { loanStatus: 'active' } }),
      prisma.activeLoan.count({ where: { loanStatus: 'npa' } }),
    ]);

    const totalEmployees = employees.filter((e) => e.role !== 'admin').length;

    const statusMap: Record<string, number> = {};
    for (const g of statusGroups) { statusMap[g.status] = g._count.status; }

    const loanTypeCounts = loanTypeGroups.map((g) => ({ loanType: g.loanType, count: g._count.loanType }));

    const totalActiveForRatio = activeLoansCount + npaLoansCount;
    const npaRatio = totalActiveForRatio > 0 ? (npaLoansCount / totalActiveForRatio) * 100 : 0;

    const stats = {
      totalApplications,
      totalBorrowers,
      totalEmployees,
      totalBranches,
      totalDisbursedAmount: disbursedAgg._sum.disbursedAmount ?? 0,
      activeLoans: activeLoansCount,
      npaRatio: Math.round(npaRatio * 10) / 10,
      pendingCount: statusMap['submitted'] ?? 0,
      approvedCount: (statusMap['approved'] ?? 0) + (statusMap['escalated'] ?? 0),
      rejectedCount: statusMap['rejected'] ?? 0,
      disbursedCount: statusMap['disbursed'] ?? 0,
      loanTypeCounts,
    };

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Stats retrieved', stats));
  });

  // ── List all loan products ─────────────────────────────────────────────────
  listLoanProducts = asyncHandler(async (_req: Request, res: Response) => {
    const products = await prisma.loanProduct.findMany({
      orderBy: { createdAt: 'asc' },
      include: {
        requiredDocuments: {
          orderBy: { createdAt: 'asc' },
        },
      },
    });
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Loan products retrieved', products));
  });

  // ── Update a loan product's configurable fields ────────────────────────────
  updateLoanProduct = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const {
      interestRate, processingFee, penaltyRate, minimumAmount, maximumAmount,
      minimumTenure, maximumTenure, minimumSalary, minimumCreditScore, maxDtiRatio, isActive,
    } = req.body;

    const product = await prisma.loanProduct.update({
      where: { id },
      data: {
        ...(interestRate !== undefined && { interestRate: Number(interestRate) }),
        ...(processingFee !== undefined && { processingFee: Number(processingFee) }),
        ...(penaltyRate !== undefined && { penaltyRate: Number(penaltyRate) }),
        ...(minimumAmount !== undefined && { minimumAmount: Number(minimumAmount) }),
        ...(maximumAmount !== undefined && { maximumAmount: Number(maximumAmount) }),
        ...(minimumTenure !== undefined && { minimumTenure: Number(minimumTenure) }),
        ...(maximumTenure !== undefined && { maximumTenure: Number(maximumTenure) }),
        ...(minimumSalary !== undefined && { minimumSalary: Number(minimumSalary) }),
        ...(minimumCreditScore !== undefined && { minimumCreditScore: Number(minimumCreditScore) }),
        ...(maxDtiRatio !== undefined && { maxDtiRatio: Number(maxDtiRatio) }),
        ...(isActive !== undefined && { isActive: Boolean(isActive) }),
      },
      select: {
        id: true, name: true, loanType: true, interestRate: true, processingFee: true,
        penaltyRate: true, minimumAmount: true, maximumAmount: true, minimumTenure: true,
        maximumTenure: true, minimumSalary: true, minimumCreditScore: true, maxDtiRatio: true, isActive: true, updatedAt: true,
      },
    });

    auditService.log({
      action: 'loan_config_updated',
      actorId: req.user!.userId,
      actorName: req.user!.name ?? 'Admin',
      actorRole: 'admin',
      entityType: 'loan_config',
      entityId: id,
      entityRef: product.name,
      details: `Loan product "${product.name}" config updated`,
      req,
    });
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Loan product updated', product));
  });
  // ── Document checklist management ──────────────────────────────────────────

  getProductDocuments = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const docs = await prisma.loanProductDocument.findMany({
      where: { loanProductId: id },
      orderBy: { createdAt: 'asc' },
    });
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Documents retrieved', docs));
  });

  addProductDocument = asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const { documentType, isMandatory } = req.body;

    if (!documentType || typeof documentType !== 'string' || !documentType.trim()) {
      res.status(HTTP_CODES.BAD_REQUEST).json(new ApiResponse(HTTP_CODES.BAD_REQUEST, 'documentType is required', null));
      return;
    }

    // Prevent exact duplicates on the same product
    const existing = await prisma.loanProductDocument.findFirst({
      where: { loanProductId: id, documentType: documentType.trim() },
    });
    if (existing) {
      res.status(HTTP_CODES.BAD_REQUEST).json(new ApiResponse(HTTP_CODES.BAD_REQUEST, 'Document type already exists for this product', null));
      return;
    }

    const doc = await prisma.loanProductDocument.create({
      data: {
        loanProductId: id,
        documentType: documentType.trim(),
        isMandatory: isMandatory !== false, // default true
      },
    });

    const product = await prisma.loanProduct.findUnique({ where: { id }, select: { name: true } });
    auditService.log({
      action: 'loan_config_updated',
      actorId: req.user!.userId,
      actorName: req.user!.name ?? 'Admin',
      actorRole: 'admin',
      entityType: 'loan_config',
      entityId: id,
      entityRef: product?.name ?? id,
      details: `Document "${doc.documentType}" added to ${product?.name ?? id} (mandatory: ${doc.isMandatory})`,
      req,
    });

    res.status(HTTP_CODES.CREATED).json(new ApiResponse(HTTP_CODES.CREATED, 'Document added', doc));
  });

  deleteProductDocument = asyncHandler(async (req: Request, res: Response) => {
    const { id, docId } = req.params;

    const doc = await prisma.loanProductDocument.findFirst({
      where: { id: docId, loanProductId: id },
    });
    if (!doc) {
      res.status(HTTP_CODES.NOT_FOUND).json(new ApiResponse(HTTP_CODES.NOT_FOUND, 'Document not found', null));
      return;
    }

    await prisma.loanProductDocument.delete({ where: { id: docId } });

    const product = await prisma.loanProduct.findUnique({ where: { id }, select: { name: true } });
    auditService.log({
      action: 'loan_config_updated',
      actorId: req.user!.userId,
      actorName: req.user!.name ?? 'Admin',
      actorRole: 'admin',
      entityType: 'loan_config',
      entityId: id,
      entityRef: product?.name ?? id,
      details: `Document "${doc.documentType}" removed from ${product?.name ?? id}`,
      req,
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Document removed', null));
  });

  // ── Seed per-type documents for existing products ──────────────────────────
  // Called once via POST /admin/loan-products/seed-documents
  seedProductDocuments = asyncHandler(async (req: Request, res: Response) => {
    const PER_TYPE_DOCS: Record<string, Array<{ documentType: string; isMandatory: boolean }>> = {
      personal: [],
      quick:    [],
      home: [
        { documentType: 'Property Documents',    isMandatory: true  },
        { documentType: 'Building Plan',         isMandatory: true  },
        { documentType: 'Encumbrance Certificate', isMandatory: true },
        { documentType: 'NOC Builder',           isMandatory: false },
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

    // Common docs every product must have
    const COMMON_DOCS = [
      { documentType: 'Income Proof',   isMandatory: true },
      { documentType: 'Bank Statement', isMandatory: true },
    ];

    const products = await prisma.loanProduct.findMany({ select: { id: true, loanType: true, name: true } });
    let seeded = 0;

    for (const product of products) {
      // Wipe existing auto-seeded generic docs and replace with correct ones
      await prisma.loanProductDocument.deleteMany({ where: { loanProductId: product.id } });

      const typeDocs = PER_TYPE_DOCS[product.loanType] ?? [];
      const allDocs = [...COMMON_DOCS, ...typeDocs];

      for (const doc of allDocs) {
        await prisma.loanProductDocument.create({
          data: { loanProductId: product.id, ...doc },
        });
      }
      seeded += allDocs.length;
    }

    auditService.log({
      action: 'loan_config_updated',
      actorId: req.user!.userId,
      actorName: req.user!.name ?? 'Admin',
      actorRole: 'admin',
      entityType: 'loan_config',
      entityId: 'bulk',
      entityRef: 'all-products',
      details: `Seeded ${seeded} document requirements across ${products.length} loan products`,
      req,
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, `Seeded ${seeded} documents across ${products.length} products`, { seeded, products: products.length }));
  });
}

export const adminController = new AdminController();
