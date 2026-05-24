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
}
