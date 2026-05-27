import { Request, Response } from 'express';
import { adminService } from './admin.service';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { HTTP_CODES } from '../../constants/http-codes';
import { z } from 'zod';
import { validate } from '../../middlewares/validate.middleware';

export const inviteEmployeeSchema = z.object({
  body: z.object({
    name: z.string().min(1, 'Name is required'),
    email: z.string().email('Invalid email address'),
    role: z.enum(['admin', 'manager', 'officer']),
    branch: z.string().optional(),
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

export class AdminController {
  createEmployee = asyncHandler(async (req: Request, res: Response) => {
    const data = await adminService.inviteEmployee(req.body);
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
    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Employee status updated', employee));
  });
}

export const adminController = new AdminController();
