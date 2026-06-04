import Foundation

// MARK: - Loan Application
// Matches: loan_applications table
// Added: loanProductId, assignedOfficerId, assignedManagerId, disbursedAmount,
//        totalInterest, totalRepayment, outstandingBalance, rejectionReason
// Removed: computed EMI properties (now server-calculated and stored in emiAmount etc.)
// Removed: processingFee (lives in loan_products)
// Renamed: loanDuration → tenureMonths; loanAmount → requestedAmount

public struct LoanApplication: Codable, Identifiable {
    public let id: UUID
    public let borrowerId: UUID      // FK → borrower_profiles.id
    public let loanProductId: String   // FK → loan_products.id
    public let loanType: LoanType

    public var status: ApplicationStatus = .draft

    // Assigned by bank — read-only for borrower
    public var assignedOfficerId: UUID?
    public var assignedManagerId: UUID?

    // Borrower-supplied at application time
    public var requestedAmount: Double
    public var tenureMonths: Int

    // Populated after approval/disbursement — read-only for borrower
    public var approvedAmount: Double?
    public var disbursedAmount: Double?
    public var interestRate: Double?
    public var emiAmount: Double?
    public var totalInterest: Double?
    public var totalRepayment: Double?
    public var outstandingBalance: Double?

    public var rejectionReason: String?
    public var remarks: String?
    public var officerRemarks: String?
    public var managerRemarks: String?

    public var documents: [LoanDocument] = []
    public var trackingSteps: [ApplicationTrackStep]?

    public var applicationDate: Date
    public var approvalDate: Date?
    public var disbursementDate: Date?

    public var createdAt: Date
    public var updatedAt: Date

    public init(
        borrowerId: UUID,
        loanProductId: String,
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

    public var isEditable: Bool { status == .draft }
}

// MARK: - Application Track Step
public struct ApplicationTrackStep: Identifiable, Codable {
    public let id: UUID
    public let title: String
    public let description: String
    public let status: StepStatus
    public let date: Date?
    
    public enum StepStatus: String, Codable {
        case completed
        case inProgress
        case pending
    }
    
    public init(title: String, description: String, status: StepStatus, date: Date? = nil) {
        self.id = UUID()
        self.title = title
        self.description = description
        self.status = status
        self.date = date
    }
}

// MARK: - Loan Page Value  (Borrower's dynamic form responses — per page)
// Matches: loan_page_values table

public struct LoanPageValue: Codable, Identifiable {
    public let id: UUID
    public let applicationId: UUID   // FK → loan_applications.id
    public let pageId: String          // FK → loan_form_pages.id
    public var fieldValues: [LoanFieldValue] = []
    public let createdAt: Date

    public init(applicationId: UUID, pageId: String) {
        self.id = UUID()
        self.applicationId = applicationId
        self.pageId = pageId
        self.createdAt = Date()
    }
}

// MARK: - Loan Field Value  (Individual field answer)
// Matches: loan_field_values table

public struct LoanFieldValue: Codable, Identifiable {
    public let id: UUID
    public let loanPageValueId: UUID // FK → loan_page_values.id
    public let fieldId: String         // FK → loan_form_fields.id
    public var value: String
    public var isDocument: Bool = false
    public let createdAt: Date

    public init(loanPageValueId: UUID, fieldId: String, value: String, isDocument: Bool = false) {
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

public struct LoanDocument: Codable, Identifiable {
    public let id: String
    public let applicationId: UUID   // FK → loan_applications.id
    public let documentType: String  // e.g. "Income Proof", "Bank Statement"
    public let name: String
    public let documentUrl: String
    public let uploadedBy: UUID      // FK → users.id

    public let uploadedAt: Date

    public var verified: Bool = false
    public var verifiedBy: UUID?     // FK → bank_employees.id (set by bank)
    public var remarks: String?      // Set by bank

    public init(
        applicationId: UUID,
        documentType: String,
        name: String,
        documentUrl: String,
        uploadedBy: UUID
    ) {
        self.id = UUID().uuidString
        self.applicationId = applicationId
        self.documentType = documentType
        self.name = name
        self.documentUrl = documentUrl
        self.uploadedBy = uploadedBy
        self.uploadedAt = Date()
    }
}

// MARK: - Loan Message
// Matches: loan_messages table
// New model — enables in-app chat between borrower and assigned officer/manager.

public struct LoanMessage: Codable, Identifiable {
    public let id: UUID
    public let applicationId: UUID   // FK → loan_applications.id
    public let senderId: UUID        // FK → users.id

    /// "borrower|officer|manager|admin"
    public let senderRole: String
    public let messageType: MessageType
    public let message: String
    public var attachmentUrls: [String]? // JSON array of URLs

    public let createdAt: Date

    public var isSentByBorrower: Bool { senderRole == "borrower" }
}

// MARK: - Notification
// Matches: notifications table
// Renamed: actionURL → actionUrl; removed: metadata [String:String] → metadata [String:AnyCodable]
// Note: recipientType is always "borrower" on this side; stored for completeness.

public struct BorrowerNotification: Codable, Identifiable {
    public let id: UUID
    public let recipientId: UUID     // FK → users.id

    public let type: NotificationType
    public let title: String
    public let message: String

    public var isRead: Bool = false
    public var readAt: Date?
    public var actionUrl: String?
    public var metadata: [String: String]? // Flat key-value; use for applicationId, loanId, etc.

    public let createdAt: Date

    public mutating func markRead() {
        isRead = true
        readAt = Date()
    }
}
