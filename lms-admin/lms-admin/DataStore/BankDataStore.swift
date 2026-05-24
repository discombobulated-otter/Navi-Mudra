import Foundation

// MARK: - Bank Data Store

@Observable
public final class BankDataStore {
	// Core data structures
	public var employees: [BankEmployee] = []
	public var permissions: [Permission] = []
	public var employeePermissions: [EmployeePermission] = []
	
	// Loan processing data
	public var applications: [ApplicationSummary] = []
	public var kycVerifications: [KYCVerification] = []
	public var riskAssessments: [RiskAssessment] = []
	
	public var officerReviews: [OfficerReview] = []
	public var managerReviews: [ManagerReview] = []
	public var sanctionLetters: [SanctionLetter] = []
	
	public var officerComments: [OfficerComment] = []
	public var loanProcessingTasks: [LoanProcessingTask] = []
	
	// Analytics & Reporting
	public var portfolioAnalytics: [PortfolioAnalytics] = []
	public var auditLogs: [AuditLog] = []
	
	// Shared Collections
	public var products: [LoanProduct] = []
	public var borrowers: [BorrowerProfile] = []
	
	// Session management
	public var currentSession: BankEmployeeSession?
	
	public init() {}
	
	// MARK: - Employee Management
	
	public func addEmployee(_ employee: BankEmployee) throws {
		guard !employees.contains(where: { $0.employeeCode == employee.employeeCode }) else {
			throw BankDataStoreError.employeeAlreadyExists
		}
		employees.append(employee)
	}
	
	public func getEmployee(id: UUID) -> BankEmployee? {
		employees.first(where: { $0.id == id })
	}
	
	public func getEmployeesByRole(_ role: EmployeeRole) -> [BankEmployee] {
		employees.filter { $0.role == role }
	}
	
	public func getEmployeesByBranch(_ branchId: String) -> [BankEmployee] {
		employees.filter { $0.branchId == branchId }
	}
	
	public func updateEmployeeStatus(employeeId: UUID, status: EmployeeStatus) throws {
		guard let index = employees.firstIndex(where: { $0.id == employeeId }) else {
			throw BankDataStoreError.employeeNotFound
		}
		employees[index].status = status
	}
	
	// MARK: - Permission Management
	
	public func grantPermission(employeeId: UUID, permissionId: UUID) throws {
		let permission = EmployeePermission(employeeId: employeeId, permissionId: permissionId)
		employeePermissions.append(permission)
	}
	
	public func revokePermission(employeeId: UUID, permissionId: UUID) throws {
		employeePermissions.removeAll(where: { $0.employeeId == employeeId && $0.permissionId == permissionId })
	}
	
	public func getEmployeePermissions(_ employeeId: UUID) -> [Permission] {
		let permissionIds = employeePermissions
			.filter { $0.employeeId == employeeId }
			.map { $0.permissionId }
		
		return permissions.filter { permissionIds.contains($0.id) }
	}
	
	public func hasPermission(employeeId: UUID, permissionName: String) -> Bool {
		let perms = getEmployeePermissions(employeeId)
		return perms.contains { $0.name == permissionName }
	}
	
	// MARK: - KYC Management
	
	public func createKYCVerification(borrowerId: UUID) -> KYCVerification {
		let kyc = KYCVerification(borrowerId: borrowerId)
		kycVerifications.append(kyc)
		return kyc
	}
	
	public func addKYCDocument(to kycId: UUID, document: KYCVerificationDocument) throws {
		guard let index = kycVerifications.firstIndex(where: { $0.id == kycId }) else {
			throw BankDataStoreError.kycNotFound
		}
		kycVerifications[index].documents.append(document)
	}
	
	public func approveKYCDocument(kycId: UUID, documentId: UUID, officerId: UUID) throws {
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
	
	public func rejectKYCDocument(kycId: UUID, documentId: UUID, reason: String, officerId: UUID) throws {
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
	
	public func completeKYCVerification(_ kycId: UUID, status: KYCVerificationStatus, officerId: UUID) throws {
		guard let index = kycVerifications.firstIndex(where: { $0.id == kycId }) else {
			throw BankDataStoreError.kycNotFound
		}
		
		kycVerifications[index].overallStatus = status
		kycVerifications[index].officerAssignedId = officerId
		kycVerifications[index].verifiedAt = Date()
	}
	
	// MARK: - Risk Assessment
	
	public func createRiskAssessment(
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
	
	public func getRiskAssessment(applicationId: UUID) -> RiskAssessment? {
		riskAssessments.first(where: { $0.applicationId == applicationId })
	}
	
	// MARK: - Officer Review Management
	
	public func createOfficerReview(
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
	
	public func getOfficerReview(applicationId: UUID) -> OfficerReview? {
		officerReviews.first(where: { $0.applicationId == applicationId })
	}
	
	public func updateOfficerReview(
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
	
	public func createManagerReview(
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
	
	public func getManagerReview(applicationId: UUID) -> ManagerReview? {
		managerReviews.first(where: { $0.applicationId == applicationId })
	}
	
	public func updateManagerReview(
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
	
	public func createSanctionLetter(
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
	
	public func getSanctionLetter(applicationId: UUID) -> SanctionLetter? {
		sanctionLetters.first(where: { $0.applicationId == applicationId })
	}
	
	public func updateSanctionLetterStatus(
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
	
	public func addOfficerComment(officerId: UUID, applicationId: UUID, comment: String) {
		let officerComment = OfficerComment(
			officerId: officerId,
			applicationId: applicationId,
			comment: comment
		)
		officerComments.append(officerComment)
	}
	
	public func getApplicationComments(applicationId: UUID) -> [OfficerComment] {
		officerComments.filter { $0.applicationId == applicationId }
	}
	
	// MARK: - Task Management
	
	public func createTask(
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
	
	public func getAssignedTasks(employeeId: UUID) -> [LoanProcessingTask] {
		loanProcessingTasks.filter { $0.assignedToId == employeeId }
	}
	
	public func getPendingTasks(employeeId: UUID) -> [LoanProcessingTask] {
		getAssignedTasks(employeeId: employeeId)
			.filter { $0.status == "pending" }
	}
	
	public func completeTask(_ taskId: UUID) throws {
		guard let index = loanProcessingTasks.firstIndex(where: { $0.id == taskId }) else {
			throw BankDataStoreError.taskNotFound
		}
		loanProcessingTasks[index].status = "completed"
		loanProcessingTasks[index].completedAt = Date()
	}
	
	// MARK: - Analytics
	
	public func createPortfolioAnalytics(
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
	
	public func logAction(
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
	
	public func getAuditLogs(entityId: UUID) -> [AuditLog] {
		auditLogs.filter { $0.entityId == entityId }
	}
	
	// MARK: - Loan Product Management & Borrower Access
	
	public func addLoanProduct(_ product: LoanProduct) {
		products.append(product)
	}
	
	public func updateLoanProduct(_ product: LoanProduct, configuredBy managerId: UUID) throws {
		guard let index = products.firstIndex(where: { $0.id == product.id }) else {
			throw BankDataStoreError.invalidOperation
		}
		var updatedProduct = product
		updatedProduct.configuredById = managerId
		updatedProduct.updatedAt = Date()
		products[index] = updatedProduct
	}
	
	public func getLoanProduct(id: UUID) -> LoanProduct? {
		products.first(where: { $0.id == id })
	}
	
	public func addBorrowerProfile(_ profile: BorrowerProfile) {
		borrowers.append(profile)
	}
	
	public func getBorrowerProfile(id: UUID) -> BorrowerProfile? {
		borrowers.first(where: { $0.id == id })
	}
	
	// MARK: - Session Management
	
	public func createSession(employee: BankEmployee) {
		var session = BankEmployeeSession(employee: employee)
		session.sessionToken = UUID().uuidString
		session.isLoggedIn = true
		self.currentSession = session
	}
	
	public func endSession() {
		currentSession = nil
	}
	
	public func isSessionValid() -> Bool {
		guard let session = currentSession else { return false }
		return !session.isSessionExpired && session.isLoggedIn
	}
}

// MARK: - Data Store Errors

public enum BankDataStoreError: LocalizedError {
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
	
	public var errorDescription: String? {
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
