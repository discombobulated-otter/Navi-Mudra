import Foundation

// MARK: - Risk Assessment Model

public struct RiskAssessment: Codable, Identifiable {
    public let id: UUID
    public let applicationId: UUID
    public let borrowerId: UUID
    
    public var creditScore: Int
    public var existingLoans: Int
    public var monthlyIncome: Double
    public var existingDebts: Double
    
    public var eligibilityScore: Double // 0-100
    public var riskLevel: RiskLevel
    public var riskFactors: [String] = []
    
    public var assessedBy: UUID?
    public var assessedAt: Date?
    
    public var createdAt: Date
    public var updatedAt: Date
    
    public init(
        applicationId: UUID,
        borrowerId: UUID,
        creditScore: Int,
        existingLoans: Int,
        monthlyIncome: Double,
        existingDebts: Double
    ) {
        self.id = UUID()
        self.applicationId = applicationId
        self.borrowerId = borrowerId
        self.creditScore = creditScore
        self.existingLoans = existingLoans
        self.monthlyIncome = monthlyIncome
        self.existingDebts = existingDebts
        self.eligibilityScore = 0
        self.riskLevel = .medium
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    public mutating func calculateRiskLevel() {
        let debtToIncomeRatio = monthlyIncome > 0 ? existingDebts / monthlyIncome : 0
        let creditFactor = Double(creditScore) / 900.0 // Normalize credit score
        
        eligibilityScore = (creditFactor * 40) + (max(0, 1 - debtToIncomeRatio) * 60)
        
        if eligibilityScore >= 80 && creditScore >= 750 {
            riskLevel = .low
        } else if eligibilityScore >= 60 && creditScore >= 650 {
            riskLevel = .medium
        } else if eligibilityScore >= 40 && creditScore >= 550 {
            riskLevel = .high
        } else {
            riskLevel = .veryHigh
        }
        
        // Identify risk factors
        riskFactors.removeAll()
        if creditScore < 650 {
            riskFactors.append("Low credit score")
        }
        if debtToIncomeRatio > 0.5 {
            riskFactors.append("High debt-to-income ratio")
        }
        if existingLoans > 2 {
            riskFactors.append("Multiple existing loans")
        }
    }
}
