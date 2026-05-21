import Foundation

// MARK: - Enums for Bank Operations

enum EmployeeRole: String, Codable, CaseIterable {
	case officer
	case manager
	case admin
//	case superAdmin = "super_admin"
}

enum EmployeeStatus: String, Codable {
	case active
	case inactive // Offline
	case banned
}

enum ReviewStatus: String, Codable {
	case approved
	case rejected
	case sendToManager = "send_to_manager"
	case sendBackToOfficer = "send_back_to_officer"
}

enum KYCVerificationStatus: String, Codable {
	case pending
	case approved
	case rejected
	case resubmissionRequired
}

enum RiskLevel: String, Codable {
	case low
	case medium
	case high
	case veryHigh = "very_high"
}

enum SanctionLetterStatus: String, Codable {
	case generated
	case sent
	case accepted
	case rejected
	case expired
}

enum PermissionAction: String, Codable {
	case view
	case create
	case edit
	case approve
	case reject
	case delete
}

// MARK: - Bank Employee Model

struct BankEmployee: Codable, Identifiable {
	let id: UUID
	let userId: UUID
	let employeeCode: String
	
	var firstName: String
	var lastName: String
	var email: String
	var phoneNumber: String
	
	var branchName: String
	var branchId: String
	var region: String
	
	var role: EmployeeRole
	var managerId: UUID? // For officers under managers
	var status: EmployeeStatus = .active
	
	// Performance metrics
	var totalDisbursement: Double = 0
	var totalCollection: Double = 0
	var approvalRate: Double = 0 // Percentage
	var handledApplications: Int = 0
	
	var createdAt: Date
	var updatedAt: Date
	
	init(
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
	
	var fullName: String {
		"\(firstName) \(lastName)"
	}
}

// MARK: - Permission Model

struct Permission: Codable, Identifiable {
	let id: UUID
	let name: String
	let module: String // "kyc", "loan_review", "reports", etc. // Can be enum Check later
	let action: PermissionAction
	let description: String
	
	init(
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

struct EmployeePermission: Codable, Identifiable {
	let id: UUID
	let employeeId: UUID
	let permissionId: UUID
	let assignedAt: Date
	
	init(employeeId: UUID, permissionId: UUID) {
		self.id = UUID()
		self.employeeId = employeeId
		self.permissionId = permissionId
		self.assignedAt = Date()
	}
}

// MARK: - KYC Verification Model

struct KYCVerification: Codable, Identifiable {
	let id: UUID
	let borrowerId: UUID
	let applicationId: UUID?
	
	var documents: [KYCVerificationDocument] = [] // Should be connected using the UUIDs fo KYC Verification Documents
	var overallStatus: KYCVerificationStatus = .pending
	var officerAssignedId: UUID?
	
	var verifiedAt: Date?
	var createdAt: Date
	var updatedAt: Date
	
	var isComplete: Bool {
		!documents.isEmpty && overallStatus == .approved
	}
	
	var pendingDocuments: [KYCVerificationDocument] {
		documents.filter { $0.verificationStatus == .pending }
	}
	
	var rejectedDocuments: [KYCVerificationDocument] {
		documents.filter { $0.verificationStatus == .rejected }
	}
	
	init(borrowerId: UUID) {
		self.id = UUID()
		self.borrowerId = borrowerId
		self.applicationId = nil
		self.createdAt = Date()
		self.updatedAt = Date()
	}
}

struct KYCVerificationDocument: Codable, Identifiable {
	let id: UUID
	let documentType: String // "pan", "aadhaar", "salary_slip", etc.
	let documentUrl: URL
	let uploadedAt: Date
	
	var verificationStatus: KYCVerificationStatus = .pending
	var verifiedBy: UUID?
	var officerNotes: String?
	var verifiedAt: Date?
	var reuploadRequired: Bool = false
	
	init(documentType: String, documentUrl: URL) {
		self.id = UUID()
		self.documentType = documentType
		self.documentUrl = documentUrl
		self.uploadedAt = Date()
	}
}

// MARK: - Risk Assessment Model

struct RiskAssessment: Codable, Identifiable {
	let id: UUID
	let applicationId: UUID
	let borrowerId: UUID
	
	var creditScore: Int
	var existingLoans: Int
	var monthlyIncome: Double
	var existingDebts: Double
	
	var eligibilityScore: Double // 0-100
	var riskLevel: RiskLevel
	var riskFactors: [String] = []
	
	var assessedBy: UUID?
	var assessedAt: Date?
	
	var createdAt: Date
	var updatedAt: Date
	
	init(
		applicationId: UUID,
		borrowerId: UUID,
		creditScore: Int,
		existingLoans: Int,
		monthlyIncome: Double,
		existingDebts: Double
	) {
		self.id = UUID()
		self.applicationId = applicationId
		self.borrowerId = borrowerId
		self.creditScore = creditScore
		self.existingLoans = existingLoans
		self.monthlyIncome = monthlyIncome
		self.existingDebts = existingDebts
		self.eligibilityScore = 0
		self.riskLevel = .medium
		self.createdAt = Date()
		self.updatedAt = Date()
	}
	
	mutating func calculateRiskLevel() {
		let debtToIncomeRatio = monthlyIncome > 0 ? existingDebts / monthlyIncome : 0
		let creditFactor = Double(creditScore) / 900.0 // Normalize credit score
		
		eligibilityScore = (creditFactor * 40) + (max(0, 1 - debtToIncomeRatio) * 60)
		
		if eligibilityScore >= 80 && creditScore >= 750 {
			riskLevel = .low
		} else if eligibilityScore >= 60 && creditScore >= 650 {
			riskLevel = .medium
		} else if eligibilityScore >= 40 && creditScore >= 550 {
			riskLevel = .high
		} else {
			riskLevel = .veryHigh
		}
		
		// Identify risk factors
		riskFactors.removeAll()
		if creditScore < 650 {
			riskFactors.append("Low credit score")
		}
		if debtToIncomeRatio > 0.5 {
			riskFactors.append("High debt-to-income ratio")
		}
		if existingLoans > 2 {
			riskFactors.append("Multiple existing loans")
		}
	}
}

// MARK: - Officer Review Model

struct OfficerReview: Codable, Identifiable {
	let id: UUID
	let applicationId: UUID
	let officerId: UUID
	let riskAssessmentId: UUID
	
	var status: ReviewStatus = .approved
	var kycVerificationStatus: KYCVerificationStatus = .pending
	
	var recommendedAmount: Double
	var recommendedInterestRate: Double
	var recommendedTenureMonths: Int
	
	var officerNotes: String?
	var reviewedAt: Date?
	
	var createdAt: Date
	var updatedAt: Date
	
	init(
		applicationId: UUID,
		officerId: UUID,
		riskAssessmentId: UUID,
		recommendedAmount: Double,
		recommendedInterestRate: Double,
		recommendedTenureMonths: Int
	) {
		self.id = UUID()
		self.applicationId = applicationId
		self.officerId = officerId
		self.riskAssessmentId = riskAssessmentId
		self.recommendedAmount = recommendedAmount
		self.recommendedInterestRate = recommendedInterestRate
		self.recommendedTenureMonths = recommendedTenureMonths
		self.createdAt = Date()
		self.updatedAt = Date()
	}
	
	var isApproved: Bool {
		status == .approved
	}
	
	var isRejected: Bool {
		status == .rejected
	}
}

// MARK: - Manager Review Model

struct ManagerReview: Codable, Identifiable {
	let id: UUID
	let applicationId: UUID
	let managerId: UUID
	let officerReviewId: UUID
	
	var decision: ReviewStatus = .approved
	
	var approvedAmount: Double
	var approvedInterestRate: Double
	var approvedTenureMonths: Int
	
	var remarks: String?
	var sanctionLetterUrl: URL?
	
	var reviewedAt: Date?
	var createdAt: Date
	var updatedAt: Date
	
	init(
		applicationId: UUID,
		managerId: UUID,
		officerReviewId: UUID,
		approvedAmount: Double,
		approvedInterestRate: Double,
		approvedTenureMonths: Int
	) {
		self.id = UUID()
		self.applicationId = applicationId
		self.managerId = managerId
		self.officerReviewId = officerReviewId
		self.approvedAmount = approvedAmount
		self.approvedInterestRate = approvedInterestRate
		self.approvedTenureMonths = approvedTenureMonths
		self.createdAt = Date()
		self.updatedAt = Date()
	}
	
	var isApproved: Bool {
		decision == .approved
	}
}

// MARK: - Sanction Letter Model

struct SanctionLetter: Codable, Identifiable {
	let id: UUID
	let applicationId: UUID
	let borrowerId: UUID
	
	var sanctionAmount: Double
	var sanctionInterestRate: Double
	var tenureMonths: Int
	var monthlyEmi: Double
	var totalRepayableAmount: Double
	var processingFee: Double
	
	var sanctionDate: Date
	var validUntilDate: Date
	var status: SanctionLetterStatus = .generated
	
	var pdfUrl: URL?
	var sentAt: Date?
	var acceptedAt: Date?
	
	var createdAt: Date
	var updatedAt: Date
	
	init(
		applicationId: UUID,
		borrowerId: UUID,
		sanctionAmount: Double,
		sanctionInterestRate: Double,
		tenureMonths: Int,
		monthlyEmi: Double,
		totalRepayableAmount: Double,
		processingFee: Double
	) {
		self.id = UUID()
		self.applicationId = applicationId
		self.borrowerId = borrowerId
		self.sanctionAmount = sanctionAmount
		self.sanctionInterestRate = sanctionInterestRate
		self.tenureMonths = tenureMonths
		self.monthlyEmi = monthlyEmi
		self.totalRepayableAmount = totalRepayableAmount
		self.processingFee = processingFee
		self.sanctionDate = Date()
		self.validUntilDate = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
		self.createdAt = Date()
		self.updatedAt = Date()
	}
	
	var isValid: Bool {
		validUntilDate > Date() && status != .expired
	}
	
	var isAccepted: Bool {
		status == .accepted && acceptedAt != nil
	}
}

// MARK: - Officer Comment Model

struct OfficerComment: Codable, Identifiable {
	let id: UUID
	let officerId: UUID
	let applicationId: UUID
	
	let comment: String
	let createdAt: Date
	var updatedAt: Date
	
	init(
		officerId: UUID,
		applicationId: UUID,
		comment: String
	) {
		self.id = UUID()
		self.officerId = officerId
		self.applicationId = applicationId
		self.comment = comment
		self.createdAt = Date()
		self.updatedAt = Date()
	}
}

// MARK: - Task/Assignment Model

struct LoanProcessingTask: Codable, Identifiable {
	let id: UUID
	let applicationId: UUID
	let assignedToId: UUID // Employee ID
	let assignedById: UUID // Manager/Admin ID
	
	enum TaskType: String, Codable {
		case kycVerification
		case riskAssessment
		case documentReview
		case fieldVerification
		case creditCheck
	}
	
	enum TaskPriority: String, Codable {
		case low
		case medium
		case high
		case urgent
	}
	
	var taskType: TaskType
	var priority: TaskPriority = .medium
	var description: String?
	
	var status: String = "pending" // pending, in_progress, completed, rejected
	var completedAt: Date?
	
	var dueDate: Date?
	var createdAt: Date
	var updatedAt: Date
	
	init(
		applicationId: UUID,
		assignedToId: UUID,
		assignedById: UUID,
		taskType: TaskType
	) {
		self.id = UUID()
		self.applicationId = applicationId
		self.assignedToId = assignedToId
		self.assignedById = assignedById
		self.taskType = taskType
		self.createdAt = Date()
		self.updatedAt = Date()
	}
	
	var isOverdue: Bool {
		guard let dueDate = dueDate else { return false }
		return dueDate < Date() && status == "pending"
	}
}

// MARK: - Officer Dashboard Summary

struct OfficerDashboardSummary: Codable {
	let officerId: UUID
	
	var assignedApplications: Int = 0
	var pendingApplications: Int = 0
	var approvedApplications: Int = 0
	var rejectedApplications: Int = 0
	
	var totalDisbursedAmount: Double = 0
	var approvalRate: Double = 0
	
	var tasksAssigned: Int = 0
	var tasksPending: Int = 0
	var tasksCompleted: Int = 0
	var tasksOverdue: Int = 0
}

// MARK: - Portfolio Analytics Model

struct PortfolioAnalytics: Codable, Identifiable {
	let id: UUID
	let branchId: String
	let region: String
	
	var totalApplications: Int
	var approvedLoans: Int
	var rejectedLoans: Int
	var totalDisbursedAmount: Double
	var totalRecoveredAmount: Double
	var pendingCollections: Double
	
	var npaRatio: Double // Non-Performing Assets ratio
	var collectionEfficiency: Double // Percentage
	var averageProcessingDays: Int
	
	var calculatedDate: Date
	var createdAt: Date
	
	init(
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
	
	var approvalPercentage: Double {
		totalApplications > 0 ? Double(approvedLoans) / Double(totalApplications) * 100 : 0
	}
}

// MARK: - Audit Log Model

struct AuditLog: Codable, Identifiable {
	let id: UUID
	let actorId: UUID
	let actorRole: EmployeeRole
	
	let action: String // "approved_application", "updated_kyc", etc.
	let entityType: String // "application", "kyc", "sanction_letter"
	let entityId: UUID
	
	var changes: [String: String]? // What changed
	var ipAddress: String?
	var userAgent: String? // Check once
	
	let timestamp: Date
	var metadata: [String: String]?
	
	init(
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

struct ApplicationSummary: Codable, Identifiable {
	let id: UUID
	let borrowerId: UUID
	let borrowerName: String
	let loanType: String
	let requestedAmount: Double
	let status: String
	let assignedOfficerId: UUID?
	let assignedManagerId: UUID?
	let submittedDate: Date
	var lastUpdated: Date
}
