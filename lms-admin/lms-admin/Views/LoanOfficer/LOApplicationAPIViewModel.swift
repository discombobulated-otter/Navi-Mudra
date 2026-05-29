import SwiftUI

// MARK: - Loan Officer Application API ViewModel
// Connects the Loan Officer application views to the backend API.

@Observable
class LOApplicationAPIViewModel {
    var applications: [LOServerApplication] = []
    var isLoading = false
    var errorMessage: String? = nil
    
    // MARK: - Fetch Applications
    
    func loadApplications() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let response: [LOServerApplication] = try await NetworkService.shared.request(
                path: "officer/applications"
            )
            self.applications = response
        } catch {
            self.errorMessage = "Failed to load applications: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    // MARK: - Get Application Detail
    
    func getApplicationDetail(id: String) async -> LOServerApplication? {
        do {
            let app: LOServerApplication = try await NetworkService.shared.request(
                path: "officer/applications/\(id)"
            )
            return app
        } catch {
            self.errorMessage = "Failed to load application details: \(error.localizedDescription)"
            return nil
        }
    }
    
    // MARK: - Escalate to Manager
    
    func escalateToManager(applicationId: String, remarks: String) async -> Bool {
        do {
            struct EscalateBody: Codable {
                let officerRemarks: String
            }
            let body = EscalateBody(officerRemarks: remarks)
            let _: LOServerApplication = try await NetworkService.shared.request(
                path: "officer/applications/\(applicationId)/escalate",
                method: "PATCH",
                body: body
            )
            // Refresh the list
            await loadApplications()
            return true
        } catch {
            self.errorMessage = "Failed to escalate: \(error.localizedDescription)"
            return false
        }
    }
    
    // MARK: - Send Back to Borrower
    
    func sendBackToBorrower(applicationId: String, remarks: String) async -> Bool {
        do {
            struct SendBackBody: Codable {
                let officerRemarks: String
            }
            let body = SendBackBody(officerRemarks: remarks)
            let _: LOServerApplication = try await NetworkService.shared.request(
                path: "officer/applications/\(applicationId)/send-back",
                method: "PATCH",
                body: body
            )
            // Refresh the list
            await loadApplications()
            return true
        } catch {
            self.errorMessage = "Failed to send back: \(error.localizedDescription)"
            return false
        }
    }
}

// MARK: - Server Response Models

struct LOServerApplication: Codable, Identifiable {
    let id: String
    let borrowerId: String
    let loanProductId: String
    let loanType: String
    let status: String
    let requestedAmount: Double
    let tenureMonths: Int
    let approvedAmount: Double?
    let interestRate: Double?
    let emiAmount: Double?
    let officerRemarks: String?
    let managerRemarks: String?
    let rejectionReason: String?
    let applicationDate: Date?
    let createdAt: Date?
    let updatedAt: Date?
    
    let borrower: LOServerBorrower?
    let loanProduct: LOServerLoanProduct?
    let documents: [LOServerDocument]?
    
    // Map to display-friendly LOLoanApplication
    func toDisplayModel() -> LOLoanApplication {
        let borrowerName = borrower.map { "\($0.firstName) \($0.lastName)" } ?? "Unknown"
        let borrowerModel = LOBorrower(
            name: borrowerName,
            phone: borrower?.phoneNumber ?? "+91 XXXXX XXXXX",
            email: borrower?.user?.email ?? "\(borrowerName.lowercased().replacingOccurrences(of: " ", with: "."))@email.com",
            address: borrower?.address ?? "N/A",
            employment: borrower?.employmentType ?? "N/A",
            employer: borrower?.employer ?? "N/A",
            monthlyIncome: "₹\(Int(borrower?.monthlyIncome ?? 0).formatted())",
            yearsEmployed: 0
        )
        
        let loanTypeEnum: LOLoanType = {
            switch loanType.lowercased() {
            case "home": return .homeLoan
            case "personal": return .personalLoan
            case "business": return .businessLoan
            case "vehicle": return .carLoan
            case "education": return .educationLoan
            default: return .personalLoan
            }
        }()
        
        let stage: ApplicationStage = {
            switch status.lowercased() {
            case "draft": return .kycPending
            case "submitted": return .riskReview
            case "under_review": return .riskReview
            case "escalated": return .approved
            case "approved": return .approved
            case "rejected": return .rejected
            case "disbursed": return .disbursed
            default: return .riskReview
            }
        }()
        
        let docs = documents?.map { doc -> LOKYCDocument in
            let docStatus: LODocumentStatus = doc.verified == true ? .verified : .pending
            return LOKYCDocument(
                name: doc.name,
                type: doc.documentType,
                status: docStatus,
                remarks: doc.remarks ?? "",
                networkId: doc.id,
                url: doc.documentUrl
            )
        } ?? []
        
        let risk: LORiskLevel = requestedAmount > 2_000_000 ? .high : (requestedAmount > 500_000 ? .medium : .low)
        
        let riskProfile = LORiskProfile(
            creditScore: 700,
            incomeStability: "Stable",
            repaymentHistory: "Good",
            debtToIncomeRatio: 0.35,
            existingLoans: 0,
            riskScore: 50,
            maxEligibleAmount: "₹\(Int(requestedAmount * 1.5).formatted())",
            recommendedTenure: "\(tenureMonths / 12) Years"
        )
        
        let amountStr = formatIndianAmount(requestedAmount)
        
        return LOLoanApplication(
            id: String(id.prefix(8)).uppercased(),
            borrower: borrowerModel,
            loanType: loanTypeEnum,
            amount: amountStr,
            amountValue: requestedAmount,
            stage: stage,
            risk: risk,
            submissionDate: applicationDate ?? createdAt ?? Date(),
            tenure: "\(tenureMonths) Months",
            interestRate: interestRate.map { "\($0)%" } ?? loanProduct?.interestRate.map { "\($0)%" } ?? "N/A",
            documents: docs,
            riskProfile: riskProfile,
            emiRecords: [],
            queries: [],
            officerRemarks: officerRemarks ?? "",
            recommendedRate: nil
        )
    }
    
    // Map to Manager's PendingApprovalItem
    func toPendingApprovalItem() -> PendingApprovalItem {
        let borrowerName = borrower.map { "\($0.firstName) \($0.lastName)" } ?? "Unknown"
        let initials = borrowerName
            .split(separator: " ")
            .prefix(2)
            .compactMap { $0.first.map(String.init) }
            .joined()
        
        let risk: LORiskLevel = requestedAmount > 2_000_000 ? .high : (requestedAmount > 500_000 ? .medium : .low)
        let isHighRisk = risk == .high || risk == .medium // Simple proxy since veryHigh isn't in LORiskLevel
        let riskLabel: String = {
            switch risk {
            case .low: return "Low"
            case .medium: return "Medium"
            case .high: return "High"
            }
        }()
        
        return PendingApprovalItem(
            id: UUID(uuidString: id) ?? UUID(),
            borrowerName: borrowerName,
            borrowerInitials: initials.uppercased(),
            applicationCode: "LMS-\(String(id.prefix(8)).uppercased())",
            loanType: loanType.uppercased() + " LOAN",
            requestedAmount: requestedAmount,
            officerName: "Officer", // Ideally fetched from an assigned officer field
            isRecommended: status == "escalated", // Manager only sees escalated (recommended) apps
            requestedDate: applicationDate ?? createdAt ?? Date(),
            riskLevel: riskLabel,
            isEscalated: status == "escalated",
            isHighRisk: isHighRisk,
            isRejected: status == "rejected",
            status: status
        )
    }
    
    // Map to Manager's LoanDetailItem
    func toLoanDetailItem() -> LoanDetailItem {
        let borrowerName = borrower.map { "\($0.firstName) \($0.lastName)" } ?? "Unknown"
        
        let emi: Double = emiAmount ?? {
            let r = (interestRate ?? loanProduct?.interestRate ?? 8.5) / 12 / 100
            let n = Double(tenureMonths)
            return (requestedAmount * r * pow(1 + r, n)) / (pow(1 + r, n) - 1)
        }()
        
        let monthlyIncome = borrower?.monthlyIncome ?? 95000
        let existingDebts: Double = 20000 // mock
        let totalObligations = existingDebts + emi
        let foir = (totalObligations / monthlyIncome) * 100
        
        return LoanDetailItem(
            id: UUID(uuidString: id) ?? UUID(),
            applicationCode: "LMS-\(String(id.prefix(8)).uppercased())",
            borrowerName: borrowerName,
            isRecommended: status == "escalated",
            submittedDate: applicationDate ?? createdAt ?? Date(),
            loanType: loanType.capitalized + " Loan",
            amount: requestedAmount,
            tenureMonths: tenureMonths,
            interestRate: interestRate ?? loanProduct?.interestRate ?? 8.5,
            emiAmount: emi,
            processingFee: requestedAmount * 0.01,
            creditScore: 742,
            monthlyIncome: monthlyIncome,
            companyName: borrower?.employer ?? "Self-Employed",
            foirPercentage: min(foir, 100)
        )
    }
    
    private func formatIndianAmount(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSize = 3
        formatter.secondaryGroupingSize = 2
        formatter.locale = Locale(identifier: "en_IN")
        return "₹" + (formatter.string(from: NSNumber(value: amount)) ?? "\(Int(amount))")
    }
}

struct LOServerBorrower: Codable {
    let id: String
    let firstName: String
    let lastName: String
    let phoneNumber: String?
    let address: String?
    let employmentType: String?
    let employer: String?
    let monthlyIncome: Double?
    let user: LOServerUser?
}

struct LOServerUser: Codable {
    let email: String?
}

struct LOServerLoanProduct: Codable {
    let id: String
    let name: String
    let loanType: String
    let interestRate: Double?
    let minAmount: Double?
    let maxAmount: Double?
}

struct LOServerDocument: Codable {
    let id: String
    let documentType: String
    let name: String
    let documentUrl: String
    let verified: Bool?
    let remarks: String?
}
