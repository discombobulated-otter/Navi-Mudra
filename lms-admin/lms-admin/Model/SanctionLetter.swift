import Foundation

// MARK: - Sanction Letter Model

public struct SanctionLetter: Codable, Identifiable {
    public let id: UUID
    public let applicationId: UUID
    public let borrowerId: UUID
    
    public var sanctionAmount: Double
    public var sanctionInterestRate: Double
    public var tenureMonths: Int
    public var monthlyEmi: Double
    public var totalRepayableAmount: Double
    public var processingFee: Double
    
    public var sanctionDate: Date
    public var validUntilDate: Date
    public var status: SanctionLetterStatus = .generated
    
    public var pdfUrl: URL?
    public var sentAt: Date?
    public var acceptedAt: Date?
    
    public var createdAt: Date
    public var updatedAt: Date
    
    public init(
        applicationId: UUID,
        borrowerId: UUID,
        sanctionAmount: Double,
        sanctionInterestRate: Double,
        tenureMonths: Int,
        monthlyEmi: Double,
        totalRepayableAmount: Double,
        processingFee: Double
    ) {
        self.id = UUID()
        self.applicationId = applicationId
        self.borrowerId = borrowerId
        self.sanctionAmount = sanctionAmount
        self.sanctionInterestRate = sanctionInterestRate
        self.tenureMonths = tenureMonths
        self.monthlyEmi = monthlyEmi
        self.totalRepayableAmount = totalRepayableAmount
        self.processingFee = processingFee
        self.sanctionDate = Date()
        self.validUntilDate = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    public var isValid: Bool {
        validUntilDate > Date() && status != .expired
    }
    
    public var isAccepted: Bool {
        status == .accepted && acceptedAt != nil
    }
}
