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
        self.id = UUID()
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
        "\(firstName) \(lastName)"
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
