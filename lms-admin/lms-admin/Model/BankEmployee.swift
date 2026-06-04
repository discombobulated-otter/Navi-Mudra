import Foundation

// MARK: - Bank Employee Model

public struct BankEmployee: Codable, Identifiable {
    public let id: UUID
    public let userId: UUID
    public let employeeCode: String
    
    public var firstName: String
    public var lastName: String
    public var email: String
    public var phoneNumber: String
    
    public var branchName: String
    public var branchId: String
    public var region: String
    
    public var role: EmployeeRole
    public var managerId: UUID? // For officers under managers
    public var status: EmployeeStatus = .active
    
    // Performance metrics
    public var totalDisbursement: Double = 0
    public var totalCollection: Double = 0
    public var approvalRate: Double = 0 // Percentage
    public var handledApplications: Int = 0
    
    public var createdAt: Date
    public var updatedAt: Date
    
    public init(
        id: UUID? = nil,
        userId: UUID,
        employeeCode: String,
        firstName: String,
        lastName: String,
        email: String,
        phoneNumber: String,
        branchName: String,
        branchId: String,
        region: String,
        role: EmployeeRole
    ) {
        self.id = id ?? UUID()
        self.userId = userId
        self.employeeCode = employeeCode
        self.firstName = firstName
        self.lastName = lastName
        self.email = email
        self.phoneNumber = phoneNumber
        self.branchName = branchName
        self.branchId = branchId
        self.region = region
        self.role = role
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    public var fullName: String {
        let trimmedLast = lastName.trimmingCharacters(in: .whitespaces)
        return trimmedLast.isEmpty ? firstName : "\(firstName) \(trimmedLast)"
    }
}

// MARK: - Permission Model

public struct Permission: Codable, Identifiable {
    public let id: UUID
    public let name: String
    public let module: String // "kyc", "loan_review", "reports", etc.
    public let action: PermissionAction
    public let description: String
    
    public init(
        name: String,
        module: String,
        action: PermissionAction,
        description: String
    ) {
        self.id = UUID()
        self.name = name
        self.module = module
        self.action = action
        self.description = description
    }
}

public struct EmployeePermission: Codable, Identifiable {
    public let id: UUID
    public let employeeId: UUID
    public let permissionId: UUID
    public let assignedAt: Date
    
    public init(employeeId: UUID, permissionId: UUID) {
        self.id = UUID()
        self.employeeId = employeeId
        self.permissionId = permissionId
        self.assignedAt = Date()
    }
}

// MARK: - Bank Employee Session
// Extracted from BankDataStore.swift

public struct BankEmployeeSession: Codable, Identifiable {
    public let id: UUID
    public let employeeId: UUID
    
    // Employee info
    public var employee: BankEmployee
    
    // Session metadata
    public var deviceId: String?
    public var sessionToken: String?
    public var isLoggedIn: Bool = false
    
    public var createdAt: Date
    public var lastActivityAt: Date
    public var expiresAt: Date
    
    // Assigned applications
    public var assignedApplicationIds: [UUID] = []
    public var taskIds: [UUID] = []
    
    // Dashboard data
    public var assignedApplications: [ApplicationSummary] = []
    public var recentComments: [OfficerComment] = []
    
    public init(employee: BankEmployee) {
        self.id = UUID()
        self.employeeId = employee.id
        self.employee = employee
        self.createdAt = Date()
        self.lastActivityAt = Date()
        self.expiresAt = Calendar.current.date(byAdding: .hour, value: 8, to: Date()) ?? Date()
    }
    
    public var isSessionExpired: Bool {
        expiresAt < Date()
    }
    
    public mutating func updateActivity() {
        self.lastActivityAt = Date()
    }
}

// MARK: - Shared Models for Admin View/Configuration

public enum LoanType: String, Codable, CaseIterable {
    case personal
    case home
    case vehicle
    case business
    case education
    case gold
    case insurance
    case taxation
    case quick
    case government
}

public enum FormFieldType: String, Codable {
    case text
    case number
    case select
    case date
    case checkbox
    case textarea
    case document
}

public struct BorrowerProfile: Codable, Identifiable {
    public let id: UUID
    public let userId: UUID          // FK → users.id

    public var firstName: String
    public var lastName: String

    public var gender: String?
    public var dateOfBirth: Date?

    public var panNumber: String?    // unique
    public var aadharNumber: String? // unique

    public var occupation: String?
    public var companyName: String?

    public var monthlyIncome: Double?
    public var yearlyIncome: Double?
    public var existingDebts: Double?
    public var creditScore: Int?

    public var permanentAddressLine1: String?
    public var permanentAddressLine2: String?
    public var permanentCity: String?
    public var permanentState: String?
    public var permanentPincode: String?
    public var permanentCountry: String?

    public var currentAddressLine1: String?
    public var currentAddressLine2: String?
    public var currentCity: String?
    public var currentState: String?
    public var currentPincode: String?
    public var currentCountry: String?

    public var guardianName: String?
    public var guardianRelation: String?
    public var maritalStatus: String?
    public var educationQualification: String?
    public var nationality: String?
    public var ifscCode: String?

    public var assignedLoanOfficerId: UUID? // FK → bank_employees.id (set by bank)

    public var userPhotoUrl: String?
    public var digitalSignatureUrl: String?

    public var createdAt: Date
    public var updatedAt: Date

    public var fullName: String { "\(firstName) \(lastName)" }

    public init(userId: UUID, firstName: String, lastName: String) {
        self.id = UUID()
        self.userId = userId
        self.firstName = firstName
        self.lastName = lastName
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

public struct LoanProduct: Codable, Identifiable {
    public let id: UUID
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
    public var maxDtiRatio: Double

    public var featuresJson: String? // JSON blob
    public var isActive: Bool

    public let createdAt: Date
    public var updatedAt: Date
    public var closureDate: Date?
    public var isClosed: Bool

    public var configuredById: UUID? = nil

    // Nested for convenience after fetch
    public var formTemplate: LoanFormTemplate?
    public var requiredDocuments: [LoanProductDocument] = []
}

public struct LoanProductDocument: Codable, Identifiable {
    public let id: UUID
    public let loanProductId: UUID   // FK → loan_products.id
    public let documentType: String
    public let isMandatory: Bool
    public let createdAt: Date
}

public struct LoanFormTemplate: Codable, Identifiable {
    public let id: UUID
    public let loanProductId: UUID   // FK → loan_products.id — unique
    public let title: String
    public let loanType: LoanType
    public var pages: [LoanFormPage] = []
    public let createdAt: Date
    public let updatedAt: Date
}

public struct LoanFormPage: Codable, Identifiable {
    public let id: UUID
    public let templateId: UUID      // FK → loan_form_templates.id
    public let title: String
    public let description: String?
    public let pageNumber: Int
    public var fields: [LoanFormField] = []
    public let createdAt: Date
}

public struct LoanFormField: Codable, Identifiable {
    public let id: UUID
    public let pageId: UUID          // FK → loan_form_pages.id
    public let label: String
    public let fieldKey: String
    public let fieldType: FormFieldType
    public let isRequired: Bool
    public let placeholder: String?
    public let optionsJson: String?  // JSON array string
    public let defaultValue: String?
    public let helpText: String?
    public let fieldOrder: Int
    public let createdAt: Date

    /// Convenience decoder for select options
    public var options: [String]? {
        guard let json = optionsJson,
              let data = json.data(using: .utf8),
              let arr = try? JSONDecoder().decode([String].self, from: data) else { return nil }
        return arr
    }
}
