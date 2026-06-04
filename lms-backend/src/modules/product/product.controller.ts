import { Request, Response } from 'express';
import { prisma } from '../../config/prisma';
import { asyncHandler } from '../../utils/asyncHandler';
import { ApiResponse } from '../../utils/ApiResponse';
import { HTTP_CODES } from '../../constants/http-codes';
import { LoanType, FormFieldType } from '@prisma/client';

export class ProductController {
  getProducts = asyncHandler(async (req: Request, res: Response) => {
    let count = await prisma.loanProduct.count();
    if (count === 0) {
      await this.seedProducts();
    }

    const products = await prisma.loanProduct.findMany({
      where: { isActive: true },
      include: {
        requiredDocuments: true,
        formTemplate: {
          include: {
            pages: {
              include: {
                fields: true,
              },
            },
          },
        },
      },
    });

    res.status(HTTP_CODES.OK).json(new ApiResponse(HTTP_CODES.OK, 'Products retrieved successfully', products));
  });

  private async seedProducts() {
    const loanTypes: LoanType[] = [
      'personal', 'home', 'vehicle', 'business', 'education', 
      'gold', 'insurance', 'taxation', 'quick', 'government'
    ];

    for (let idx = 0; idx < loanTypes.length; idx++) {
      const type = loanTypes[idx];
      const name = `${type.charAt(0).toUpperCase() + type.slice(1)} Capital`;
      const description = `Flexible, fast approval ${type} loan to suit your needs.`;
      const minAmount = 10000.0 * (idx + 1);
      const maxAmount = 100000.0 * (idx + 1);
      const minTenure = 6;
      const maxTenure = 60;
      const rate = 8.5 + idx * 0.5;
      const fee = 500.0 * (idx + 1);
      const penalty = 2.0;
      const minSalary = 15000.0 + idx * 2000.0;
      const minCredit = 650;

      await prisma.$transaction(async (tx: any) => {
        const product = await tx.loanProduct.create({
          data: {
            name,
            loanType: type,
            description,
            minimumAmount: minAmount,
            maximumAmount: maxAmount,
            minimumTenure: minTenure,
            maximumTenure: maxTenure,
            interestRate: rate,
            processingFee: fee,
            penaltyRate: penalty,
            minimumSalary: minSalary,
            minimumCreditScore: minCredit,
            maxDtiRatio: 50.0,
            isActive: true,
            isClosed: false,
          },
        });

        // Add default required documents
        const documentTypes = ['Identity Proof', 'Income Proof', 'Bank Statement'];
        for (const docType of documentTypes) {
          await tx.loanProductDocument.create({
            data: {
              loanProductId: product.id,
              documentType: docType,
              isMandatory: true,
            },
          });
        }

        // Add form template
        const template = await tx.loanFormTemplate.create({
          data: {
            loanProductId: product.id,
            title: `${type.charAt(0).toUpperCase() + type.slice(1)} Loan Application Form`,
            loanType: type,
          },
        });

        // Add form page
        const page = await tx.loanFormPage.create({
          data: {
            templateId: template.id,
            title: 'Financial Details',
            description: 'Tell us about your financials',
            pageNumber: 1,
          },
        });

        // Add form fields
        await tx.loanFormField.create({
          data: {
            pageId: page.id,
            label: 'Monthly Income',
            fieldKey: 'monthly_income',
            fieldType: 'number' as FormFieldType,
            isRequired: true,
            placeholder: 'Enter monthly income in INR',
            helpText: 'Net take-home income per month',
            fieldOrder: 1,
          },
        });

        await tx.loanFormField.create({
          data: {
            pageId: page.id,
            label: 'Purpose of Loan',
            fieldKey: 'purpose',
            fieldType: 'textarea' as FormFieldType,
            isRequired: true,
            placeholder: 'Why do you need this loan?',
            fieldOrder: 2,
          },
        });
      });
    }
  }
}

export const productController = new ProductController();
