//
//  BankDataModel.swift
//  lms-admin
//
//  Created by Kartik Kaushik on 19/05/26.
//

import Foundation

// MARK: - Employee Roles

enum BankUserRole: String, Codable {
	case loanOfficer
	case manager
	case admin
}

// MARK: - Employee Status

enum EmployeeStatus: String, Codable {
	case active
	case inactive
	case suspended
}

// MARK: - Employee Profile

struct BankEmployee: Codable, Identifiable {
	let id: UUID
	
	let employeeCode: String
	
	var firstName: String
	var lastName: String
	
	var email: String
	var phoneNumber: String
	
	var branchName: String
	var region: String?
	
	var role: BankUserRole
	var status: EmployeeStatus = .active
	
	let createdAt: Date
	var updatedAt: Date
	
	init(
		employeeCode: String,
		firstName: String,
		lastName: String,
		email: String,
		phoneNumber: String,
		branchName: String,
		region: String? = nil,
		role: BankUserRole
	) {
		self.id = UUID()
		self.employeeCode = employeeCode
		self.firstName = firstName
		self.lastName = lastName
		self.email = email
		self.phoneNumber = phoneNumber
		self.branchName = branchName
		self.region = region
		self.role = role
		self.createdAt = Date()
		self.updatedAt = Date()
	}
}

// MARK: - Loan Review Status

enum LoanReviewStatus: String, Codable {
	case assigned
	case underReview
	case documentsRequested
	case riskAssessmentCompleted
	case recommended
	case rejected
	case escalatedToManager
	case managerApproved
	case managerRejected
	case disbursed
}

// MARK: - Minimal Borrower Snapshot
// Only what bank app needs

struct BorrowerSnapshot: Codable {
	let borrowerId: UUID
	
	var fullName: String
	var phoneNumber: String
	
	var creditScore: Int?
	var monthlyIncome: Double?
}

// MARK: - Bank Side Loan Application

struct BankLoanApplication: Codable, Identifiable {
	let id: UUID
	
	let borrower: BorrowerSnapshot
	
	var loanType: String
	var requestedAmount: Double
	var tenureInMonths: Int
	
	var interestRate: Double
	
	var status: LoanReviewStatus
	
	var submittedAt: Date
	
	var assignedOfficerId: UUID?
	var assignedManagerId: UUID?
	
	var lastUpdatedAt: Date
	
	init(
		borrower: BorrowerSnapshot,
		loanType: String,
		requestedAmount: Double,
		tenureInMonths: Int,
		interestRate: Double
	) {
		self.id = UUID()
		self.borrower = borrower
		self.loanType = loanType
		self.requestedAmount = requestedAmount
		self.tenureInMonths = tenureInMonths
		self.interestRate = interestRate
		self.status = .assigned
		self.submittedAt = Date()
		self.lastUpdatedAt = Date()
	}
}

// MARK: - Officer Comment

struct OfficerComment: Codable, Identifiable {
	let id: UUID
	
	let officerId: UUID
	let applicationId: UUID
	
	var comment: String
	
	let createdAt: Date
	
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
	}
}

// MARK: - Requested Document

struct RequestedDocument: Codable, Identifiable {
	let id: UUID
	
	var documentName: String
	var reason: String
	
	var isSubmitted: Bool = false
	
	init(
		documentName: String,
		reason: String
	) {
		self.id = UUID()
		self.documentName = documentName
		self.reason = reason
	}
}

// MARK: - Risk Assessment

enum RiskLevel: String, Codable {
	case low
	case medium
	case high
}

struct RiskAssessment: Codable {
	var creditScore: Int
	
	var existingLoans: Double
	var monthlyIncome: Double
	
	var eligibilityScore: Double
	
	var riskLevel: RiskLevel
	
	var assessedAt: Date
}

// MARK: - Loan Officer Review

struct LoanOfficerReview: Codable, Identifiable {
	let id: UUID
	
	let applicationId: UUID
	let officerId: UUID
	
	var status: LoanReviewStatus
	
	var comments: [OfficerComment] = []
	
	var requestedDocuments: [RequestedDocument] = []
	
	var riskAssessment: RiskAssessment?
	
	var recommendedAmount: Double?
	var recommendedInterestRate: Double?
	
	var reviewedAt: Date?
	
	init(
		applicationId: UUID,
		officerId: UUID
	) {
		self.id = UUID()
		self.applicationId = applicationId
		self.officerId = officerId
		self.status = .underReview
	}
}

// MARK: - Manager Decision

enum ManagerDecisionStatus: String, Codable {
	case pending
	case approved
	case rejected
	case sentBack
}

// MARK: - Manager Review

struct ManagerReview: Codable, Identifiable {
	let id: UUID
	
	let applicationId: UUID
	
	let managerId: UUID
	let officerReviewId: UUID
	
	var decision: ManagerDecisionStatus = .pending
	
	var remarks: String?
	
	var approvedAmount: Double?
	var approvedInterestRate: Double?
	
	var reviewedAt: Date?
	
	init(
		applicationId: UUID,
		managerId: UUID,
		officerReviewId: UUID
	) {
		self.id = UUID()
		self.applicationId = applicationId
		self.managerId = managerId
		self.officerReviewId = officerReviewId
	}
}

// MARK: - Portfolio Analytics

struct PortfolioAnalytics: Codable {
	var totalApplications: Int
	
	var approvedLoans: Int
	var rejectedLoans: Int
	
	var totalDisbursedAmount: Double
	
	var pendingCollections: Double
	
	var npaRatio: Double
	
	var collectionEfficiency: Double
}

// MARK: - Loan Configuration

struct LoanConfiguration: Codable, Identifiable {
	let id: UUID
	
	var loanType: String
	
	var minimumAmount: Double
	var maximumAmount: Double
	
	var minimumInterestRate: Double
	var maximumInterestRate: Double
	
	var processingFeePercentage: Double
	
	var eligibilityCriteria: String
	
	var updatedAt: Date
	
	init(
		loanType: String,
		minimumAmount: Double,
		maximumAmount: Double,
		minimumInterestRate: Double,
		maximumInterestRate: Double,
		processingFeePercentage: Double,
		eligibilityCriteria: String
	) {
		self.id = UUID()
		self.loanType = loanType
		self.minimumAmount = minimumAmount
		self.maximumAmount = maximumAmount
		self.minimumInterestRate = minimumInterestRate
		self.maximumInterestRate = maximumInterestRate
		self.processingFeePercentage = processingFeePercentage
		self.eligibilityCriteria = eligibilityCriteria
		self.updatedAt = Date()
	}
}

// MARK: - Audit Log

struct AuditLog: Codable, Identifiable {
	let id: UUID
	
	let actorId: UUID
	
	let actorRole: BankUserRole
	
	let action: String
	
	let entityId: UUID
	
	let timestamp: Date
	
	var metadata: [String: String]?
	
	init(
		actorId: UUID,
		actorRole: BankUserRole,
		action: String,
		entityId: UUID,
		metadata: [String: String]? = nil
	) {
		self.id = UUID()
		self.actorId = actorId
		self.actorRole = actorRole
		self.action = action
		self.entityId = entityId
		self.timestamp = Date()
		self.metadata = metadata
	}
}

// MARK: - Loan Officer Session

struct LoanOfficerSession: Codable, Identifiable {
	let id: UUID
	
	let officerId: UUID
	
	var profile: BankEmployee
	
	var assignedApplications: [BankLoanApplication] = []
	
	var reviews: [LoanOfficerReview] = []
	
	var isLoggedIn: Bool = false
	
	var sessionToken: String?
	
	var createdAt: Date
	var lastActivityAt: Date
	
	init(profile: BankEmployee) {
		self.id = UUID()
		self.officerId = profile.id
		self.profile = profile
		self.createdAt = Date()
		self.lastActivityAt = Date()
	}
}

// MARK: - Manager Session

struct ManagerSession: Codable, Identifiable {
	let id: UUID
	
	let managerId: UUID
	
	var profile: BankEmployee
	
	var escalatedApplications: [BankLoanApplication] = []
	
	var reviews: [ManagerReview] = []
	
	var analytics: PortfolioAnalytics?
	
	var isLoggedIn: Bool = false
	
	var sessionToken: String?
	
	var createdAt: Date
	var lastActivityAt: Date
	
	init(profile: BankEmployee) {
		self.id = UUID()
		self.managerId = profile.id
		self.profile = profile
		self.createdAt = Date()
		self.lastActivityAt = Date()
	}
}

// MARK: - Admin Session

struct AdminSession: Codable, Identifiable {
	let id: UUID
	
	let adminId: UUID
	
	var profile: BankEmployee
	
	var employees: [BankEmployee] = []
	
	var loanConfigurations: [LoanConfiguration] = []
	
	var auditLogs: [AuditLog] = []
	
	var isLoggedIn: Bool = false
	
	var sessionToken: String?
	
	var createdAt: Date
	var lastActivityAt: Date
	
	init(profile: BankEmployee) {
		self.id = UUID()
		self.adminId = profile.id
		self.profile = profile
		self.createdAt = Date()
		self.lastActivityAt = Date()
	}
}
