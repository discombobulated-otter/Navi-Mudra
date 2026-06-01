import Foundation

// MARK: - Enums
// All raw values match the ER diagram string constraints exactly.

/// Matches: borrower_sessions.currentOnboardingStep
public enum OnboardingStep: String, Codable, CaseIterable {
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
public enum KYCProfileStatus: String, Codable {
    case pending
    case submitted
    case verified
    case rejected
    case reuploadRequired = "reupload_required"
}

/// Matches: kyc_documents.verificationStatus
/// Aligns with admin KYCVerificationStatus for document-level checks.
public enum KYCDocumentStatus: String, Codable {
    case pending
    case approved
    case rejected
}

/// Matches: loan_products.loanType
/// Extended from old model to include all product types in the ER diagram.
public enum LoanType: String, Codable, CaseIterable {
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
public enum ApplicationStatus: String, Codable {
    case draft
    case submitted
    case underReview  = "under_review"
    case escalated
    case approved
    case rejected
    case disbursed
    case active
    case closed
}

/// Matches: active_loans.loanStatus
public enum ActiveLoanStatus: String, Codable {
    case active
    case prepaid
    case closed
    case npa
}

/// Matches: emi_entries.status
/// Replaces old RepaymentStatus — aligned with ER diagram values.
public enum EMIStatus: String, Codable {
    case upcoming
    case paid
    case overdue
    case partial
}

/// Matches: sanction_letters.status
/// Mirrors admin SanctionLetterStatus exactly.
public enum SanctionLetterStatus: String, Codable {
    case generated
    case sent
    case accepted
    case rejected
    case expired
}

/// Matches: loan_messages.messageType
public enum MessageType: String, Codable {
    case text
    case photo
    case document
}

/// Matches: loan_form_fields.fieldType
public enum FormFieldType: String, Codable {
    case text
    case number
    case select
    case date
    case checkbox
    case textarea
    case document
}

/// Matches: notifications.type
public enum NotificationType: String, Codable {
    case general
    case emiReminder    = "emi_reminder"
    case loanUpdate     = "loan_update"
    case approval
    case rejection
    case disbursement
}
