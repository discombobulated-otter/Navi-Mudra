import Foundation

// =====================================================
// MARK: - USERS
// =====================================================

/// Base authenticated borrower user
/// Mirrors `users` table from backend
struct BorrowerUser: Codable, Identifiable {
	
	/// Primary UUID
	let id: String
	
	/// Login email
	let email: String
	
	/// Login phone number
	let phoneNumber: String
	
	/// Account active status
	let isActive: Bool
	
	/// Account creation timestamp
	let createdAt: Date
	
	/// Last updated timestamp
	let updatedAt: Date
}

// =====================================================
// MARK: - BORROWER PROFILE
// =====================================================

/// Main borrower profile data
/// Mirrors `borrower_profiles`
struct BorrowerProfile: Codable, Identifiable {
	
	/// Profile UUID
	let id: String
	
	/// FK -> users.id
	let userId: String
	
	// MARK: Personal Info
	
	let firstName: String
	
	let lastName: String
	
	let gender: String?
	
	let dateOfBirth: Date?
	
	// MARK: Identity Documents
	
	let panNumber: String?
	
	let aadharNumber: String?
	
	// MARK: Employment
	
	let occupation: String?
	
	let companyName: String?
	
	// MARK: Financial Data
	
	let monthlyIncome: Double?
	
	let yearlyIncome: Double?
	
	let existingDebts: Double?
	
	let creditScore: Int?
	
	// MARK: Address
	
	let addressLine1: String?
	
	let addressLine2: String?
	
	let city: String?
	
	let state: String?
	
	let pincode: String?
	
	let country: String?
	
	// MARK: Bank Assignment
	
	/// Assigned officer from bank side
	let assignedLoanOfficerId: String?
	
	// MARK: Metadata
	
	let createdAt: Date
	
	let updatedAt: Date
}

// =====================================================
// MARK: - KYC
// =====================================================

/// Overall borrower KYC profile
/// Mirrors `kyc_profiles`
struct BorrowerKYCProfile: Codable, Identifiable {
	
	let id: String
	
	/// FK -> borrower_profiles.id
	let borrowerId: String
	
	/// pending|submitted|verified|rejected
	let overallStatus: String
	
	let verifiedAt: Date?
	
	/// Assigned verifier officer
	let officerAssignedId: String?
	
	let createdAt: Date
	
	let updatedAt: Date
}

/// Individual uploaded KYC document
/// Mirrors `kyc_documents`
struct BorrowerKYCDocument: Codable, Identifiable {
	
	let id: String
	
	/// FK -> kyc_profiles.id
	let kycProfileId: String
	
	/// pan|aadhaar|salary_slip etc
	let documentType: String
	
	/// Cloud storage URL
	let documentUrl: String
	
	let uploadedAt: Date
	
	/// pending|approved|rejected
	let verificationStatus: String
	
	/// Officer comments if rejected
	let officerNotes: String?
	
	let reuploadRequired: Bool
	
	let verifiedAt: Date?
}

// =====================================================
// MARK: - LOAN PRODUCTS
// =====================================================

/// Loan product visible to borrower
/// Mirrors `loan_products`
struct BorrowerLoanProduct: Codable, Identifiable {
	
	let id: String
	
	let name: String
	
	/// personal|home|vehicle etc
	let loanType: String
	
	let description: String?
	
	// MARK: Loan Limits
	
	let minimumAmount: Double
	
	let maximumAmount: Double
	
	let minimumTenure: Int
	
	let maximumTenure: Int
	
	// MARK: Rates
	
	let interestRate: Double
	
	let processingFee: Double
	
	let penaltyRate: Double
	
	// MARK: Eligibility
	
	let minimumSalary: Double?
	
	let minimumCreditScore: Int?
	
	// MARK: Product Features
	
	let features: [String: String]?
	
	let isActive: Bool
	
	let createdAt: Date
	
	let updatedAt: Date
}

// =====================================================
// MARK: - LOAN APPLICATIONS
// =====================================================

/// Borrower submitted loan application
/// Mirrors `loan_applications`
struct BorrowerLoanApplication: Codable, Identifiable {
	
	let id: String
	
	/// FK -> borrower_profiles.id
	let borrowerId: String
	
	/// FK -> loan_products.id
	let loanProductId: String
	
	let loanType: String
	
	/// draft|submitted|approved etc
	let status: String
	
	// MARK: Financials
	
	let requestedAmount: Double
	
	let approvedAmount: Double?
	
	let disbursedAmount: Double?
	
	let interestRate: Double?
	
	let tenureMonths: Int?
	
	let emiAmount: Double?
	
	let totalInterest: Double?
	
	let totalRepayment: Double?
	
	let outstandingBalance: Double?
	
	// MARK: Lifecycle Dates
	
	let applicationDate: Date?
	
	let approvalDate: Date?
	
	let disbursementDate: Date?
	
	let closureDate: Date?
	
	// MARK: Bank Feedback
	
	let rejectionReason: String?
	
	let remarks: String?
	
	// MARK: Metadata
	
	let createdAt: Date
	
	let updatedAt: Date
}

// =====================================================
// MARK: - FORM VALUES
// =====================================================

/// Stores page-level form state
/// Mirrors `loan_page_values`
struct BorrowerLoanPageValue: Codable, Identifiable {
	
	let id: String
	
	let applicationId: String
	
	let pageId: String
	
	let createdAt: Date
}

/// Stores individual field values
/// Mirrors `loan_field_values`
struct BorrowerLoanFieldValue: Codable, Identifiable {
	
	let id: String
	
	let loanPageValueId: String
	
	let fieldId: String
	
	/// Actual entered value
	let value: String
	
	/// Whether value represents uploaded document
	let isDocument: Bool
	
	let createdAt: Date
}

// =====================================================
// MARK: - LOAN DOCUMENTS
// =====================================================

/// Uploaded loan-related documents
/// Mirrors `loan_documents`
struct BorrowerLoanDocument: Codable, Identifiable {
	
	let id: String
	
	let applicationId: String
	
	let documentType: String
	
	let name: String
	
	let documentUrl: String
	
	let uploadedBy: String
	
	let uploadedAt: Date
	
	let verified: Bool
	
	let remarks: String?
}

// =====================================================
// MARK: - SANCTION LETTERS
// =====================================================

/// Final sanction issued by bank
/// Mirrors `sanction_letters`
struct BorrowerSanctionLetter: Codable, Identifiable {
	
	let id: String
	
	let applicationId: String
	
	let borrowerId: String
	
	// MARK: Approved Terms
	
	let sanctionAmount: Double
	
	let sanctionInterestRate: Double
	
	let tenureMonths: Int
	
	let monthlyEmi: Double
	
	let totalRepayableAmount: Double
	
	let processingFee: Double
	
	// MARK: Dates
	
	let sanctionDate: Date
	
	let validUntilDate: Date
	
	// MARK: Status
	
	let status: String
	
	/// PDF storage URL
	let pdfUrl: String?
	
	let sentAt: Date?
	
	let acceptedAt: Date?
	
	let createdAt: Date
}

// =====================================================
// MARK: - ACTIVE LOANS
// =====================================================

/// Active disbursed borrower loan
/// Mirrors `active_loans`
struct BorrowerActiveLoan: Codable, Identifiable {
	
	let id: String
	
	let applicationId: String
	
	let borrowerId: String
	
	/// active|closed|prepaid|npa
	let loanStatus: String
	
	let disbursedAmount: Double
	
	let disbursedDate: Date
	
	let expectedClosureDate: Date?
	
	let actualClosureDate: Date?
	
	let totalRepaidAmount: Double
	
	let createdAt: Date
}

// =====================================================
// MARK: - EMI
// =====================================================

/// Individual EMI payment row
/// Mirrors `emi_entries`
struct BorrowerEMIEntry: Codable, Identifiable {
	
	let id: String
	
	let loanId: String
	
	let emiNumber: Int
	
	let dueDate: Date
	
	let amount: Double
	
	let principalAmount: Double
	
	let interestAmount: Double
	
	let paidAmount: Double
	
	let pendingAmount: Double
	
	let paidDate: Date?
	
	let transactionId: String?
	
	/// upcoming|paid|partial|overdue
	let status: String
	
	let lateFee: Double
	
	let createdAt: Date
}

// =====================================================
// MARK: - MESSAGES
// =====================================================

/// Borrower-bank communication thread
/// Mirrors `loan_messages`
struct BorrowerLoanMessage: Codable, Identifiable {
	
	let id: String
	
	let applicationId: String
	
	let senderId: String
	
	let senderRole: String
	
	/// text|photo|document
	let messageType: String
	
	let message: String
	
	let attachmentUrls: [String]?
	
	let createdAt: Date
}

// =====================================================
// MARK: - NOTIFICATIONS
// =====================================================

/// Push/in-app notification
/// Mirrors `notifications`
struct BorrowerNotification: Codable, Identifiable {
	
	let id: String
	
	let recipientId: String
	
	let recipientType: String
	
	/// emi_reminder|approval etc
	let type: String
	
	let title: String
	
	let message: String
	
	let isRead: Bool
	
	let readAt: Date?
	
	let actionUrl: String?
	
	let metadata: [String: String]?
	
	let createdAt: Date
}

// =====================================================
// MARK: - SUPPORT
// =====================================================

/// Borrower support/help ticket
/// Mirrors `support_tickets`
struct BorrowerSupportTicket: Codable, Identifiable {
	
	let id: String
	
	let userId: String
	
	let title: String
	
	let description: String
	
	let screenshots: [String]?
	
	let resolved: Bool
	
	let createdAt: Date
}

// =====================================================
// MARK: - SESSION
// =====================================================

/// Borrower authentication session
/// Mirrors `borrower_sessions`
struct BorrowerSession: Codable, Identifiable {
	
	let id: String
	
	let borrowerId: String
	
	let deviceId: String
	
	let sessionToken: String
	
	let isLoggedIn: Bool
	
	/// onboarding step tracker
	let currentOnboardingStep: String?
	
	let isOnboardingComplete: Bool
	
	let createdAt: Date
	
	let lastActivityAt: Date
	
	let expiresAt: Date
	
}
