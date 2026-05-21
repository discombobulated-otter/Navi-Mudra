//import Foundation
//
//// MARK: - Enums for States and Types
//
//enum OnboardingStep: Codable, CaseIterable {
//    case openApp
//    case register
//    case verifyOTP
//    case setUpProfile
//    case uploadKYCDocs
//    case kycVerification
//    case kycApproved
//    case reuploadDocs
//}
//
//enum KYCVerificationStatus: String, Codable {
//    case pending
//    case approved
//    case rejected
//    case resubmissionRequired
//}
//
//enum LoanType: String, Codable, CaseIterable {
//    case personal
//    case home
//    case auto
//    case business
//    case education
//}
//
//enum ApplicationStatus: String, Codable {
//    case draft
//    case submitted
//    case underReview
//    case approved
//    case rejected
//    case disbursed
//    case active
//    case closed
//}
//
//enum RepaymentStatus: String, Codable {
//    case pending
//    case completed
//    case overdue
//    case defaulted
//}
//
//// MARK: - KYC Document Model
//
//struct KYCDocument: Codable, Identifiable {
//    let id: UUID
//    let documentType: String // "Aadhar", "PAN", "Address Proof", etc.
//    let documentURL: URL
//    let uploadedAt: Date
//    var verificationStatus: KYCVerificationStatus
//    var officerNotes: String?
//    var reuploadRequired: Bool = false
//    
//    init(documentType: String, documentURL: URL) {
//        self.id = UUID()
//        self.documentType = documentType
//        self.documentURL = documentURL
//        self.uploadedAt = Date()
//        self.verificationStatus = .pending
//    }
//}
//
//// MARK: - KYC Profile Model
//
//struct KYCProfile: Codable {
//    var documents: [KYCDocument] = []
//    var overallStatus: KYCVerificationStatus = .pending
//    var verifiedAt: Date?
//    var officerAssignedFor: UUID? // Officer ID who verified
//    
//    var isComplete: Bool {
//        !documents.isEmpty && overallStatus == .approved
//    }
//    
//    var needsReupload: Bool {
//        documents.contains { $0.reuploadRequired }
//    }
//    
//    var pendingDocuments: [KYCDocument] {
//        documents.filter { $0.verificationStatus == .pending }
//    }
//}
//
//// MARK: - Profile Information Model
//
//struct BorrowerProfile: Codable {
//    let id: UUID
//    var firstName: String
//    var lastName: String
//    var email: String
//    var phoneNumber: String
//    var dateOfBirth: Date?
//    var panNumber: String?
//    var aadharNumber: String?
//    var address: String?
//    var city: String?
//    var state: String?
//    var pincode: String?
//    var employmentType: String? // "Salaried", "Self-employed", etc.
//    var monthlyIncome: Double?
//    var existingDebts: Double?
//    
//    var createdAt: Date
//    var updatedAt: Date
//    
//    init(firstName: String, lastName: String, email: String, phoneNumber: String) {
//        self.id = UUID()
//        self.firstName = firstName
//        self.lastName = lastName
//        self.email = email
//        self.phoneNumber = phoneNumber
//        self.createdAt = Date()
//        self.updatedAt = Date()
//    }
//}
//
//// MARK: - EMI Schedule Model
//
//struct EMIEntry: Codable, Identifiable {
//    let id: UUID
//    let emiNumber: Int
//    let dueDate: Date
//    let amount: Double
//    let principalAmount: Double
//    let interestAmount: Double
//    var status: RepaymentStatus
//    var paidDate: Date?
//    var penaltyCharges: Double = 0
//    
//    init(emiNumber: Int, dueDate: Date, amount: Double, principalAmount: Double, interestAmount: Double) {
//        self.id = UUID()
//        self.emiNumber = emiNumber
//        self.dueDate = dueDate
//        self.amount = amount
//        self.principalAmount = principalAmount
//        self.interestAmount = interestAmount
//        self.status = .pending
//    }
//}
//
//// MARK: - Loan Application Model
//
//struct LoanApplication: Codable, Identifiable {
//    let id: UUID
//    let borrowerId: UUID
//    var loanType: LoanType
//    var loanAmount: Double
//    var loanDuration: Int // in months
//    var interestRate: Double // annual percentage
//    var processingFee: Double
//    
//    var status: ApplicationStatus = .draft
//    var submittedAt: Date?
//    var approvedAt: Date?
//    var disbursedAt: Date?
//    var closedAt: Date?
//    
//    var documents: [LoanDocument] = []
//    var officerAssignedId: UUID?
//    var managerReviewId: UUID?
//    
//    var calculatedEMI: Double {
//        guard loanDuration > 0 else { return 0 }
//        let monthlyRate = interestRate / 100 / 12
//        guard monthlyRate > 0 else {
//            return loanAmount / Double(loanDuration)
//        }
//        let numerator = loanAmount * monthlyRate * pow(1 + monthlyRate, Double(loanDuration))
//        let denominator = pow(1 + monthlyRate, Double(loanDuration)) - 1
//        return numerator / denominator
//    }
//    
//    var totalAmountPayable: Double {
//        calculatedEMI * Double(loanDuration)
//    }
//    
//    var totalInterest: Double {
//        totalAmountPayable - loanAmount
//    }
//    
//    init(borrowerId: UUID, loanType: LoanType, loanAmount: Double, loanDuration: Int, interestRate: Double) {
//        self.id = UUID()
//        self.borrowerId = borrowerId
//        self.loanType = loanType
//        self.loanAmount = loanAmount
//        self.loanDuration = loanDuration
//        self.interestRate = interestRate
//        self.processingFee = loanAmount * 0.01 // Default 1%
//    }
//}
//
//// MARK: - Loan Document Model
//
//struct LoanDocument: Codable, Identifiable {
//    let id: UUID
//    let documentType: String // "Income Proof", "Bank Statement", etc.
//    let documentURL: URL
//    let uploadedAt: Date
//    var isRequired: Bool
//    var submittedWithApplication: Bool = false
//    
//    init(documentType: String, documentURL: URL, isRequired: Bool = true) {
//        self.id = UUID()
//        self.documentType = documentType
//        self.documentURL = documentURL
//        self.uploadedAt = Date()
//        self.isRequired = isRequired
//    }
//}
//
//// MARK: - Active Loan Model (After Disbursement)
//
//struct ActiveLoan: Codable, Identifiable {
//    let id: UUID
//    let applicationId: UUID
//    let borrowerId: UUID
//    var emiSchedule: [EMIEntry] = []
//    var loanStatus: ApplicationStatus = .active
//    var disbursedDate: Date
//    var expectedClosureDate: Date?
//    var closedDate: Date?
//    
//    var totalEMIsPaid: Int {
//        emiSchedule.filter { $0.status == .completed }.count
//    }
//    
//    var totalEMIPending: Int {
//        emiSchedule.filter { $0.status == .pending }.count
//    }
//    
//    var nextDueEMI: EMIEntry? {
//        emiSchedule.filter { $0.status == .pending }.min { $0.dueDate < $1.dueDate }
//    }
//    
//    var totalOutstandingAmount: Double {
//        emiSchedule.filter { $0.status == .pending }.reduce(0) { $0 + $1.amount }
//    }
//}
//
//// MARK: - Notification Model
//
//struct BorrowerNotification: Codable, Identifiable {
//    let id: UUID
//    let borrowerId: UUID
//    let type: NotificationType
//    let title: String
//    let message: String
//    let createdAt: Date
//    var isRead: Bool = false
//    let actionURL: URL?
//    let metadata: [String: String]? // For storing additional info like application ID, etc.
//    
//    enum NotificationType: String, Codable {
//        case documentRequest
//        case kycApproved
//        case applicationSubmitted
//        case applicationUnderReview
//        case applicationApproved
//        case applicationRejected
//        case loanDisbursed
//        case emiDue
//        case emiReminder
//        case emiOverdue
//        case applicationGeneral
//    }
//}
//
//// MARK: - Main Borrower Session Model
//
//struct BorrowerSession: Codable, Identifiable {
//    let id: UUID
//    let borrowerId: UUID
//    
//    // Onboarding flow state
//    var currentOnboardingStep: OnboardingStep?
//    var isOnboardingComplete: Bool = false
//    
//    // Profile & KYC
//    var profile: BorrowerProfile
//    var kycProfile: KYCProfile = KYCProfile()
//    
//    // Loan application
//    var applications: [LoanApplication] = []
//    var activeLoans: [ActiveLoan] = []
//    var loanHistory: [ActiveLoan] = []
//    
//    // Notifications
//    var notifications: [BorrowerNotification] = []
//    var unreadNotificationCount: Int {
//        notifications.filter { !$0.isRead }.count
//    }
//    
//    // Session metadata
//    var createdAt: Date
//    var lastActivityAt: Date
//    var isLoggedIn: Bool = false
//    var sessionToken: String?
//    
//    init(borrowerId: UUID, profile: BorrowerProfile) {
//        self.id = UUID()
//        self.borrowerId = borrowerId
//        self.profile = profile
//        self.createdAt = Date()
//        self.lastActivityAt = Date()
//    }
//    
//    // MARK: - State Validation & Flow Logic
//    
//    /// Check if borrower can proceed to loan application
//    var canApplyForLoan: Bool {
//        isOnboardingComplete && kycProfile.isComplete
//    }
//    
//    /// Get current application if in progress
//    var currentApplication: LoanApplication? {
//        applications.first { $0.status == .draft || $0.status == .submitted }
//    }
//    
//    /// Get all approved loans
//    var approvedLoans: [LoanApplication] {
//        applications.filter { $0.status == .approved || $0.status == .disbursed }
//    }
//    
//    /// Get active loans requiring EMI payment
//    var activeLoansRequiringPayment: [ActiveLoan] {
//        activeLoans.filter { $0.nextDueEMI != nil }
//    }
//    
//    // MARK: - State Transition Methods
//    
//    mutating func completeOnboarding() {
//        self.isOnboardingComplete = true
//        self.currentOnboardingStep = nil
//    }
//    
//    mutating func submitLoanApplication(_ application: LoanApplication) {
//        var updatedApp = application
//        updatedApp.status = .submitted
//        updatedApp.submittedAt = Date()
//        
//        if let index = applications.firstIndex(where: { $0.id == application.id }) {
//            applications[index] = updatedApp
//        } else {
//            applications.append(updatedApp)
//        }
//    }
//    
//    mutating func markApplicationAsApproved(_ applicationId: UUID) {
//        if let index = applications.firstIndex(where: { $0.id == applicationId }) {
//            applications[index].status = .approved
//            applications[index].approvedAt = Date()
//        }
//    }
//    
//    mutating func disburseLoan(_ applicationId: UUID, emiSchedule: [EMIEntry]) {
//        if let appIndex = applications.firstIndex(where: { $0.id == applicationId }) {
//            applications[appIndex].status = .disbursed
//            applications[appIndex].disbursedAt = Date()
//            
//            let activeLoan = ActiveLoan(
//                id: UUID(),
//                applicationId: applicationId,
//                borrowerId: borrowerId,
//                emiSchedule: emiSchedule,
//                loanStatus: .active,
//                disbursedDate: Date(),
//                expectedClosureDate: Calendar.current.date(byAdding: .month, value: Int(applications[appIndex].loanDuration), to: Date())
//            )
//            activeLoans.append(activeLoan)
//        }
//    }
//    
//    mutating func recordEMIPayment(_ loanId: UUID, emiNumber: Int) {
//        if let loanIndex = activeLoans.firstIndex(where: { $0.id == loanId }) {
//            if let emiIndex = activeLoans[loanIndex].emiSchedule.firstIndex(where: { $0.emiNumber == emiNumber }) {
//                activeLoans[loanIndex].emiSchedule[emiIndex].status = .completed
//                activeLoans[loanIndex].emiSchedule[emiIndex].paidDate = Date()
//            }
//        }
//    }
//    
//    mutating func addNotification(_ notification: BorrowerNotification) {
//        var notif = notification
//        notif = BorrowerNotification(
//            id: notif.id,
//            borrowerId: notif.borrowerId,
//            type: notif.type,
//            title: notif.title,
//            message: notif.message,
//            createdAt: notif.createdAt,
//            isRead: notif.isRead,
//            actionURL: notif.actionURL,
//            metadata: notif.metadata
//        )
//        notifications.append(notif)
//    }
//    
//    mutating func markNotificationAsRead(_ notificationId: UUID) {
//        if let index = notifications.firstIndex(where: { $0.id == notificationId }) {
//            notifications[index].isRead = true
//        }
//    }
//}
//
//// MARK: - Helper Validators
//
//struct BorrowerFlowValidator {
//    static func canStartLoanApplication(_ session: BorrowerSession) -> Bool {
//        session.isOnboardingComplete && session.kycProfile.isComplete
//    }
//    
//    static func canSubmitApplication(_ application: LoanApplication) -> Bool {
//        application.status == .draft &&
//        !application.documents.isEmpty &&
//        application.loanAmount > 0 &&
//        application.loanDuration > 0
//    }
//    
//    static func canPayEMI(_ emi: EMIEntry) -> Bool {
//        emi.status == .pending && emi.dueDate <= Date()
//    }
//    
//    static func canCloseLoan(_ loan: ActiveLoan) -> Bool {
//        loan.loanStatus == .active && loan.totalEMIPending == 0
//    }
//}
