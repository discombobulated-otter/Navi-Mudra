import Foundation
import SwiftUI

// MARK: - Loan Officer ViewModel
// Connects the Loan Officer UI to the global BankDataStore.

@Observable
class LoanOfficerViewModel {
    
    // Reference to the shared data store
    private let dataStore: BankDataStore
    
    // The currently logged-in loan officer
    var officer: BankEmployee
    
    // MARK: - Initializer
    
    init(officer: BankEmployee, dataStore: BankDataStore) {
        self.officer = officer
        self.dataStore = dataStore
    }
    
    // MARK: - Computed Properties
    
    // All applications assigned to this officer
    var rawApplications: [ApplicationSummary] {
        dataStore.applications.filter { $0.assignedOfficerId == officer.id }
    }
    
    // Mapped applications for the UI
    var applications: [LOLoanApplication] {
        rawApplications.map { appSummary in
            
            // Try to find a real borrower profile or mock one
            let borrower = LOBorrower(
                name: appSummary.borrowerName,
                phone: "+91 98765 43210", // Mocked for now
                email: "\(appSummary.borrowerName.lowercased().replacingOccurrences(of: " ", with: "."))@email.com",
                address: "Sample Address, City",
                employment: "Professional",
                employer: "Sample Company",
                monthlyIncome: "₹85,000",
                yearsEmployed: 5
            )
            
            // Map loan type
            let loanType: LOLoanType
            switch appSummary.loanType.lowercased() {
            case "home": loanType = .homeLoan
            case "personal": loanType = .personalLoan
            case "business": loanType = .businessLoan
            case "vehicle": loanType = .carLoan
            case "education": loanType = .educationLoan
            default: loanType = .personalLoan
            }
            
            // Map stage based on status
            var stage: ApplicationStage = .riskReview
            switch appSummary.status {
            case "kyc_pending": stage = .kycPending
            case "under_review": stage = .riskReview // If under manager review, it left officer's queue, but we might still show it as processing or we filter it.
            case "approved": stage = .approved
            case "rejected": stage = .rejected
            case "sanctioned": stage = .sanctioned
            case "disbursed": stage = .disbursed
            default: stage = .riskReview
            }
            
            // If the officer has already submitted a review, they are waiting for manager
            let officerReview = dataStore.officerReviews.first(where: { $0.applicationId == appSummary.id })
            if let review = officerReview {
                if review.status == .approved {
                    stage = .approved // Showing as approved by officer
                } else if review.status == .rejected {
                    stage = .rejected
                }
            }
            
            // Risk profile
            let riskAssessment = dataStore.riskAssessments.first(where: { $0.applicationId == appSummary.id })
            let riskLevelRaw = riskAssessment?.riskLevel ?? .medium
            
            let riskLevel: LORiskLevel
            switch riskLevelRaw {
            case .low: riskLevel = .low
            case .medium: riskLevel = .medium
            case .high, .veryHigh: riskLevel = .high
            }
            
            let riskProfile = LORiskProfile(
                creditScore: riskAssessment?.creditScore ?? 700,
                incomeStability: "Stable",
                repaymentHistory: "Good",
                debtToIncomeRatio: 0.35,
                existingLoans: riskAssessment?.existingLoans ?? 0,
                riskScore: 50,
                maxEligibleAmount: "₹\(appSummary.requestedAmount * 1.5)",
                recommendedTenure: "20 Years"
            )
            
            // Code generation
            let year = Calendar.current.component(.year, from: appSummary.submittedDate)
            let code = String(format: "%04d", abs(appSummary.id.hashValue) % 10000)
            let appCode = "LN-\(year)-\(code)"
            
            return LOLoanApplication(
                id: appCode,
                borrower: borrower,
                loanType: loanType,
                amount: ManagerViewModel.formatIndianAmount(appSummary.requestedAmount),
                amountValue: appSummary.requestedAmount,
                stage: stage,
                risk: riskLevel,
                submissionDate: appSummary.submittedDate,
                tenure: "20 Years", // Defaulting for now
                interestRate: "9.5%",
                documents: loMakeSampleDocuments(scenario: Int(appSummary.requestedAmount) % 5), // Using mock documents for UI demo
                riskProfile: riskProfile,
                emiRecords: [],
                queries: [],
                officerRemarks: officerReview?.officerNotes ?? "",
                recommendedRate: officerReview != nil ? "\(officerReview!.recommendedInterestRate)%" : nil
            )
        }
    }
    
    // Overdue alerts
    var overdueAlerts: [(LOLoanApplication, LOEMIRecord)] {
        // Just mocking empty for now since emiRecords are empty above
        []
    }
    
    public var unreadNotificationCount: Int {
        let pendingTasks = dataStore.loanProcessingTasks.filter { $0.status == "pending" }.count
        return pendingTasks
    }
    
    // MARK: - Analytics (Backend Connected)
    
    public var monthlyDisbursementTarget: Double = 0.0 // In Crores (e.g. 10.0)
    public var monthlyDisbursementReached: Double = 0.0 // In Crores (e.g. 8.4)
    public var disbursementTargetProgress: Double {
        guard monthlyDisbursementTarget > 0 else { return 0.0 }
        return monthlyDisbursementReached / monthlyDisbursementTarget
    }
    
    public var kycApprovalRate: Double = 0.0 // Percentage
    public var avgUnderwriteTime: Double = 0.0 // In Days
    public var collectionEfficiency: Double = 0.0 // Percentage
    public var overdueRecovery: Double = 0.0 // Percentage
    public var nplRatio: Double = 0.0 // Percentage
    
    public struct LORecentActivity: Identifiable {
        public let id = UUID()
        public let title: String
        public let subtitle: String
        public let icon: String
        public let color: Color
    }
    
    public var recentActivities: [LORecentActivity] = []
    
    // MARK: - Actions
    
    // Submits the officer's recommendation and forwards to the Manager
    func submitOfficerReview(applicationIdCode: String, isApproved: Bool, remarks: String, recommendedRate: Double) {
        // Find the actual application ID by matching the code we generated
        guard let application = rawApplications.first(where: { appSummary in
            let year = Calendar.current.component(.year, from: appSummary.submittedDate)
            let code = String(format: "%04d", abs(appSummary.id.hashValue) % 10000)
            let appCode = "LN-\(year)-\(code)"
            return appCode == applicationIdCode
        }) else { return }
        
        let riskAssessmentId = dataStore.riskAssessments.first(where: { $0.applicationId == application.id })?.id ?? UUID()
        
        // 1. Create the Officer Review
        let _ = dataStore.createOfficerReview(
            applicationId: application.id,
            officerId: officer.id,
            riskAssessmentId: riskAssessmentId,
            recommendedAmount: application.requestedAmount,
            recommendedInterestRate: recommendedRate,
            recommendedTenureMonths: 240
        )
        
        // Update review status
        if let review = dataStore.getOfficerReview(applicationId: application.id) {
            try? dataStore.updateOfficerReview(
                reviewId: review.id,
                status: isApproved ? .sendToManager : .rejected,
                notes: remarks
            )
        }
        
        // 2. Update Application Status so it appears in Manager's Pending Approvals
        if let idx = dataStore.applications.firstIndex(where: { $0.id == application.id }) {
            dataStore.applications[idx].status = "under_review"
            // Ensure the manager ID is set to this officer's manager
            if let managerId = officer.managerId {
                dataStore.applications[idx].assignedManagerId = managerId
            }
            dataStore.applications[idx].lastUpdated = Date()
        }
    }
    // MARK: - Mock Data Seeding

    static func seedMockData(for officer: BankEmployee, in dataStore: BankDataStore) {
        guard dataStore.applications.filter({ $0.assignedOfficerId == officer.id }).isEmpty else { return }

        func daysAgo(_ n: Int) -> Date {
            Calendar.current.date(byAdding: .day, value: -n, to: Date()) ?? Date()
        }

        let borrowerIds = (0..<8).map { _ in UUID() }

        let seeds: [(name: String, type: String, amount: Double, status: String, creditScore: Int, income: Double, debts: Double, existingLoans: Int)] = [
            ("Rahul Sharma",   "home",      1_500_000, "kyc_pending",   742, 120_000, 15_000, 1),
            ("Ananya Singh",   "business",    850_000, "under_review",  618, 250_000, 60_000, 3),
            ("Rohit Verma",    "personal",    420_000, "approved",      790,  85_000,  8_000, 0),
            ("Priya Mehta",    "home",      2_500_000, "kyc_pending",   710, 180_000, 40_000, 1),
            ("Karan Patel",    "vehicle",     780_000, "under_review",  695, 150_000, 35_000, 2),
            ("Meera Nair",     "education", 1_200_000, "approved",      810,  95_000,  5_000, 0),
            ("Vijay Krishnan", "personal",    350_000, "rejected",      580,  55_000, 22_000, 4),
            ("Sonal Gupta",    "home",      3_200_000, "kyc_pending",   725, 200_000, 50_000, 1),
        ]

        let submittedDays = [5, 8, 15, 3, 10, 20, 25, 2]

        for (i, seed) in seeds.enumerated() {
            let appId = UUID()
            let submitted = daysAgo(submittedDays[i])
            let app = ApplicationSummary(
                id: appId,
                borrowerId: borrowerIds[i],
                borrowerName: seed.name,
                loanType: seed.type,
                requestedAmount: seed.amount,
                status: seed.status,
                assignedOfficerId: officer.id,
                assignedManagerId: nil,
                submittedDate: submitted,
                lastUpdated: submitted
            )
            dataStore.applications.append(app)

            let _ = dataStore.createRiskAssessment(
                applicationId: appId,
                borrowerId: borrowerIds[i],
                creditScore: seed.creditScore,
                existingLoans: seed.existingLoans,
                monthlyIncome: seed.income,
                existingDebts: seed.debts
            )
        }
    }
}
