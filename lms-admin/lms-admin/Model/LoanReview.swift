import Foundation

// MARK: - Officer Review Model

public struct OfficerReview: Codable, Identifiable {
    public let id: UUID
    public let applicationId: UUID
    public let officerId: UUID
    public let riskAssessmentId: UUID
    
    public var status: ReviewStatus = .approved
    public var kycVerificationStatus: KYCVerificationStatus = .pending
    
    public var recommendedAmount: Double
    public var recommendedInterestRate: Double
    public var recommendedTenureMonths: Int
    
    public var officerNotes: String?
    public var reviewedAt: Date?
    
    public var createdAt: Date
    public var updatedAt: Date
    
    public init(
        applicationId: UUID,
        officerId: UUID,
        riskAssessmentId: UUID,
        recommendedAmount: Double,
        recommendedInterestRate: Double,
        recommendedTenureMonths: Int
    ) {
        self.id = UUID()
        self.applicationId = applicationId
        self.officerId = officerId
        self.riskAssessmentId = riskAssessmentId
        self.recommendedAmount = recommendedAmount
        self.recommendedInterestRate = recommendedInterestRate
        self.recommendedTenureMonths = recommendedTenureMonths
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    public var isApproved: Bool {
        status == .approved
    }
    
    public var isRejected: Bool {
        status == .rejected
    }
}

// MARK: - Manager Review Model

public struct ManagerReview: Codable, Identifiable {
    public let id: UUID
    public let applicationId: UUID
    public let managerId: UUID
    public let officerReviewId: UUID
    
    public var decision: ReviewStatus = .approved
    
    public var approvedAmount: Double
    public var approvedInterestRate: Double
    public var approvedTenureMonths: Int
    
    public var remarks: String?
    public var sanctionLetterUrl: URL?
    
    public var reviewedAt: Date?
    public var createdAt: Date
    public var updatedAt: Date
    
    public init(
        applicationId: UUID,
        managerId: UUID,
        officerReviewId: UUID,
        approvedAmount: Double,
        approvedInterestRate: Double,
        approvedTenureMonths: Int
    ) {
        self.id = UUID()
        self.applicationId = applicationId
        self.managerId = managerId
        self.officerReviewId = officerReviewId
        self.approvedAmount = approvedAmount
        self.approvedInterestRate = approvedInterestRate
        self.approvedTenureMonths = approvedTenureMonths
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    public var isApproved: Bool {
        decision == .approved
    }
}

// MARK: - Officer Comment Model

public struct OfficerComment: Codable, Identifiable {
    public let id: UUID
    public let officerId: UUID
    public let applicationId: UUID
    
    public let comment: String
    public let createdAt: Date
    public var updatedAt: Date
    
    public init(
        officerId: UUID,
        applicationId: UUID,
        comment: String
    ) {
        self.id = UUID()
        self.officerId = officerId
        self.applicationId = applicationId
        self.comment = comment
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}
