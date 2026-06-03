import Foundation
import SwiftUI

// MARK: - Reports Models

public struct ReportsResponseData: Codable {
    public let portfolioHealth: PortfolioHealthData
    public let officerPerformance: OfficerPerformanceData
    public let disbursementRevenue: DisbursementRevenueData
}

// MARK: - Portfolio Health Models

public struct PortfolioHealthData: Codable {
    public let activeLoansCount: Int
    public let totalOutstanding: Double
    public let npaRate: Double
    public let loansAtRisk: Int
    public let delinquencyAging: [DelinquencyAgingBucket]
    public let riskDistribution: [RiskDistributionSegment]
    public let migrations: [RiskMigrationRow]
}

public struct DelinquencyAgingBucket: Codable, Identifiable {
    public var id: String { bucket }
    public let bucket: String
    public let count: Int
    public let amount: Double
    
    public var color: Color {
        let cleanBucket = bucket.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if cleanBucket.contains("current") {
            return .green
        } else if cleanBucket.contains("1-30") {
            return .yellow
        } else if cleanBucket.contains("31-60") {
            return .orange
        } else if cleanBucket.contains("61-90") {
            return .red
        } else {
            return Color(red: 0.5, green: 0, blue: 0) // 90+ Days
        }
    }
}

public struct RiskDistributionSegment: Codable, Identifiable {
    public var id: String { type }
    public let type: String
    public let count: Int
    public let amount: Double
    
    public var color: Color {
        let cleanType = type.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if cleanType.contains("low") {
            return .green
        } else if cleanType.contains("medium") {
            return .yellow
        } else if cleanType.contains("high") {
            return .red
        } else {
            return .secondary
        }
    }
}

public struct RiskMigrationRow: Codable, Identifiable {
    public var id: String { grade }
    public let grade: String
    public let lastMonth: Double
    public let thisMonth: Double
    public let change: Double
}

// MARK: - Officer Performance Models

public struct OfficerPerformanceData: Codable {
    public let avgTAT: Double
    public let totalAppsProcessed: Int
    public let sendBackRate: Double
    public let leaderboard: [OfficerLeaderboardRow]
}

public struct OfficerLeaderboardRow: Codable, Identifiable {
    public var id: String { name }
    public let name: String
    public let assigned: Int
    public let closed: Int
    public let avgTAT: Double
    public let approvalRate: Double
    public let sendBackRate: Double
    public let approvedCount: Int
    public let rejectedCount: Int
    public let sentBackCount: Int
    public let totalAmount: Double
}

// MARK: - Disbursement & Revenue Models

public struct DisbursementRevenueData: Codable {
    public let disbursedThisMonth: Double
    public let targetAchievementMTD: Double
    public let expectedInterestRevenue: Double
    public let momGrowth: Double
    public let monthlyTrends: [MonthlyTrendRow]
    public let typeBreakdown: [TypeBreakdownRow]
}

public struct MonthlyTrendRow: Codable, Identifiable {
    public var id: String { month }
    public let month: String
    public let amount: Double
    public let interest: Double
    public let fees: Double
}

public struct TypeBreakdownRow: Codable, Identifiable {
    public var id: String { type }
    public let type: String
    public let amount: Double
}
