import SwiftUI

// MARK: - Loan Officer Application API ViewModel
// Connects the Loan Officer application views to the backend API.

@Observable
class LOApplicationAPIViewModel {
    var applications: [LOServerApplication] = []
    var isLoading = false
    var errorMessage: String? = nil
    /// True after the first successful fetch. Prevents re-fetching on tab switches.
    var hasLoadedOnce = false
    
    // MARK: - Fetch Applications
    
    func loadApplications(forceRefresh: Bool = false) async {
        if hasLoadedOnce && !forceRefresh { return }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let response: [LOServerApplication] = try await NetworkService.shared.request(
                path: "officer/applications"
            )
            self.applications = response
            self.hasLoadedOnce = true
        } catch {
            self.errorMessage = "Failed to load applications: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    // MARK: - Get Application Detail
    
    func getApplicationDetail(id: String) async -> LOServerApplication? {
        do {
            var app: LOServerApplication = try await NetworkService.shared.request(
                path: "officer/applications/\(id)"
            )
            // If risk score is not generated yet or is the old mocked response, auto-generate it
            if app.riskScore == nil || app.aiRiskExplanation?.contains("Mocked AI") == true {
                if let riskAssessment: AssessRiskResponse = try? await NetworkService.shared.request(
                    path: "officer/applications/\(id)/assess-risk",
                    method: "POST",
                    body: NetworkService.EmptyData()
                ) {
                    app.riskScore = riskAssessment.riskScore
                    
                    if riskAssessment.aiFailed == true {
                        // Fallback to local Apple Intelligence
                        let kyc = app.borrower?.kycProfile
                        let localExplanation = try? await AppleIntelligenceService.shared.generateLocalRiskExplanation(
                            creditScore: kyc?.creditScore ?? 0,
                            dtiRatio: {
                                let income = kyc?.monthlyIncome ?? 0
                                return income > 0 ? Double(kyc?.existingDebts ?? 0) / income : 0.0
                            }(),
                            tenureMonths: app.tenureMonths,
                            employmentType: kyc?.occupation ?? "Unknown",
                            computedRiskScore: riskAssessment.riskScore
                        )
                        
                        let finalExplanation = localExplanation ?? riskAssessment.explanation
                        app.aiRiskExplanation = finalExplanation
                        
                        // Save local fallback to backend
                        _ = await saveLocalRiskAssessment(applicationId: id, explanation: finalExplanation)
                    } else {
                        app.aiRiskExplanation = riskAssessment.explanation
                    }
                }
            }
            return app
        } catch {
            self.errorMessage = "Failed to load application details: \(error.localizedDescription)"
            return nil
        }
    }
    
    // MARK: - Save Local Risk Assessment
    
    func saveLocalRiskAssessment(applicationId: String, explanation: String) async -> Bool {
        do {
            struct SaveRiskBody: Codable {
                let explanation: String
            }
            let body = SaveRiskBody(explanation: explanation)
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "officer/applications/\(applicationId)/save-local-risk",
                method: "PATCH",
                body: body
            )
            return true
        } catch {
            print("Failed to save local risk assessment: \(error)")
            return false
        }
    }
    
    // MARK: - Escalate to Manager
    
    func escalateToManager(applicationId: String, remarks: String) async -> Bool {
        do {
            struct EscalateBody: Codable {
                let officerRemarks: String
            }
            let body = EscalateBody(officerRemarks: remarks)
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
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
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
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
    
    // MARK: - Verify Application Document
    
    func verifyApplicationDocument(documentId: String, verified: Bool, remarks: String?) async -> Bool {
        do {
            struct VerifyDocBody: Codable {
                let verified: Bool
                let remarks: String?
            }
            let body = VerifyDocBody(verified: verified, remarks: remarks)
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "officer/applications/document/\(documentId)",
                method: "PATCH",
                body: body
            )
            return true
        } catch {
            self.errorMessage = "Failed to verify document: \(error.localizedDescription)"
            return false
        }
    }
    
    // MARK: - Generate Sanction Letter
    
    func generateSanctionLetter(
        applicationId: String,
        sanctionAmount: Double,
        sanctionInterestRate: Double,
        tenureMonths: Int
    ) async -> Bool {
        do {
            struct SanctionBody: Codable {
                let sanctionAmount: Double
                let sanctionInterestRate: Double
                let tenureMonths: Int
            }
            let body = SanctionBody(
                sanctionAmount: sanctionAmount,
                sanctionInterestRate: sanctionInterestRate,
                tenureMonths: tenureMonths
            )
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "officer/applications/\(applicationId)/sanction",
                method: "POST",
                body: body
            )
            await loadApplications()
            return true
        } catch {
            self.errorMessage = "Failed to generate sanction letter: \(error.localizedDescription)"
            return false
        }
    }
}

// MARK: - Server Response Models

struct AssessRiskResponse: Codable {
    let riskScore: Int
    let explanation: String
    let aiFailed: Bool?
}

struct LOServerApplication: Codable, Identifiable {
    let id: String
    let borrowerId: String?
    let loanProductId: String
    let loanType: String
    let status: String
    let requestedAmount: Double
    let tenureMonths: Int
    let approvedAmount: Double?
    let disbursedAmount: Double?
    let interestRate: Double?
    let emiAmount: Double?
    let officerRemarks: String?
    let managerRemarks: String?
    let rejectionReason: String?
    let applicationDate: Date?
    let createdAt: Date?
    let updatedAt: Date?
    
    var riskScore: Int?
    var aiRiskExplanation: String?
    
    let borrower: LOServerBorrower?
    let loanProduct: LOServerLoanProduct?
    let documents: [LOServerDocument]?
    var assignedOfficerId: String?
    let assignedOfficer: LOServerOfficerBasic?
    let assignedManager: LOServerOfficerBasic?
    let activeLoans: [LOServerActiveLoan]?
    
    // Map to display-friendly LOLoanApplication
    func toDisplayModel() -> LOLoanApplication {
        let borrowerName = borrower.map { "\($0.firstName) \($0.lastName)" } ?? "Unknown"
        let kyc = borrower?.kycProfile
        let addressParts = [kyc?.currentAddressLine1, kyc?.currentAddressLine2, kyc?.currentCity, kyc?.currentState, kyc?.currentPincode]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
        let address = addressParts.isEmpty ? "N/A" : addressParts.joined(separator: ", ")
        let borrowerModel = LOBorrower(
            name: borrowerName,
            phone: borrower?.phone ?? "+91 XXXXX XXXXX",
            email: borrower?.user?.email ?? "\(borrowerName.lowercased().replacingOccurrences(of: " ", with: "."))@email.com",
            address: address,
            employment: kyc?.occupation ?? "N/A",
            employer: kyc?.companyName ?? "N/A",
            monthlyIncome: "₹\(Int(kyc?.monthlyIncome ?? 0).formatted())",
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
            case "escalated": return .riskReview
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
        
        let creditScore = kyc?.creditScore ?? 0
        let monthlyIncomeForRisk = kyc?.monthlyIncome ?? 0
        let existingDebtsForRisk = kyc?.existingDebts ?? 0
        
        // Calculate EMI for DTI
        let rateForRisk = (interestRate ?? loanProduct?.interestRate ?? 8.5) / 12 / 100
        let nForRisk = Double(tenureMonths)
        let emiForRisk = rateForRisk > 0
            ? requestedAmount * rateForRisk * pow(1 + rateForRisk, nForRisk) / (pow(1 + rateForRisk, nForRisk) - 1)
            : requestedAmount / nForRisk
        let dtiRatio = monthlyIncomeForRisk > 0 ? (existingDebtsForRisk + emiForRisk) / monthlyIncomeForRisk : 0.0
        
        let computedRiskScore = self.riskScore ?? 0
        
        let incomeStability: String = {
            if monthlyIncomeForRisk > 100000 { return "Very Stable" }
            if monthlyIncomeForRisk > 50000 { return "Stable" }
            if monthlyIncomeForRisk > 20000 { return "Variable" }
            return "Low"
        }()
        
        let creditLabel: String = {
            if creditScore >= 750 { return "Excellent" }
            if creditScore >= 700 { return "Good" }
            if creditScore >= 650 { return "Fair" }
            return "Poor"
        }()
        
        let maxEligible = monthlyIncomeForRisk > 0 ? monthlyIncomeForRisk * 60 : requestedAmount * 1.5
        
        let riskProfile = LORiskProfile(
            creditScore: creditScore,
            incomeStability: incomeStability,
            repaymentHistory: creditLabel,
            debtToIncomeRatio: dtiRatio,
            existingLoans: existingDebtsForRisk > 0 ? 1 : 0,
            riskScore: computedRiskScore,
            maxEligibleAmount: "₹\(Int(maxEligible).formatted())",
            recommendedTenure: "\(tenureMonths / 12) Years",
            aiRiskExplanation: self.aiRiskExplanation
        )
        
        let amountStr = formatIndianAmount(requestedAmount)
        
        let mappedEmiRecords: [LOEMIRecord] = {
            guard let activeLoan = activeLoans?.first, let schedule = activeLoan.emiSchedule else { return [] }
            let monthFormatter = DateFormatter()
            monthFormatter.dateFormat = "MMM yyyy"
            let shortFormatter = DateFormatter()
            shortFormatter.dateFormat = "d MMM"
            
            return schedule.map { emi in
                let emiStatus: EMIStatus = {
                    switch emi.status.lowercased() {
                    case "paid": return .paid
                    case "overdue": return .overdue
                    default: return .upcoming
                    }
                }()
                let monthStr = monthFormatter.string(from: emi.dueDate)
                let dueStr = shortFormatter.string(from: emi.dueDate)
                let paidStr: String? = {
                    if let pd = emi.paidDate {
                        return shortFormatter.string(from: pd)
                    }
                    return nil
                }()
                let amountStr = "₹" + String(Int(emi.amount))
                
                return LOEMIRecord(
                    month: monthStr,
                    amount: amountStr,
                    amountValue: emi.amount,
                    dueDate: dueStr,
                    paidDate: paidStr,
                    status: emiStatus
                )
            }
        }()
        
        return LOLoanApplication(
            id: String(id.prefix(8)).uppercased(),
            borrower: borrowerModel,
            loanType: loanTypeEnum,
            amount: amountStr,
            amountValue: requestedAmount,
            stage: stage,
            backendStatus: status,
            risk: risk,
            submissionDate: applicationDate ?? createdAt ?? Date(),
            tenure: "\(tenureMonths) Months",
            interestRate: interestRate.map { "\($0)%" } ?? loanProduct?.interestRate.map { "\($0)%" } ?? "N/A",
            documents: docs,
            riskProfile: riskProfile,
            emiRecords: mappedEmiRecords,
            queries: [],
            officerRemarks: officerRemarks ?? "",
            recommendedRate: nil,
            status: status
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
            officerName: (status == "disbursed" || status == "approved" || status == "rejected") 
                ? (assignedManager?.name ?? "Manager")
                : (assignedOfficer?.name ?? "N/A"),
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
        
        let monthlyIncome = borrower?.kycProfile?.monthlyIncome ?? 0
        let existingDebts: Double = borrower?.kycProfile?.existingDebts ?? 0
        let totalObligations = existingDebts + emi
        let foir = monthlyIncome > 0 ? (totalObligations / monthlyIncome) * 100 : 0
        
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
            creditScore: borrower?.kycProfile?.creditScore ?? 0,
            monthlyIncome: monthlyIncome,
            companyName: borrower?.kycProfile?.companyName ?? borrower?.kycProfile?.occupation ?? "N/A",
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
    let phone: String?
    let user: LOServerUser?
    let kycProfile: LOServerKYCProfile?
}

struct LOServerKYCProfile: Codable {
    let occupation: String?
    let companyName: String?
    let monthlyIncome: Double?
    let existingDebts: Double?
    let creditScore: Int?
    let currentAddressLine1: String?
    let currentAddressLine2: String?
    let currentCity: String?
    let currentState: String?
    let currentPincode: String?
}

struct LOServerUser: Codable {
    let email: String?
}

struct LOServerOfficerBasic: Codable {
    let name: String?
    let employeeCode: String?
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

struct LOServerActiveLoan: Codable {
    let id: String
    let loanStatus: String
    let disbursedAmount: Double
    let totalRepaidAmount: Double
    let emiSchedule: [LOServerEMIEntry]?
}

struct LOServerEMIEntry: Codable {
    let id: String
    let emiNumber: Int
    let dueDate: Date
    let amount: Double
    let principalAmount: Double
    let interestAmount: Double
    let paidAmount: Double
    let pendingAmount: Double
    let status: String
    let paidDate: Date?
}
