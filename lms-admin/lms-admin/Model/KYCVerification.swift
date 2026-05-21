import Foundation

// MARK: - KYC Verification Model

public struct KYCVerification: Codable, Identifiable {
    public let id: UUID
    public let borrowerId: UUID
    public let applicationId: UUID?
    
    public var documents: [KYCVerificationDocument] = []
    public var overallStatus: KYCVerificationStatus = .pending
    public var officerAssignedId: UUID?
    
    public var verifiedAt: Date?
    public var createdAt: Date
    public var updatedAt: Date
    
    public var isComplete: Bool {
        !documents.isEmpty && overallStatus == .approved
    }
    
    public var pendingDocuments: [KYCVerificationDocument] {
        documents.filter { $0.verificationStatus == .pending }
    }
    
    public var rejectedDocuments: [KYCVerificationDocument] {
        documents.filter { $0.verificationStatus == .rejected }
    }
    
    public init(borrowerId: UUID) {
        self.id = UUID()
        self.borrowerId = borrowerId
        self.applicationId = nil
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

public struct KYCVerificationDocument: Codable, Identifiable {
    public let id: UUID
    public let documentType: String // "pan", "aadhaar", "salary_slip", etc.
    public let documentUrl: URL
    public let uploadedAt: Date
    
    public var verificationStatus: KYCVerificationStatus = .pending
    public var verifiedBy: UUID?
    public var officerNotes: String?
    public var verifiedAt: Date?
    public var reuploadRequired: Bool = false
    
    public init(documentType: String, documentUrl: URL) {
        self.id = UUID()
        self.documentType = documentType
        self.documentUrl = documentUrl
        self.uploadedAt = Date()
    }
}
