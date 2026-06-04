import Foundation

// MARK: - Loan Product  (Read-only — defined by bank admins)
// Matches: loan_products table
// Borrower reads this to browse and select a product; never writes.

public struct LoanProduct: Codable, Identifiable, Equatable {
    public let id: String
    public var name: String
    public let loanType: LoanType
    public var description: String

    public var minimumAmount: Double
    public var maximumAmount: Double
    public var minimumTenure: Int    // months
    public var maximumTenure: Int    // months
    public var interestRate: Double  // annual %
    public var processingFee: Double // flat or %
    public var penaltyRate: Double

    public var minimumSalary: Double
    public var minimumCreditScore: Int
    public var maxDtiRatio: Double?

    public var featuresJson: String? // JSON blob — parse client-side as needed
    public var isActive: Bool

    public let createdAt: Date?
    public var updatedAt: Date?
    public var closureDate: Date?
    public var isClosed: Bool

    public var configuredById: String? = nil

    // Nested for convenience after fetch — not stored in this table
    public var formTemplate: LoanFormTemplate?
    public var requiredDocuments: [LoanProductDocument] = []

    public static func == (lhs: LoanProduct, rhs: LoanProduct) -> Bool {
        return lhs.id == rhs.id
    }
}

public struct LoanProductDocument: Codable, Identifiable {
    public let id: String
    public let loanProductId: String   // FK → loan_products.id
    public let documentType: String
    public let isMandatory: Bool
    public let createdAt: Date?
}

// MARK: - Loan Form Template  (Read-only — defined by bank admins)
// Matches: loan_form_templates table
// Borrower reads to render the dynamic application form.

public struct LoanFormTemplate: Codable, Identifiable {
    public let id: String
    public let loanProductId: String   // FK → loan_products.id — unique
    public let title: String
    public let loanType: LoanType
    public var pages: [LoanFormPage] = []
    public let createdAt: Date?
    public let updatedAt: Date?
}

public struct LoanFormPage: Codable, Identifiable {
    public let id: String
    public let templateId: String      // FK → loan_form_templates.id
    public let title: String
    public let description: String?
    public let pageNumber: Int
    public var fields: [LoanFormField] = []
    public let createdAt: Date?
}

public struct LoanFormField: Codable, Identifiable {
    public let id: String
    public let pageId: String          // FK → loan_form_pages.id
    public let label: String
    public let fieldKey: String
    public let fieldType: FormFieldType
    public let isRequired: Bool
    public let placeholder: String?
    public let optionsJson: String?  // JSON array string for `select` fields
    public let defaultValue: String?
    public let helpText: String?
    public let fieldOrder: Int
    public let createdAt: Date?

    /// Convenience decoder for select options
    public var options: [String]? {
        guard let json = optionsJson,
              let data = json.data(using: .utf8),
              let arr = try? JSONDecoder().decode([String].self, from: data) else { return nil }
        return arr
    }
}
