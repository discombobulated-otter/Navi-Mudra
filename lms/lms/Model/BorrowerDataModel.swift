import Foundation

// MARK: - Enums
// All raw values match the ER diagram string constraints exactly.

/// Matches: borrower_sessions.currentOnboardingStep
enum OnboardingStep: String, Codable, CaseIterable {
    case openApp
    case register
    case verifyOTP
    case setUpProfile
    case uploadKYCDocs
    case kycVerification
    case kycApproved
    case reuploadDocs
}

/// Matches: kyc_profiles.overallStatus
/// NOTE: Distinct from kyc_documents.verificationStatus — do not conflate.
enum KYCProfileStatus: String, Codable {
    case pending
    case submitted
    case verified
    case rejected
    case reuploadRequired = "reupload_required"
}

/// Matches: kyc_documents.verificationStatus
/// Aligns with admin KYCVerificationStatus for document-level checks.
enum KYCDocumentStatus: String, Codable {
    case pending
    case approved
    case rejected
}

/// Matches: loan_products.loanType
/// Extended from old model to include all product types in the ER diagram.
enum LoanType: String, Codable, CaseIterable {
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

/// Matches: loan_applications.status
enum ApplicationStatus: String, Codable {
    case draft
    case submitted
    case underReview  = "under_review"
    case approved
    case rejected
    case disbursed
    case active
    case closed
}

/// Matches: active_loans.loanStatus
enum ActiveLoanStatus: String, Codable {
    case active
    case prepaid
    case closed
    case npa
}

/// Matches: emi_entries.status
/// Replaces old RepaymentStatus — aligned with ER diagram values.
enum EMIStatus: String, Codable {
    case upcoming
    case paid
    case overdue
    case partial
}

/// Matches: sanction_letters.status
/// Mirrors admin SanctionLetterStatus exactly.
enum SanctionLetterStatus: String, Codable {
    case generated
    case sent
    case accepted
    case rejected
    case expired
}

/// Matches: loan_messages.messageType
enum MessageType: String, Codable {
    case text
    case photo
    case document
}

/// Matches: loan_form_fields.fieldType
enum FormFieldType: String, Codable {
    case text
    case number
    case select
    case date
    case checkbox
    case textarea
    case document
}

/// Matches: notifications.type
enum NotificationType: String, Codable {
    case general
    case emiReminder    = "emi_reminder"
    case loanUpdate     = "loan_update"
    case approval
    case rejection
    case disbursement
}


// MARK: - Borrower Profile
// Matches: borrower_profiles table
// Removed: email, phoneNumber (live in users table — fetched via userId)
// Added: gender, occupation, companyName, yearlyIncome, creditScore,
//        addressLine1, addressLine2, assignedLoanOfficerId

struct BorrowerProfile: Codable, Identifiable {
    let id: UUID
    let userId: UUID          // FK → users.id

    var firstName: String
    var lastName: String

    var gender: String?
    var dateOfBirth: Date?

    var panNumber: String?    // unique
    var aadharNumber: String? // unique

    var occupation: String?
    var companyName: String?

    var monthlyIncome: Double?
    var yearlyIncome: Double?
    var existingDebts: Double?
    var creditScore: Int?

    var addressLine1: String?
    var addressLine2: String?
    var city: String?
    var state: String?
    var pincode: String?
    var country: String?

    var assignedLoanOfficerId: UUID? // FK → bank_employees.id (set by bank)

    var createdAt: Date
    var updatedAt: Date

    var fullName: String { "\(firstName) \(lastName)" }

    init(userId: UUID, firstName: String, lastName: String) {
        self.id = UUID()
        self.userId = userId
        self.firstName = firstName
        self.lastName = lastName
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}


// MARK: - KYC Profile
// Matches: kyc_profiles table
// Removed: needsReupload computed from old documents array (now derived from overallStatus)
// Changed: overallStatus type → KYCProfileStatus (richer set of states)

struct KYCProfile: Codable, Identifiable {
    let id: UUID
    let borrowerId: UUID      // FK → borrower_profiles.id — unique (one KYC per borrower)

    var overallStatus: KYCProfileStatus = .pending
    var verifiedAt: Date?
    var officerAssignedId: UUID? // FK → bank_employees.id (set by bank)

    var documents: [KYCDocument] = []

    var createdAt: Date
    var updatedAt: Date

    var isVerified: Bool    { overallStatus == .verified }
    var needsReupload: Bool { overallStatus == .reuploadRequired }

    var pendingDocuments: [KYCDocument] {
        documents.filter { $0.verificationStatus == .pending }
    }

    init(borrowerId: UUID) {
        self.id = UUID()
        self.borrowerId = borrowerId
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}


// MARK: - KYC Document
// Matches: kyc_documents table
// Added: kycProfileId (explicit FK), verifiedAt
// Renamed: documentURL → documentUrl (matches ER + admin model naming)
// Changed: verificationStatus type → KYCDocumentStatus

struct KYCDocument: Codable, Identifiable {
    let id: UUID
    let kycProfileId: UUID    // FK → kyc_profiles.id

    /// "pan|aadhaar|salary_slip|bank_statement|passport|voter_id|driving_license|other"
    let documentType: String
    let documentUrl: URL
    let uploadedAt: Date

    var verificationStatus: KYCDocumentStatus = .pending
    var verifiedBy: UUID?     // FK → bank_employees.id (set by bank)
    var officerNotes: String? // Read-only for borrower
    var reuploadRequired: Bool = false
    var verifiedAt: Date?

    init(kycProfileId: UUID, documentType: String, documentUrl: URL) {
        self.id = UUID()
        self.kycProfileId = kycProfileId
        self.documentType = documentType
        self.documentUrl = documentUrl
        self.uploadedAt = Date()
    }
}


// MARK: - Loan Product  (Read-only — defined by bank admins)
// Matches: loan_products table
// Borrower reads this to browse and select a product; never writes.

struct LoanProduct: Codable, Identifiable {
    let id: UUID
    let name: String
    let loanType: LoanType
    let description: String

    let minimumAmount: Double
    let maximumAmount: Double
    let minimumTenure: Int    // months
    let maximumTenure: Int    // months
    let interestRate: Double  // annual %
    let processingFee: Double // flat or %
    let penaltyRate: Double

    let minimumSalary: Double
    let minimumCreditScore: Int

    let featuresJson: String? // JSON blob — parse client-side as needed
    let isActive: Bool

    let createdAt: Date
    let updatedAt: Date

    // Nested for convenience after fetch — not stored in this table
    var formTemplate: LoanFormTemplate?
    var requiredDocuments: [LoanProductDocument] = []
}

struct LoanProductDocument: Codable, Identifiable {
    let id: UUID
    let loanProductId: UUID   // FK → loan_products.id
    let documentType: String
    let isMandatory: Bool
    let createdAt: Date
}


// MARK: - Loan Form Template  (Read-only — defined by bank admins)
// Matches: loan_form_templates table
// Borrower reads to render the dynamic application form.

struct LoanFormTemplate: Codable, Identifiable {
    let id: UUID
    let loanProductId: UUID   // FK → loan_products.id — unique
    let title: String
    let loanType: LoanType
    var pages: [LoanFormPage] = []
    let createdAt: Date
    let updatedAt: Date
}

struct LoanFormPage: Codable, Identifiable {
    let id: UUID
    let templateId: UUID      // FK → loan_form_templates.id
    let title: String
    let description: String?
    let pageNumber: Int
    var fields: [LoanFormField] = []
    let createdAt: Date
}

struct LoanFormField: Codable, Identifiable {
    let id: UUID
    let pageId: UUID          // FK → loan_form_pages.id
    let label: String
    let fieldKey: String
    let fieldType: FormFieldType
    let isRequired: Bool
    let placeholder: String?
    let optionsJson: String?  // JSON array string for `select` fields
    let defaultValue: String?
    let helpText: String?
    let fieldOrder: Int
    let createdAt: Date

    /// Convenience decoder for select options
    var options: [String]? {
        guard let json = optionsJson,
              let data = json.data(using: .utf8),
              let arr = try? JSONDecoder().decode([String].self, from: data) else { return nil }
        return arr
    }
}


// MARK: - Loan Application
// Matches: loan_applications table
// Added: loanProductId, assignedOfficerId, assignedManagerId, disbursedAmount,
//        totalInterest, totalRepayment, outstandingBalance, rejectionReason
// Removed: computed EMI properties (now server-calculated and stored in emiAmount etc.)
// Removed: processingFee (lives in loan_products)
// Renamed: loanDuration → tenureMonths; loanAmount → requestedAmount

struct LoanApplication: Codable, Identifiable {
    let id: UUID
    let borrowerId: UUID      // FK → borrower_profiles.id
    let loanProductId: UUID   // FK → loan_products.id
    let loanType: LoanType

    var status: ApplicationStatus = .draft

    // Assigned by bank — read-only for borrower
    var assignedOfficerId: UUID?
    var assignedManagerId: UUID?

    // Borrower-supplied at application time
    var requestedAmount: Double
    var tenureMonths: Int

    // Populated after approval/disbursement — read-only for borrower
    var approvedAmount: Double?
    var disbursedAmount: Double?
    var interestRate: Double?
    var emiAmount: Double?
    var totalInterest: Double?
    var totalRepayment: Double?
    var outstandingBalance: Double?

    var rejectionReason: String?  // Read-only for borrower
    var remarks: String?          // Read-only for borrower

    var documents: [LoanDocument] = []

    var applicationDate: Date
    var approvalDate: Date?
    var disbursementDate: Date?
    var closureDate: Date?

    var createdAt: Date
    var updatedAt: Date

    init(
        borrowerId: UUID,
        loanProductId: UUID,
        loanType: LoanType,
        requestedAmount: Double,
        tenureMonths: Int
    ) {
        self.id = UUID()
        self.borrowerId = borrowerId
        self.loanProductId = loanProductId
        self.loanType = loanType
        self.requestedAmount = requestedAmount
        self.tenureMonths = tenureMonths
        self.applicationDate = Date()
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    var isEditable: Bool { status == .draft }
}


// MARK: - Loan Page Value  (Borrower's dynamic form responses — per page)
// Matches: loan_page_values table

struct LoanPageValue: Codable, Identifiable {
    let id: UUID
    let applicationId: UUID   // FK → loan_applications.id
    let pageId: UUID          // FK → loan_form_pages.id
    var fieldValues: [LoanFieldValue] = []
    let createdAt: Date

    init(applicationId: UUID, pageId: UUID) {
        self.id = UUID()
        self.applicationId = applicationId
        self.pageId = pageId
        self.createdAt = Date()
    }
}

// MARK: - Loan Field Value  (Individual field answer)
// Matches: loan_field_values table

struct LoanFieldValue: Codable, Identifiable {
    let id: UUID
    let loanPageValueId: UUID // FK → loan_page_values.id
    let fieldId: UUID         // FK → loan_form_fields.id
    var value: String
    var isDocument: Bool = false
    let createdAt: Date

    init(loanPageValueId: UUID, fieldId: UUID, value: String, isDocument: Bool = false) {
        self.id = UUID()
        self.loanPageValueId = loanPageValueId
        self.fieldId = fieldId
        self.value = value
        self.isDocument = isDocument
        self.createdAt = Date()
    }
}


// MARK: - Loan Document
// Matches: loan_documents table
// Added: name, uploadedBy, verified, verifiedBy, remarks
// Removed: isRequired, submittedWithApplication (handled by loan_product_documents.isMandatory)

struct LoanDocument: Codable, Identifiable {
    let id: UUID
    let applicationId: UUID   // FK → loan_applications.id
    let documentType: String  // e.g. "Income Proof", "Bank Statement"
    let name: String
    let documentUrl: URL
    let uploadedBy: UUID      // FK → users.id

    let uploadedAt: Date

    var verified: Bool = false
    var verifiedBy: UUID?     // FK → bank_employees.id (set by bank)
    var remarks: String?      // Set by bank

    init(
        applicationId: UUID,
        documentType: String,
        name: String,
        documentUrl: URL,
        uploadedBy: UUID
    ) {
        self.id = UUID()
        self.applicationId = applicationId
        self.documentType = documentType
        self.name = name
        self.documentUrl = documentUrl
        self.uploadedBy = uploadedBy
        self.uploadedAt = Date()
    }
}


// MARK: - Sanction Letter  (Read + Accept/Reject only — created by bank)
// Matches: sanction_letters table
// Mirrors admin SanctionLetter exactly; borrower cannot create, only act on.

struct SanctionLetter: Codable, Identifiable {
    let id: UUID
    let applicationId: UUID   // FK → loan_applications.id
    let borrowerId: UUID      // FK → borrower_profiles.id

    let sanctionAmount: Double
    let sanctionInterestRate: Double
    let tenureMonths: Int
    let monthlyEmi: Double
    let totalRepayableAmount: Double
    let processingFee: Double

    let sanctionDate: Date
    let validUntilDate: Date

    var status: SanctionLetterStatus
    var pdfUrl: URL?
    var sentAt: Date?
    var acceptedAt: Date?

    let createdAt: Date

    var isValid: Bool       { validUntilDate > Date() && status != .expired }
    var isAccepted: Bool    { status == .accepted && acceptedAt != nil }
    var isPendingAction: Bool { status == .sent && isValid }
}


// MARK: - Active Loan
// Matches: active_loans table
// Changed: loanStatus type → ActiveLoanStatus (added prepaid, npa)
// Added: disbursedAmount, totalRepaidAmount

struct ActiveLoan: Codable, Identifiable {
    let id: UUID
    let applicationId: UUID   // FK → loan_applications.id
    let borrowerId: UUID      // FK → borrower_profiles.id

    var loanStatus: ActiveLoanStatus = .active
    var disbursedAmount: Double
    var disbursedDate: Date
    var expectedClosureDate: Date?
    var actualClosureDate: Date?
    var totalRepaidAmount: Double = 0

    var emiSchedule: [EMIEntry] = []

    let createdAt: Date

    var totalEMIsPaid: Int    { emiSchedule.filter { $0.status == .paid }.count }
    var totalEMIsPending: Int { emiSchedule.filter { $0.status == .upcoming || $0.status == .partial }.count }
    var totalEMIsOverdue: Int { emiSchedule.filter { $0.status == .overdue }.count }
    var hasOverdueEMIs: Bool  { totalEMIsOverdue > 0 }

    var nextDueEMI: EMIEntry? {
        emiSchedule
            .filter { $0.status == .upcoming || $0.status == .partial || $0.status == .overdue }
            .min { $0.dueDate < $1.dueDate }
    }

    var totalOutstandingAmount: Double {
        emiSchedule
            .filter { $0.status != .paid }
            .reduce(0) { $0 + $1.pendingAmount + $1.lateFee }
    }
}


// MARK: - EMI Entry
// Matches: emi_entries table
// Changed: status type → EMIStatus (upcoming|paid|overdue|partial)
// Added: paidAmount, pendingAmount, transactionId, lateFee
// Removed: penaltyCharges (renamed to lateFee to match ER)

struct EMIEntry: Codable, Identifiable {
    let id: UUID
    let loanId: UUID          // FK → active_loans.id
    let emiNumber: Int
    let dueDate: Date
    let amount: Double        // Total scheduled EMI
    let principalAmount: Double
    let interestAmount: Double

    var paidAmount: Double = 0
    var pendingAmount: Double   // = amount - paidAmount for partial; 0 when paid
    var paidDate: Date?
    var transactionId: String?
    var status: EMIStatus = .upcoming
    var lateFee: Double = 0

    let createdAt: Date

    init(
        loanId: UUID,
        emiNumber: Int,
        dueDate: Date,
        amount: Double,
        principalAmount: Double,
        interestAmount: Double
    ) {
        self.id = UUID()
        self.loanId = loanId
        self.emiNumber = emiNumber
        self.dueDate = dueDate
        self.amount = amount
        self.principalAmount = principalAmount
        self.interestAmount = interestAmount
        self.pendingAmount = amount
        self.createdAt = Date()
    }

    var totalAmountDue: Double { pendingAmount + lateFee }
    var isOverdue: Bool        { status == .overdue }
}


// MARK: - Loan Message
// Matches: loan_messages table
// New model — enables in-app chat between borrower and assigned officer/manager.

struct LoanMessage: Codable, Identifiable {
    let id: UUID
    let applicationId: UUID   // FK → loan_applications.id
    let senderId: UUID        // FK → users.id

    /// "borrower|officer|manager|admin"
    let senderRole: String
    let messageType: MessageType
    let message: String
    var attachmentUrls: [String]? // JSON array of URLs

    let createdAt: Date

    var isSentByBorrower: Bool { senderRole == "borrower" }
}


// MARK: - Notification
// Matches: notifications table
// Renamed: actionURL → actionUrl; removed: metadata [String:String] → metadata [String:AnyCodable]
// Note: recipientType is always "borrower" on this side; stored for completeness.

struct BorrowerNotification: Codable, Identifiable {
    let id: UUID
    let recipientId: UUID     // FK → users.id

    let type: NotificationType
    let title: String
    let message: String

    var isRead: Bool = false
    var readAt: Date?
    var actionUrl: String?
    var metadata: [String: String]? // Flat key-value; use for applicationId, loanId, etc.

    let createdAt: Date

    mutating func markRead() {
        isRead = true
        readAt = Date()
    }
}


// MARK: - Support Ticket
// Matches: support_tickets table
// New model — not present in old borrower model.

struct SupportTicket: Codable, Identifiable {
    let id: UUID
    let userId: UUID          // FK → users.id

    var title: String
    var description: String
    var screenshots: [String]? // JSON array of image URLs
    var resolved: Bool = false

    let createdAt: Date

    init(userId: UUID, title: String, description: String, screenshots: [String]? = nil) {
        self.id = UUID()
        self.userId = userId
        self.title = title
        self.description = description
        self.screenshots = screenshots
        self.createdAt = Date()
    }
}


// MARK: - Borrower Session
// Matches: borrower_sessions table
// Removed: profile embedded in session (profile is a separate fetch → BorrowerProfile)
// Removed: kycProfile embedded (separate fetch → KYCProfile)
// Added: deviceId, expiresAt (match DB columns)
// Local aggregated state (applications, loans, notifications) remains for
// in-memory session management on the client; not stored in this table.

struct BorrowerSession: Codable, Identifiable {
    let id: UUID
    let borrowerId: UUID      // FK → borrower_profiles.id

    var deviceId: String
    var sessionToken: String?
    var isLoggedIn: Bool = false

    var currentOnboardingStep: OnboardingStep?
    var isOnboardingComplete: Bool = false

    let createdAt: Date
    var lastActivityAt: Date
    var expiresAt: Date?

    // ── Client-side aggregated state (fetched, not persisted here) ──────────
    var profile: BorrowerProfile?
    var kycProfile: KYCProfile?
    var applications: [LoanApplication] = []
    var activeLoans: [ActiveLoan] = []
    var notifications: [BorrowerNotification] = []
    // ────────────────────────────────────────────────────────────────────────

    var unreadNotificationCount: Int {
        notifications.filter { !$0.isRead }.count
    }

    var canApplyForLoan: Bool {
        isOnboardingComplete && (kycProfile?.isVerified ?? false)
    }

    var currentApplication: LoanApplication? {
        applications.first { $0.status == .draft || $0.status == .submitted }
    }

    var activeLoansRequiringPayment: [ActiveLoan] {
        activeLoans.filter { $0.nextDueEMI != nil }
    }

    init(borrowerId: UUID, deviceId: String) {
        self.id = UUID()
        self.borrowerId = borrowerId
        self.deviceId = deviceId
        self.createdAt = Date()
        self.lastActivityAt = Date()
    }

    mutating func completeOnboarding() {
        isOnboardingComplete = true
        currentOnboardingStep = nil
        lastActivityAt = Date()
    }

    mutating func markNotificationRead(_ notificationId: UUID) {
        guard let index = notifications.firstIndex(where: { $0.id == notificationId }) else { return }
        notifications[index].markRead()
    }
}


// MARK: - Borrower Flow Validator

struct BorrowerFlowValidator {

    /// Borrower can start a loan application only after onboarding is complete and KYC is verified.
    static func canStartLoanApplication(_ session: BorrowerSession) -> Bool {
        session.isOnboardingComplete && (session.kycProfile?.isVerified ?? false)
    }

    /// Application must be in draft with an amount and tenure to be submittable.
    static func canSubmitApplication(_ application: LoanApplication) -> Bool {
        application.status == .draft
            && application.requestedAmount > 0
            && application.tenureMonths > 0
            && !application.documents.isEmpty
    }

    /// Borrower can pay an EMI if it is upcoming, partial, or overdue and has a pending balance.
    static func canPayEMI(_ emi: EMIEntry) -> Bool {
        (emi.status == .upcoming || emi.status == .partial || emi.status == .overdue)
            && emi.pendingAmount > 0
    }

    /// Borrower can accept a sanction letter only while it is sent and still valid.
    static func canAcceptSanctionLetter(_ letter: SanctionLetter) -> Bool {
        letter.status == .sent && letter.isValid
    }

    /// A loan can be marked closed only when active and all EMIs are paid.
    static func canCloseLoan(_ loan: ActiveLoan) -> Bool {
        loan.loanStatus == .active
            && loan.totalEMIsPending == 0
            && !loan.hasOverdueEMIs
    }
}
