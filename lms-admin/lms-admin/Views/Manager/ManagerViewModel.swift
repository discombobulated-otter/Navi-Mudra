import Foundation
import SwiftUI

// MARK: - Manager ViewModel
// This view model powers the Manager HomeScreen.
// It reads data from BankDataStore and computes dashboard metrics.
// No data model or data store is modified here — this is read-only.

@Observable
public class ManagerViewModel {
    
    // Reference to the shared data store (read-only usage)
    public let dataStore: BankDataStore
    
    // The currently logged-in manager employee
    public var manager: BankEmployee
    
    // MARK: - Initializer
    
    public init(manager: BankEmployee, dataStore: BankDataStore) {
        self.manager = manager
        self.dataStore = dataStore
    }
    
    // MARK: - Greeting
    // Returns "Good Morning", "Good Afternoon", or "Good Evening" based on time of day
    
    public var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 0..<12:
            return "Good Morning"
        case 12..<17:
            return "Good Afternoon"
        default:
            return "Good Evening"
        }
    }
    
    // The manager's full name for display
    public var managerName: String {
        manager.fullName
    }
    
    // The manager's branch name
    public var branchName: String {
        manager.branchName
    }
    
    // MARK: - Portfolio Overview Metrics
    // These values come from PortfolioAnalytics for this manager's branch
    
    // Get the analytics record for the manager's branch
    private var branchAnalytics: PortfolioAnalytics? {
        dataStore.portfolioAnalytics.first(where: { $0.branchId == manager.branchId })
    }
    
    // Total amount disbursed by this branch (in Lakhs for display)
    public var totalDisbursedAmount: Double {
        branchAnalytics?.totalDisbursedAmount ?? 0
    }
    
    // Formatted disbursed amount string like "₹48.2L"
    public var disbursedAmountText: String {
        let inLakhs = totalDisbursedAmount / 100_000
        return "₹\(String(format: "%.1f", inLakhs))L"
    }
    
    // Count of active loans (approved loans from the branch)
    public var activeLoansCount: Int {
        branchAnalytics?.approvedLoans ?? 0
    }
    
    // Collection efficiency percentage
    public var collectionEfficiency: Double {
        branchAnalytics?.collectionEfficiency ?? 0
    }
    
    // Formatted collection text like "94.3%"
    public var collectionText: String {
        String(format: "%.1f%%", collectionEfficiency)
    }
    
    // MARK: - KPI Metrics
    
    // NPA (Non-Performing Assets) ratio percentage
    public var npaRatio: Double {
        branchAnalytics?.npaRatio ?? 0
    }
    
    // Formatted NPA text like "2.4%"
    public var npaRatioText: String {
        String(format: "%.1f%%", npaRatio)
    }
    
    // Status level for NPA — used to pick the badge color
    public var npaStatus: MetricStatus {
        if npaRatio < 2.0 { return .stable }
        if npaRatio < 5.0 { return .warning }
        return .urgent
    }
    
    // Number of applications pending manager review
    public var pendingApprovalsCount: Int {
        dataStore.applications.filter { application in
            application.assignedManagerId == manager.id &&
            application.status == "under_review"
        }.count
    }
    
    // Status level for pending count
    public var pendingStatus: MetricStatus {
        if pendingApprovalsCount < 5 { return .stable }
        if pendingApprovalsCount < 15 { return .warning }
        return .urgent
    }
    
    // Total amount due today from pending collections (in Lakhs)
    public var dueTodayAmount: Double {
        branchAnalytics?.pendingCollections ?? 0
    }
    
    // Formatted due today text like "₹3.8L"
    public var dueTodayText: String {
        let inLakhs = dueTodayAmount / 100_000
        return "₹\(String(format: "%.1f", inLakhs))L"
    }
    
    // Status level for due today
    public var dueTodayStatus: MetricStatus {
        if dueTodayAmount < 500_000 { return .stable }
        if dueTodayAmount < 1_000_000 { return .warning }
        return .urgent
    }
    
    // MARK: - Overdue Loans Alert
    
    // Count of overdue tasks (tasks that are past their due date and still pending)
    public var overdueLoansCount: Int {
        dataStore.loanProcessingTasks.filter { $0.isOverdue }.count
    }
    
    // Whether to show the overdue alert banner
    public var hasOverdueLoans: Bool {
        overdueLoansCount > 0
    }
    
    // MARK: - Notification Count
    
    // Count of unread items (pending tasks + pending approvals)
    public var unreadNotificationCount: Int {
        let pendingTasks = dataStore.loanProcessingTasks.filter { $0.status == "pending" }.count
        return pendingTasks
    }
    
    // Track newly added officers locally
    public var newlyAddedOfficers: [BankEmployee] = []
    
    // Track local edits to existing officers
    public var editedOfficers: [UUID: BankEmployee] = [:]

    public var apiOfficers: [BankEmployee] = []
    public var isFetchingOfficers = false
    
    public func fetchOfficersFromAPI() async {
        isFetchingOfficers = true
        defer { isFetchingOfficers = false }
        
        do {
            struct ServerOfficer: Codable {
                let id: String
                let userId: String
                let name: String
                let email: String
                let employeeCode: String?
                let branch: String?
                let ifscCode: String?
                let phone: String?
                let status: String
                let createdAt: String
                let handledApplications: Int?
                let approvalRate: Double?
            }
            
            let response: [ServerOfficer] = try await NetworkService.shared.request(
                path: "manager/applications/officers"
            )
            
            await MainActor.run {
                self.apiOfficers = response.map { serverOff in
                    let nameParts = serverOff.name.components(separatedBy: " ")
                    let firstName = nameParts.first ?? serverOff.name
                    let lastName = nameParts.dropFirst().joined(separator: " ")
                    
                    var employee = BankEmployee(
                        id: UUID(uuidString: serverOff.id) ?? UUID(),
                        userId: UUID(uuidString: serverOff.userId) ?? UUID(),
                        employeeCode: serverOff.employeeCode ?? "EMP-000",
                        firstName: firstName,
                        lastName: lastName,
                        email: serverOff.email,
                        phoneNumber: serverOff.phone ?? "N/A",
                        branchName: serverOff.branch ?? "Branch",
                        branchId: serverOff.ifscCode ?? "IFSC",
                        region: "Region",
                        role: .officer
                    )
                    employee.handledApplications = serverOff.handledApplications ?? 0
                    employee.approvalRate = serverOff.approvalRate ?? 0
                    return employee
                }
            }
            
        } catch {
            print("Failed to fetch officers: \(error)")
        }
    }

    // List of officers reporting to this manager
    public var officersUnderManager: [BankEmployee] {
        if !apiOfficers.isEmpty {
            return apiOfficers
        }
        let original = dataStore.employees.filter { $0.branchName == manager.branchName && $0.role == .officer }
        let allOfficers = original + newlyAddedOfficers
        // Apply local edits
        return allOfficers.map { editedOfficers[$0.id] ?? $0 }
    }
    
    // Get all applications assigned to a specific officer
    public func applications(forOfficer officerId: UUID) -> [ApplicationSummary] {
        return dataStore.applications.filter { $0.assignedOfficerId == officerId }
    }
    
    // Add a new officer locally
    public func addOfficer(firstName: String, lastName: String, email: String, phone: String, branch: String) {
        var newOfficer = BankEmployee(
            userId: UUID(),
            employeeCode: "EMP\(Int.random(in: 1000...9999))",
            firstName: firstName,
            lastName: lastName,
            email: email,
            phoneNumber: phone,
            branchName: branch,
            branchId: "B\(Int.random(in: 10...99))",
            region: manager.region,
            role: .officer
        )
        newOfficer.managerId = manager.id
        newlyAddedOfficers.append(newOfficer)
    }
    
    // Update an existing officer locally
    public func updateOfficer(officer: BankEmployee, firstName: String, lastName: String, email: String, phone: String, branch: String) {
        var updated = officer
        updated.firstName = firstName
        updated.lastName = lastName
        updated.email = email
        updated.phoneNumber = phone
        updated.branchName = branch
        
        editedOfficers[officer.id] = updated
    }
    
    // Total number of officers under this manager
    public var officerCount: Int {
        officersUnderManager.count
    }
    

    
    // Track processed applications locally so they disappear from the UI
    public var processedApplicationIds: Set<UUID> = []
    
    // Process an application (approve, reject, send back)
    public func processApplication(id: UUID) {
        processedApplicationIds.insert(id)
    }
    
    // Simulate a new borrower submission to test the sync workflow
    public func simulateBorrowerSubmission(for officerId: UUID) {
        let appId = UUID()
        let app = ApplicationSummary(
            id: appId,
            borrowerId: UUID(),
            borrowerName: "New Borrower \(Int.random(in: 1000...9999))",
            loanType: "personal",
            requestedAmount: Double(Int.random(in: 10...50) * 100000),
            status: "kyc_pending",
            assignedOfficerId: officerId,
            assignedManagerId: nil,
            submittedDate: Date(),
            lastUpdated: Date()
        )
        dataStore.applications.insert(app, at: 0)
        
        let assessment = RiskAssessment(
            applicationId: appId,
            borrowerId: app.borrowerId,
            creditScore: 720,
            existingLoans: 0,
            monthlyIncome: 60000,
            existingDebts: 10000
        )
        dataStore.riskAssessments.append(assessment)
    }
    
    // MARK: - Pending Approvals Data
    // Builds a list of PendingApprovalItem by combining data from
    // applications, officer reviews, risk assessments, and employees.
    
    // All applications that are waiting for this manager's decision
    public var pendingApprovalItems: [PendingApprovalItem] {
        // Filter applications assigned to this manager with "under_review" status
        let pendingApps = dataStore.applications.filter {
            $0.assignedManagerId == manager.id && $0.status == "under_review" && !processedApplicationIds.contains($0.id)
        }
        
        return pendingApps.map { app in
            // Find the officer review for this application (if any)
            let officerReview = dataStore.officerReviews.first(where: { $0.applicationId == app.id })
            
            // Find the risk assessment for this application (if any)
            let riskAssessment = dataStore.riskAssessments.first(where: { $0.applicationId == app.id })
            
            // Find the assigned officer's name
            let officer = app.assignedOfficerId.flatMap { officerId in
                dataStore.employees.first(where: { $0.id == officerId })
            }
            
            // Build initials from borrower name (e.g. "Sanjay Kumar" → "SK")
            let initials = app.borrowerName
                .split(separator: " ")
                .prefix(2)
                .compactMap { $0.first.map(String.init) }
                .joined()
            
            // Generate application code like "LMS-2024-0841"
            let year = Calendar.current.component(.year, from: app.submittedDate)
            let code = String(format: "%04d", abs(app.id.hashValue) % 10000)
            let appCode = "LMS-\(year)-\(code)"
            
            // Check if escalated (officer explicitly sent to manager)
            let isEscalated = officerReview?.status == .sendToManager
            
            // Get risk level from assessment
            let risk = riskAssessment?.riskLevel ?? .medium
            let isHighRisk = risk == .high || risk == .veryHigh
            
            // Convert risk level to display text
            let riskLabel: String = {
                switch risk {
                case .low:      return "Low"
                case .medium:   return "Medium"
                case .high:     return "High"
                case .veryHigh: return "Very High"
                }
            }()
            
            // Format loan type for display (e.g. "home" → "HOME LOAN")
            let loanTypeDisplay = app.loanType
                .replacingOccurrences(of: "_", with: " ")
                .uppercased() + " LOAN"
            
            return PendingApprovalItem(
                id: app.id,
                borrowerName: app.borrowerName,
                borrowerInitials: initials.uppercased(),
                applicationCode: appCode,
                loanType: loanTypeDisplay,
                requestedAmount: app.requestedAmount,
                officerName: officer?.fullName ?? "Unassigned",
                isRecommended: officerReview?.status == .approved,
                requestedDate: app.submittedDate,
                riskLevel: riskLabel,
                isEscalated: isEscalated,
                isHighRisk: isHighRisk,
                isRejected: officerReview?.status == .rejected,
                status: app.status
            )
        }
    }
    
    // Only the escalated items (officer explicitly escalated to manager)
    public var escalatedApprovalItems: [PendingApprovalItem] {
        pendingApprovalItems.filter { $0.isEscalated }
    }
    
    // Only the high risk items
    public var highRiskApprovalItems: [PendingApprovalItem] {
        pendingApprovalItems.filter { $0.isHighRisk }
    }
    
    // Only the approved items (officer explicitly approved/recommended)
    public var approvedApprovalItems: [PendingApprovalItem] {
        pendingApprovalItems.filter { $0.isRecommended }
    }
    
    // Only the rejected items (officer explicitly rejected)
    public var rejectedApprovalItems: [PendingApprovalItem] {
        pendingApprovalItems.filter { $0.isRejected }
    }
    
    // MARK: - Loan Detail Builder
    // Creates a full LoanDetailItem for the Loan Details screen
    
    public func buildLoanDetail(for applicationId: UUID) -> LoanDetailItem? {
        guard let app = dataStore.applications.first(where: { $0.id == applicationId }) else { return nil }
        
        let officerReview = dataStore.officerReviews.first(where: { $0.applicationId == app.id })
        let riskAssessment = dataStore.riskAssessments.first(where: { $0.applicationId == app.id })
        
        let year = Calendar.current.component(.year, from: app.submittedDate)
        let code = String(format: "%04d", abs(app.id.hashValue) % 10000)
        let appCode = "LMS-\(year)-\(code)"
        
        let isRecommended = officerReview?.status == .approved
        
        let loanTypeDisplay = app.loanType
            .replacingOccurrences(of: "_", with: " ")
            .capitalized + " Loan"
        
        let amount = app.requestedAmount
        let tenure = officerReview?.recommendedTenureMonths ?? 240
        let interest = officerReview?.recommendedInterestRate ?? 8.5
        
        // Simple EMI calculation
        let r = interest / 12 / 100
        let n = Double(tenure)
        let emi = (amount * r * pow(1 + r, n)) / (pow(1 + r, n) - 1)
        
        // FOIR calculation
        let monthlyIncome = riskAssessment?.monthlyIncome ?? 95000
        let existingDebts = riskAssessment?.existingDebts ?? 20000
        let totalObligations = existingDebts + emi
        let foir = (totalObligations / monthlyIncome) * 100
        
        return LoanDetailItem(
            id: app.id,
            applicationCode: appCode,
            borrowerName: app.borrowerName,
            isRecommended: isRecommended,
            submittedDate: app.submittedDate,
            loanType: loanTypeDisplay,
            amount: amount,
            tenureMonths: tenure,
            interestRate: interest,
            emiAmount: emi,
            processingFee: amount * 0.01, // 1% processing fee
            creditScore: riskAssessment?.creditScore ?? 742,
            monthlyIncome: monthlyIncome,
            companyName: "TechCorp Pvt Ltd", // Mocked for UI, typically would come from borrower profile
            foirPercentage: min(foir, 100)
        )
    }
    
    // MARK: - Indian Amount Formatter
    // Formats a number in Indian numbering system (e.g. 1250000 → "₹12,50,000")
    
    public static func formatIndianAmount(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_IN")
        formatter.maximumFractionDigits = 0
        return "₹" + (formatter.string(from: NSNumber(value: amount)) ?? "\(Int(amount))")
    }
    
    // MARK: - Sample Data for Preview
    // Creates a ManagerViewModel with mock data for SwiftUI previews
    
    public static func preview() -> ManagerViewModel {
        let dataStore = BankDataStore()
        
        // Create a sample manager employee
        let manager = BankEmployee(
            userId: UUID(),
            employeeCode: "MGR001",
            firstName: "Nancy",
            lastName: "",
            email: "nancy@bank.com",
            phoneNumber: "+91-9876543210",
            branchName: "Mumbai Central",
            branchId: "BR001",
            region: "West",
            role: .manager
        )
        
        // Add the manager to the data store
        try? dataStore.addEmployee(manager)
        
        seedMockData(for: manager, in: dataStore)
        
        return ManagerViewModel(manager: manager, dataStore: dataStore)
    }
    
    public static func seedMockData(for manager: BankEmployee, in dataStore: BankDataStore) {
        // Add officers under this manager
        var officer1 = BankEmployee(
            userId: UUID(),
            employeeCode: "OFF001",
            firstName: "Rahul",
            lastName: "Mehta",
            email: "rahul.m@bank.com",
            phoneNumber: "+91-9876543211",
            branchName: manager.branchName,
            branchId: manager.branchId,
            region: manager.region,
            role: .officer
        )
        officer1.managerId = manager.id
        try? dataStore.addEmployee(officer1)
        
        var officer2 = BankEmployee(
            userId: UUID(),
            employeeCode: "OFF002",
            firstName: "Priya",
            lastName: "Singh",
            email: "priya.s@bank.com",
            phoneNumber: "+91-9876543212",
            branchName: manager.branchName,
            branchId: manager.branchId,
            region: manager.region,
            role: .officer
        )
        officer2.managerId = manager.id
        try? dataStore.addEmployee(officer2)
        
        // Add sample portfolio analytics for the branch
        _ = dataStore.createPortfolioAnalytics(
            branchId: manager.branchId,
            region: manager.region,
            totalApplications: 200,
            approvedLoans: 142,
            rejectedLoans: 30,
            totalDisbursedAmount: 4_820_000,
            totalRecoveredAmount: 4_540_000,
            pendingCollections: 380_000
        )
        
        // Update analytics with NPA and collection efficiency
        if let index = dataStore.portfolioAnalytics.firstIndex(where: { $0.branchId == manager.branchId }) {
            dataStore.portfolioAnalytics[index].npaRatio = 2.4
            dataStore.portfolioAnalytics[index].collectionEfficiency = 94.3
            dataStore.portfolioAnalytics[index].averageProcessingDays = 5
        }
        
        // Sample borrower names and loan data matching the design mockup
        let sampleData: [(String, String, Double, UUID, Bool, RiskLevel, Bool)] = [
            ("Sanjay Kumar",  "home",     1_250_000, officer1.id, true,  .medium,   false),
            ("Anjali Patel",  "home",     4_500_000, officer2.id, true,  .medium,   false),
            ("Vikram Desai",  "personal", 800_000,   officer1.id, false, .high,     true),
            ("Neha Gupta",    "business", 2_000_000, officer2.id, true,  .low,      false),
            ("Arjun Reddy",   "vehicle",  600_000,   officer1.id, true,  .medium,   false),
            ("Meera Joshi",   "home",     3_500_000, officer1.id, false, .veryHigh, true),
            ("Rohit Sharma",  "education",500_000,   officer2.id, true,  .low,      false),
            ("Deepika Nair",  "personal", 1_500_000, officer1.id, true,  .medium,   true),
            ("Karan Malhotra","business", 5_000_000, officer2.id, false, .high,     true),
            ("Sunita Rao",    "gold",     300_000,   officer1.id, true,  .low,      false),
            ("Amit Tiwari",   "home",     2_200_000, officer2.id, true,  .medium,   false),
            ("Priyanka Das",  "personal", 750_000,   officer1.id, false, .high,     true),
            ("Manish Verma",  "vehicle",  900_000,   officer2.id, true,  .medium,   false),
            ("Kavita Singh",  "home",     1_800_000, officer1.id, true,  .low,      false),
            ("Rajesh Iyer",   "business", 4_000_000, officer2.id, false, .medium,   false),
            ("Swati Kapoor",  "education",400_000,   officer1.id, true,  .low,      false),
            ("Nikhil Bhat",   "personal", 1_100_000, officer2.id, true,  .medium,   false),
            ("Pooja Menon",   "home",     2_800_000, officer1.id, false, .medium,   false),
        ]
        
        // Create applications, officer reviews, and risk assessments
        for (index, data) in sampleData.enumerated() {
            let (name, loanType, amount, officerId, recommended, risk, escalated) = data
            
            // To test sync, let's make the first 5 applications pending for the loan officer.
            let isPendingForOfficer = index < 5
            
            // Create the application
            let appId = UUID()
            let submittedDate = Calendar.current.date(byAdding: .day, value: -(index + 1), to: Date()) ?? Date()
            let app = ApplicationSummary(
                id: appId,
                borrowerId: UUID(),
                borrowerName: name,
                loanType: loanType,
                requestedAmount: amount,
                status: isPendingForOfficer ? "kyc_pending" : "under_review",
                assignedOfficerId: officerId,
                assignedManagerId: isPendingForOfficer ? nil : manager.id,
                submittedDate: submittedDate,
                lastUpdated: Date()
            )
            dataStore.applications.append(app)
            
            // Create a risk assessment for each application
            var assessment = RiskAssessment(
                applicationId: appId,
                borrowerId: app.borrowerId,
                creditScore: risk == .low ? 780 : (risk == .medium ? 700 : 580),
                existingLoans: risk == .high ? 3 : 1,
                monthlyIncome: 80_000,
                existingDebts: 20_000
            )
            assessment.riskLevel = risk
            dataStore.riskAssessments.append(assessment)
            
            // Create officer review for each application only if not pending for officer
            if !isPendingForOfficer {
                var review = OfficerReview(
                    applicationId: appId,
                    officerId: officerId,
                    riskAssessmentId: assessment.id,
                    recommendedAmount: amount,
                    recommendedInterestRate: 9.5,
                    recommendedTenureMonths: 240
                )
                // Set review status based on whether it's recommended or escalated
                if escalated {
                    review.status = .sendToManager
                } else if recommended {
                    review.status = .approved
                } else {
                    review.status = .rejected
                }
                review.reviewedAt = Date()
                dataStore.officerReviews.append(review)
            }
        }
        
        // Add some overdue tasks
        for i in 1...5 {
            var task = LoanProcessingTask(
                applicationId: UUID(),
                assignedToId: officer1.id,
                assignedById: manager.id,
                taskType: .documentReview
            )
            task.dueDate = Calendar.current.date(byAdding: .day, value: -i, to: Date())
            dataStore.loanProcessingTasks.append(task)
        }
    }
    
    public func performLogout() {
        withAnimation(.easeInOut(duration: 0.4)) {
            dataStore.endSession()
        }
        let token = TokenManager.shared.accessToken
        TokenManager.shared.clearTokens()
        
        if let token = token, !token.hasPrefix("dummy-") {
            Task {
                do {
                    let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                        path: "auth/logout",
                        method: "POST",
                        requiresAuth: true
                    )
                } catch {
                    print("Backend logout failed: \(error)")
                }
            }
        }
    }
}

// MARK: - Metric Status
// Represents the health level of a KPI metric (used for badge color)

public enum MetricStatus {
    case stable   // Green — everything is fine
    case warning  // Orange/Red — needs attention
    case urgent   // Red — critical, needs immediate action
    
    // The display text shown on the badge
    public var label: String {
        switch self {
        case .stable:  return "STABLE"
        case .warning: return "WARNING"
        case .urgent:  return "URGENT"
        }
    }
    
    // The color used for the status badge
    public var color: Color {
        switch self {
        case .stable:  return Color(red: 0.18, green: 0.75, blue: 0.35)  // Green
        case .warning: return Color(red: 0.90, green: 0.30, blue: 0.15)  // Red-orange
        case .urgent:  return Color(red: 0.85, green: 0.55, blue: 0.0)   // Orange
        }
    }
}

// MARK: - Pending Approval Item
// Holds all the display data for one approval card.
// Built by the ViewModel from multiple data sources.

public struct PendingApprovalItem: Identifiable {
    public let id: UUID               // Application ID
    public let borrowerName: String   // e.g. "Sanjay Kumar"
    public let borrowerInitials: String // e.g. "SK"
    public let applicationCode: String // e.g. "LMS-2024-0841"
    public let loanType: String       // e.g. "HOME LOAN"
    public let requestedAmount: Double // e.g. 1250000
    public let officerName: String    // e.g. "Rahul Mehta"
    public let isRecommended: Bool    // Whether officer approved/recommended
    public let requestedDate: Date    // When application was submitted
    public let riskLevel: String      // "Low", "Medium", "High", "Very High"
    public let isEscalated: Bool      // Officer explicitly escalated to manager
    public let isHighRisk: Bool       // Risk is High or Very High
    public let isRejected: Bool       // Officer explicitly rejected
    public let status: String         // Backend application status
}

// MARK: - Loan Detail Item
// Holds all the data for the Loan Details screen.
// Built from ApplicationSummary + OfficerReview + RiskAssessment.

public struct LoanDetailItem: Identifiable {
    public let id: UUID                // Application ID
    
    // Application info
    public let applicationCode: String // e.g. "LMS-2024-0841"
    public let borrowerName: String    // e.g. "Priya Nair"
    public let isRecommended: Bool     // Officer recommendation
    public let submittedDate: Date     // When submitted
    
    // Loan details
    public let loanType: String        // e.g. "Home Loan"
    public let amount: Double          // e.g. 1250000
    public let tenureMonths: Int       // e.g. 240 (20 years)
    public let interestRate: Double    // e.g. 8.5 (annual %)
    public let emiAmount: Double       // Calculated monthly EMI
    public let processingFee: Double   // e.g. 12500
    
    // Borrower profile
    public let creditScore: Int        // e.g. 742
    public let monthlyIncome: Double   // e.g. 95000
    public let companyName: String     // e.g. "TechCorp Pvt Ltd"
    public let foirPercentage: Double  // Fixed Obligations to Income Ratio %
    
    // Formatted tenure string like "20 Years" or "6 Months"
    public var tenureText: String {
        if tenureMonths >= 12 && tenureMonths % 12 == 0 {
            return "\(tenureMonths / 12) Years"
        } else if tenureMonths >= 12 {
            return "\(tenureMonths / 12) Yr \(tenureMonths % 12) Mo"
        } else {
            return "\(tenureMonths) Months"
        }
    }
    
    // Credit score rating label based on score range
    public var creditScoreLabel: String {
        switch creditScore {
        case 750...:   return "EXCELLENT"
        case 700..<750: return "GOOD"
        case 650..<700: return "FAIR"
        default:        return "POOR"
        }
    }
    
    // Color for the credit score badge
    public var creditScoreColor: Color {
        switch creditScore {
        case 750...:   return Color(red: 0.18, green: 0.75, blue: 0.35) // Green
        case 700..<750: return Color(red: 0.18, green: 0.55, blue: 0.85) // Blue
        case 650..<700: return Color(red: 0.85, green: 0.55, blue: 0.0)  // Orange
        default:        return Color(red: 0.90, green: 0.20, blue: 0.15) // Red
        }
    }
}
