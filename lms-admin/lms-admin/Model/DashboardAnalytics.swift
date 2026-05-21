import Foundation

// MARK: - Officer Dashboard Summary

public struct OfficerDashboardSummary: Codable {
    public var officerId: UUID
    
    public var assignedApplications: Int = 0
    public var pendingApplications: Int = 0
    public var approvedApplications: Int = 0
    public var rejectedApplications: Int = 0
    
    public var totalDisbursedAmount: Double = 0
    public var approvalRate: Double = 0
    
    public var tasksAssigned: Int = 0
    public var tasksPending: Int = 0
    public var tasksCompleted: Int = 0
    public var tasksOverdue: Int = 0
    
    public init(officerId: UUID) {
        self.officerId = officerId
    }
}

// MARK: - Portfolio Analytics Model

public struct PortfolioAnalytics: Codable, Identifiable {
    public let id: UUID
    public let branchId: String
    public let region: String
    
    public var totalApplications: Int
    public var approvedLoans: Int
    public var rejectedLoans: Int
    public var totalDisbursedAmount: Double
    public var totalRecoveredAmount: Double
    public var pendingCollections: Double
    
    public var npaRatio: Double // Non-Performing Assets ratio
    public var collectionEfficiency: Double // Percentage
    public var averageProcessingDays: Int
    
    public var calculatedDate: Date
    public var createdAt: Date
    
    public init(
        branchId: String,
        region: String,
        totalApplications: Int,
        approvedLoans: Int,
        rejectedLoans: Int,
        totalDisbursedAmount: Double,
        totalRecoveredAmount: Double,
        pendingCollections: Double
    ) {
        self.id = UUID()
        self.branchId = branchId
        self.region = region
        self.totalApplications = totalApplications
        self.approvedLoans = approvedLoans
        self.rejectedLoans = rejectedLoans
        self.totalDisbursedAmount = totalDisbursedAmount
        self.totalRecoveredAmount = totalRecoveredAmount
        self.pendingCollections = pendingCollections
        self.npaRatio = 0
        self.collectionEfficiency = 0
        self.averageProcessingDays = 0
        self.calculatedDate = Date()
        self.createdAt = Date()
    }
    
    public var approvalPercentage: Double {
        totalApplications > 0 ? Double(approvedLoans) / Double(totalApplications) * 100 : 0
    }
}

// MARK: - Audit Log Model

public struct AuditLog: Codable, Identifiable {
    public let id: UUID
    public let actorId: UUID
    public let actorRole: EmployeeRole
    
    public let action: String // "approved_application", "updated_kyc", etc.
    public let entityType: String // "application", "kyc", "sanction_letter"
    public let entityId: UUID
    
    public var changes: [String: String]? // What changed
    public var ipAddress: String?
    public var userAgent: String?
    
    public let timestamp: Date
    public var metadata: [String: String]?
    
    public init(
        actorId: UUID,
        actorRole: EmployeeRole,
        action: String,
        entityType: String,
        entityId: UUID
    ) {
        self.id = UUID()
        self.actorId = actorId
        self.actorRole = actorRole
        self.action = action
        self.entityType = entityType
        self.entityId = entityId
        self.timestamp = Date()
    }
}

// MARK: - Application Summary (for quick view in lists)

public struct ApplicationSummary: Codable, Identifiable {
    public let id: UUID
    public let borrowerId: UUID
    public let borrowerName: String
    public let loanType: String
    public let requestedAmount: Double
    public let status: String
    public let assignedOfficerId: UUID?
    public let assignedManagerId: UUID?
    public let submittedDate: Date
    public var lastUpdated: Date
    
    public init(
        id: UUID,
        borrowerId: UUID,
        borrowerName: String,
        loanType: String,
        requestedAmount: Double,
        status: String,
        assignedOfficerId: UUID?,
        assignedManagerId: UUID?,
        submittedDate: Date,
        lastUpdated: Date
    ) {
        self.id = id
        self.borrowerId = borrowerId
        self.borrowerName = borrowerName
        self.loanType = loanType
        self.requestedAmount = requestedAmount
        self.status = status
        self.assignedOfficerId = assignedOfficerId
        self.assignedManagerId = assignedManagerId
        self.submittedDate = submittedDate
        self.lastUpdated = lastUpdated
    }
}
