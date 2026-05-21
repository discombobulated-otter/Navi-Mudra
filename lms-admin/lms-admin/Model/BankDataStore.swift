//
//  BankDataStore.swift
//  lms-admin
//
//  Created by Kartik Kaushik on 19/05/26.
//

import Foundation

// MARK: - Bank Employee Session

struct BankEmployeeSession: Codable, Identifiable {
	let id: UUID
	let employeeId: UUID
	
	// Employee info
	var employee: BankEmployee
	
	// Session metadata
	var deviceId: String?
	var sessionToken: String?
	var isLoggedIn: Bool = false
	
	var createdAt: Date
	var lastActivityAt: Date
	var expiresAt: Date
	
	// Assigned applications
	var assignedApplicationIds: [UUID] = []
	var taskIds: [UUID] = []
	
	// Dashboard data
	var assignedApplications: [ApplicationSummary] = []
	var recentComments: [OfficerComment] = []
	
	init(employee: BankEmployee) {
		self.id = UUID()
		self.employeeId = employee.id
		self.employee = employee
		self.createdAt = Date()
		self.lastActivityAt = Date()
		self.expiresAt = Calendar.current.date(byAdding: .hour, value: 8, to: Date()) ?? Date()
	}
	
	var isSessionExpired: Bool {
		expiresAt < Date()
	}
	
	mutating func updateActivity() {
		self.lastActivityAt = Date()
	}
}


// MARK: - Bank Data Store

@Observable
final class BankDataStore {
	// Core data structures
	var employees: [BankEmployee] = []
	var permissions: [Permission] = []
	var employeePermissions: [EmployeePermission] = []
	
	// Loan processing data
	var applications: [ApplicationSummary] = []
	var kycVerifications: [KYCVerification] = []
	var riskAssessments: [RiskAssessment] = []
	
	var officerReviews: [OfficerReview] = []
	var managerReviews: [ManagerReview] = []
	var sanctionLetters: [SanctionLetter] = []
	
	var officerComments: [OfficerComment] = []
	var loanProcessingTasks: [LoanProcessingTask] = []
	
	// Analytics & Reporting
	var portfolioAnalytics: [PortfolioAnalytics] = []
	var auditLogs: [AuditLog] = []
	
	// Session management
	var currentSession: BankEmployeeSession?
	
	// MARK: - Employee Management
	
	func addEmployee(_ employee: BankEmployee) throws {
		guard !employees.contains(where: { $0.employeeCode == employee.employeeCode }) else {
			throw BankDataStoreError.employeeAlreadyExists
		}
		employees.append(employee)
	}
	
	func getEmployee(id: UUID) -> BankEmployee? {
		employees.first(where: { $0.id == id })
	}
	
	func getEmployeesByRole(_ role: EmployeeRole) -> [BankEmployee] {
		employees.filter { $0.role == role }
	}
	
	func getEmployeesByBranch(_ branchId: String) -> [BankEmployee] {
		employees.filter { $0.branchId == branchId }
	}
	
	func updateEmployeeStatus(employeeId: UUID, status: EmployeeStatus) throws {
		guard let index = employees.firstIndex(where: { $0.id == employeeId }) else {
			throw BankDataStoreError.employeeNotFound
		}
		employees[index].status = status
	}
	
	// MARK: - Permission Management
	
	func grantPermission(employeeId: UUID, permissionId: UUID) throws {
		let permission = EmployeePermission(employeeId: employeeId, permissionId: permissionId)
		employeePermissions.append(permission)
	}
	
	func revokePermission(employeeId: UUID, permissionId: UUID) throws {
		employeePermissions.removeAll(where: { $0.employeeId == employeeId && $0.permissionId == permissionId })
	}
	
	func getEmployeePermissions(_ employeeId: UUID) -> [Permission] {
		let permissionIds = employeePermissions
			.filter { $0.employeeId == employeeId }
			.map { $0.permissionId }
		
		return permissions.filter { permissionIds.contains($0.id) }
	}
	
	func hasPermission(employeeId: UUID, permissionName: String) -> Bool {
		let perms = getEmployeePermissions(employeeId)
		return perms.contains { $0.name == permissionName }
	}
	
	// MARK: - KYC Management
	
	func createKYCVerification(borrowerId: UUID) -> KYCVerification {
		let kyc = KYCVerification(borrowerId: borrowerId)
		kycVerifications.append(kyc)
		return kyc
	}
	
	func addKYCDocument(to kycId: UUID, document: KYCVerificationDocument) throws {
		guard let index = kycVerifications.firstIndex(where: { $0.id == kycId }) else {
			throw BankDataStoreError.kycNotFound
		}
		kycVerifications[index].documents.append(document)
	}
	
	func approveKYCDocument(kycId: UUID, documentId: UUID, officerId: UUID) throws {
		guard let kycIndex = kycVerifications.firstIndex(where: { $0.id == kycId }) else {
			throw BankDataStoreError.kycNotFound
		}
		
		guard let docIndex = kycVerifications[kycIndex].documents.firstIndex(where: { $0.id == documentId }) else {
			throw BankDataStoreError.documentNotFound
		}
		
		kycVerifications[kycIndex].documents[docIndex].verificationStatus = .approved
		kycVerifications[kycIndex].documents[docIndex].verifiedBy = officerId
		kycVerifications[kycIndex].documents[docIndex].verifiedAt = Date()
	}
	
	func rejectKYCDocument(kycId: UUID, documentId: UUID, reason: String, officerId: UUID) throws {
		guard let kycIndex = kycVerifications.firstIndex(where: { $0.id == kycId }) else {
			throw BankDataStoreError.kycNotFound
		}
		
		guard let docIndex = kycVerifications[kycIndex].documents.firstIndex(where: { $0.id == documentId }) else {
			throw BankDataStoreError.documentNotFound
		}
		
		kycVerifications[kycIndex].documents[docIndex].verificationStatus = .rejected
		kycVerifications[kycIndex].documents[docIndex].verifiedBy = officerId
		kycVerifications[kycIndex].documents[docIndex].officerNotes = reason
		kycVerifications[kycIndex].documents[docIndex].reuploadRequired = true
		kycVerifications[kycIndex].documents[docIndex].verifiedAt = Date()
	}
	
	func completeKYCVerification(_ kycId: UUID, status: KYCVerificationStatus, officerId: UUID) throws {
		guard let index = kycVerifications.firstIndex(where: { $0.id == kycId }) else {
			throw BankDataStoreError.kycNotFound
		}
		
		kycVerifications[index].overallStatus = status
		kycVerifications[index].officerAssignedId = officerId
		kycVerifications[index].verifiedAt = Date()
	}
	
	// MARK: - Risk Assessment
	
	func createRiskAssessment(
		applicationId: UUID,
		borrowerId: UUID,
		creditScore: Int,
		existingLoans: Int,
		monthlyIncome: Double,
		existingDebts: Double
	) -> RiskAssessment {
		var assessment = RiskAssessment(
			applicationId: applicationId,
			borrowerId: borrowerId,
			creditScore: creditScore,
			existingLoans: existingLoans,
			monthlyIncome: monthlyIncome,
			existingDebts: existingDebts
		)
		assessment.calculateRiskLevel()
		riskAssessments.append(assessment)
		return assessment
	}
	
	func getRiskAssessment(applicationId: UUID) -> RiskAssessment? {
		riskAssessments.first(where: { $0.applicationId == applicationId })
	}
	
	// MARK: - Officer Review Management
	
	func createOfficerReview(
		applicationId: UUID,
		officerId: UUID,
		riskAssessmentId: UUID,
		recommendedAmount: Double,
		recommendedInterestRate: Double,
		recommendedTenureMonths: Int
	) -> OfficerReview {
		let review = OfficerReview(
			applicationId: applicationId,
			officerId: officerId,
			riskAssessmentId: riskAssessmentId,
			recommendedAmount: recommendedAmount,
			recommendedInterestRate: recommendedInterestRate,
			recommendedTenureMonths: recommendedTenureMonths
		)
		officerReviews.append(review)
		return review
	}
	
	func getOfficerReview(applicationId: UUID) -> OfficerReview? {
		officerReviews.first(where: { $0.applicationId == applicationId })
	}
	
	func updateOfficerReview(
		reviewId: UUID,
		status: ReviewStatus,
		notes: String?
	) throws {
		guard let index = officerReviews.firstIndex(where: { $0.id == reviewId }) else {
			throw BankDataStoreError.reviewNotFound
		}
		officerReviews[index].status = status
		officerReviews[index].officerNotes = notes
		officerReviews[index].reviewedAt = Date()
	}
	
	// MARK: - Manager Review Management
	
	func createManagerReview(
		applicationId: UUID,
		managerId: UUID,
		officerReviewId: UUID,
		approvedAmount: Double,
		approvedInterestRate: Double,
		approvedTenureMonths: Int
	) -> ManagerReview {
		let review = ManagerReview(
			applicationId: applicationId,
			managerId: managerId,
			officerReviewId: officerReviewId,
			approvedAmount: approvedAmount,
			approvedInterestRate: approvedInterestRate,
			approvedTenureMonths: approvedTenureMonths
		)
		managerReviews.append(review)
		return review
	}
	
	func getManagerReview(applicationId: UUID) -> ManagerReview? {
		managerReviews.first(where: { $0.applicationId == applicationId })
	}
	
	func updateManagerReview(
		reviewId: UUID,
		decision: ReviewStatus,
		remarks: String?
	) throws {
		guard let index = managerReviews.firstIndex(where: { $0.id == reviewId }) else {
			throw BankDataStoreError.reviewNotFound
		}
		managerReviews[index].decision = decision
		managerReviews[index].remarks = remarks
		managerReviews[index].reviewedAt = Date()
	}
	
	// MARK: - Sanction Letter Management
	
	func createSanctionLetter(
		applicationId: UUID,
		borrowerId: UUID,
		sanctionAmount: Double,
		sanctionInterestRate: Double,
		tenureMonths: Int,
		monthlyEmi: Double,
		totalRepayableAmount: Double,
		processingFee: Double
	) -> SanctionLetter {
		let letter = SanctionLetter(
			applicationId: applicationId,
			borrowerId: borrowerId,
			sanctionAmount: sanctionAmount,
			sanctionInterestRate: sanctionInterestRate,
			tenureMonths: tenureMonths,
			monthlyEmi: monthlyEmi,
			totalRepayableAmount: totalRepayableAmount,
			processingFee: processingFee
		)
		sanctionLetters.append(letter)
		return letter
	}
	
	func getSanctionLetter(applicationId: UUID) -> SanctionLetter? {
		sanctionLetters.first(where: { $0.applicationId == applicationId })
	}
	
	func updateSanctionLetterStatus(
		letterId: UUID,
		status: SanctionLetterStatus,
		pdfUrl: URL? = nil
	) throws {
		guard let index = sanctionLetters.firstIndex(where: { $0.id == letterId }) else {
			throw BankDataStoreError.sanctionLetterNotFound
		}
		sanctionLetters[index].status = status
		if let pdfUrl = pdfUrl {
			sanctionLetters[index].pdfUrl = pdfUrl
		}
		sanctionLetters[index].updatedAt = Date()
	}
	
	// MARK: - Comments & Communication
	
	func addOfficerComment(officerId: UUID, applicationId: UUID, comment: String) {
		let officerComment = OfficerComment(
			officerId: officerId,
			applicationId: applicationId,
			comment: comment
		)
		officerComments.append(officerComment)
	}
	
	func getApplicationComments(applicationId: UUID) -> [OfficerComment] {
		officerComments.filter { $0.applicationId == applicationId }
	}
	
	// MARK: - Task Management
	
	func createTask(
		applicationId: UUID,
		assignedToId: UUID,
		assignedById: UUID,
		taskType: LoanProcessingTask.TaskType
	) -> LoanProcessingTask {
		let task = LoanProcessingTask(
			applicationId: applicationId,
			assignedToId: assignedToId,
			assignedById: assignedById,
			taskType: taskType
		)
		loanProcessingTasks.append(task)
		return task
	}
	
	func getAssignedTasks(employeeId: UUID) -> [LoanProcessingTask] {
		loanProcessingTasks.filter { $0.assignedToId == employeeId }
	}
	
	func getPendingTasks(employeeId: UUID) -> [LoanProcessingTask] {
		getAssignedTasks(employeeId: employeeId)
			.filter { $0.status == "pending" }
	}
	
	func completeTask(_ taskId: UUID) throws {
		guard let index = loanProcessingTasks.firstIndex(where: { $0.id == taskId }) else {
			throw BankDataStoreError.taskNotFound
		}
		loanProcessingTasks[index].status = "completed"
		loanProcessingTasks[index].completedAt = Date()
	}
	
	// MARK: - Analytics
	
	func createPortfolioAnalytics(
		branchId: String,
		region: String,
		totalApplications: Int,
		approvedLoans: Int,
		rejectedLoans: Int,
		totalDisbursedAmount: Double,
		totalRecoveredAmount: Double,
		pendingCollections: Double
	) -> PortfolioAnalytics {
		let analytics = PortfolioAnalytics(
			branchId: branchId,
			region: region,
			totalApplications: totalApplications,
			approvedLoans: approvedLoans,
			rejectedLoans: rejectedLoans,
			totalDisbursedAmount: totalDisbursedAmount,
			totalRecoveredAmount: totalRecoveredAmount,
			pendingCollections: pendingCollections
		)
		portfolioAnalytics.append(analytics)
		return analytics
	}
	
	// MARK: - Audit Logging
	
	func logAction(
		actorId: UUID,
		actorRole: EmployeeRole,
		action: String,
		entityType: String,
		entityId: UUID,
		changes: [String: String]? = nil
	) {
		let log = AuditLog(
			actorId: actorId,
			actorRole: actorRole,
			action: action,
			entityType: entityType,
			entityId: entityId
		)
		var updatedLog = log
		updatedLog.changes = changes
		auditLogs.append(updatedLog)
	}
	
	func getAuditLogs(entityId: UUID) -> [AuditLog] {
		auditLogs.filter { $0.entityId == entityId }
	}
	
	// MARK: - Session Management
	
	func createSession(employee: BankEmployee) {
		var session = BankEmployeeSession(employee: employee)
		session.sessionToken = UUID().uuidString
		session.isLoggedIn = true
		self.currentSession = session
	}
	
	func endSession() {
		currentSession = nil
	}
	
	func isSessionValid() -> Bool {
		guard let session = currentSession else { return false }
		return !session.isSessionExpired && session.isLoggedIn
	}
}

// MARK: - Data Store Errors

enum BankDataStoreError: LocalizedError {
	case employeeAlreadyExists
	case employeeNotFound
	case kycNotFound
	case documentNotFound
	case reviewNotFound
	case sanctionLetterNotFound
	case taskNotFound
	case permissionNotFound
	case invalidOperation
	case dataCorruption
	
	var errorDescription: String? {
		switch self {
		case .employeeAlreadyExists:
			return "Employee with this code already exists."
		case .employeeNotFound:
			return "Employee not found."
		case .kycNotFound:
			return "KYC verification record not found."
		case .documentNotFound:
			return "Document not found."
		case .reviewNotFound:
			return "Review record not found."
		case .sanctionLetterNotFound:
			return "Sanction letter not found."
		case .taskNotFound:
			return "Task not found."
		case .permissionNotFound:
			return "Permission not found."
		case .invalidOperation:
			return "This operation cannot be performed."
		case .dataCorruption:
			return "Data corruption detected."
		}
	}
}
