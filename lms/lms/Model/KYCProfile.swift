import Foundation

// MARK: - KYC Profile
// Matches: kyc_profiles table
// Removed: needsReupload computed from old documents array (now derived from overallStatus)
// Changed: overallStatus type → KYCProfileStatus (richer set of states)

public struct KYCProfile: Codable, Identifiable {
    public let id: UUID
    public let borrowerId: UUID      // FK → borrower_profiles.id — unique (one KYC per borrower)

    public var overallStatus: KYCProfileStatus = .pending
    public var verifiedAt: Date?
    public var officerAssignedId: UUID? // FK → bank_employees.id (set by bank)

    public var documents: [KYCDocument] = []

    public var createdAt: Date
    public var updatedAt: Date

    public var isVerified: Bool    { overallStatus == .verified }
    public var needsReupload: Bool { overallStatus == .reuploadRequired }

    public var pendingDocuments: [KYCDocument] {
        documents.filter { $0.verificationStatus == .pending }
    }

    public init(borrowerId: UUID) {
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

public struct KYCDocument: Codable, Identifiable {
    public let id: UUID
    public let kycProfileId: UUID    // FK → kyc_profiles.id

    /// "pan|aadhaar|salary_slip|bank_statement|passport|voter_id|driving_license|other"
    public let documentType: String
    public let documentUrl: URL
    public let uploadedAt: Date

    public var verificationStatus: KYCDocumentStatus = .pending
    public var verifiedBy: UUID?     // FK → bank_employees.id (set by bank)
    public var officerNotes: String? // Read-only for borrower
    public var reuploadRequired: Bool = false
    public var verifiedAt: Date?

    public init(kycProfileId: UUID, documentType: String, documentUrl: URL) {
        self.id = UUID()
        self.kycProfileId = kycProfileId
        self.documentType = documentType
        self.documentUrl = documentUrl
        self.uploadedAt = Date()
    }
}
