import SwiftUI

// MARK: - Manager Application API ViewModel
// Connects the Manager views to the backend API for applications.

@Observable
class ManagerApplicationAPIViewModel {
    var escalatedApplications: [LOServerApplication] = []
    var allApplications: [LOServerApplication] = []
    var isLoading = false
    var errorMessage: String? = nil
    /// True after the first successful dashboard load. Prevents re-fetching on tab switches.
    var hasLoadedOnce = false
    
    // Reports API state
    var reportsData: ReportsResponseData? = nil
    var isReportsLoading = false
    var reportsErrorMessage: String? = nil

    // MARK: - Computed Portfolio Metrics (from live data)

    var totalDisbursedAmount: Double {
        allApplications
            .filter { $0.status == "disbursed" }
            .reduce(0.0) { $0 + ($1.disbursedAmount ?? $1.approvedAmount ?? $1.requestedAmount) }
    }

    var disbursedAmountText: String {
        let inLakhs = totalDisbursedAmount / 100_000
        return "₹\(String(format: "%.1f", inLakhs))L"
    }

    var activeLoansCount: Int {
        allApplications.filter { $0.status == "disbursed" }.count
    }

    var pendingEscalatedCount: Int {
        allApplications.filter { $0.status == "escalated" }.count
    }

    var totalCollectionAmount: Double {
        allApplications.compactMap { $0.activeLoans?.first?.totalRepaidAmount }.reduce(0, +)
    }

    var collectionText: String {
        if totalCollectionAmount >= 100_000 {
            let inLakhs = totalCollectionAmount / 100_000
            return "₹\(String(format: "%.1f", inLakhs))L"
        } else if totalCollectionAmount >= 1_000 {
            let inK = totalCollectionAmount / 1_000
            return "₹\(String(format: "%.1f", inK))K"
        } else {
            return "₹\(Int(totalCollectionAmount))"
        }
    }

    // MARK: - Fetch Reports Data from API

    func loadReportsData(
        datePeriod: String,
        officerFilter: String,
        startDate: Date,
        endDate: Date
    ) async {
        await MainActor.run {
            self.isReportsLoading = true
            self.reportsErrorMessage = nil
        }
        
        do {
            var path = "manager/applications/reports"
            var queryItems: [URLQueryItem] = []
            
            queryItems.append(URLQueryItem(name: "datePeriod", value: datePeriod))
            queryItems.append(URLQueryItem(name: "officerFilter", value: officerFilter))
            
            if datePeriod == "Custom" {
                let formatter = DateFormatter()
                formatter.dateFormat = "yyyy-MM-dd"
                queryItems.append(URLQueryItem(name: "startDate", value: formatter.string(from: startDate)))
                queryItems.append(URLQueryItem(name: "endDate", value: formatter.string(from: endDate)))
            }
            
            if !queryItems.isEmpty {
                var components = URLComponents()
                components.queryItems = queryItems
                if let queryString = components.percentEncodedQuery {
                    path += "?" + queryString
                }
            }
            
            let response: ReportsResponseData = try await NetworkService.shared.request(
                path: path
            )
            
            await MainActor.run {
                self.reportsData = response
                self.isReportsLoading = false
            }
        } catch {
            await MainActor.run {
                self.reportsErrorMessage = "Failed to load reports: \(error.localizedDescription)"
                self.isReportsLoading = false
            }
        }
    }

    // MARK: - Fetch Escalated Applications (for PendingApprovalsView)

    func loadEscalatedApplications() async {
        isLoading = true
        errorMessage = nil

        do {
            let response: [LOServerApplication] = try await NetworkService.shared.request(
                path: "manager/applications"
            )
            self.escalatedApplications = response
        } catch {
            self.errorMessage = "Failed to load applications: \(error.localizedDescription)"
        }

        isLoading = false
    }

    // MARK: - Fetch All Applications (for portfolio metrics)

    func loadAllApplications(forceRefresh: Bool = false) async {
        if hasLoadedOnce && !forceRefresh { return }
        
        do {
            let response: [LOServerApplication] = try await NetworkService.shared.request(
                path: "manager/applications/all"
            )
            self.allApplications = response
            self.hasLoadedOnce = true
        } catch {
            print("Failed to load all applications: \(error)")
            // Fallback: use escalated list if all-apps endpoint not available
            self.allApplications = self.escalatedApplications
        }
    }
    
    // MARK: - Get Application Detail
    
    func getApplicationDetail(id: String) async -> LOServerApplication? {
        do {
            let app: LOServerApplication = try await NetworkService.shared.request(
                path: "manager/applications/\(id)"
            )
            return app
        } catch {
            self.errorMessage = "Failed to load details: \(error.localizedDescription)"
            return nil
        }
    }
    
    // MARK: - Reassign Officer
    
    func reassignOfficer(applicationId: String, newOfficerId: String) async -> Bool {
        do {
            struct ReassignBody: Codable {
                let newOfficerId: String
            }
            let body = ReassignBody(newOfficerId: newOfficerId)
            
            struct ReassignResponse: Codable {
                let success: Bool
                let message: String
            }
            
            let _: ReassignResponse = try await NetworkService.shared.request(
                path: "manager/applications/\(applicationId)/reassign",
                method: "PATCH",
                body: body
            )
            
            // Update local state to reflect the change immediately
            await MainActor.run {
                if let index = allApplications.firstIndex(where: { $0.id == applicationId }) {
                    allApplications[index].assignedOfficerId = newOfficerId
                }
                if let index = escalatedApplications.firstIndex(where: { $0.id == applicationId }) {
                    escalatedApplications[index].assignedOfficerId = newOfficerId
                }
            }
            
            return true
        } catch {
            await MainActor.run {
                self.errorMessage = "Failed to reassign officer: \(error.localizedDescription)"
            }
            return false
        }
    }
    
    // MARK: - Disburse Application
    
    func disburseApplication(applicationId: String, approvedAmount: Double, interestRate: Double, remarks: String) async -> Bool {
        do {
            struct DisburseBody: Codable {
                let approvedAmount: Double
                let interestRate: Double
                let managerRemarks: String
            }
            let body = DisburseBody(approvedAmount: approvedAmount, interestRate: interestRate, managerRemarks: remarks)
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "manager/applications/\(applicationId)/disburse",
                method: "PATCH",
                body: body
            )
            await loadEscalatedApplications()
            await loadAllApplications()
            return true
        } catch {
            self.errorMessage = "Failed to disburse: \(error.localizedDescription)"
            return false
        }
    }
    
    // MARK: - Reject Application
    
    func rejectApplication(applicationId: String, remarks: String) async -> Bool {
        do {
            struct RejectBody: Codable {
                let managerRemarks: String
            }
            let body = RejectBody(managerRemarks: remarks)
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "manager/applications/\(applicationId)/reject",
                method: "PATCH",
                body: body
            )
            await loadEscalatedApplications()
            await loadAllApplications()
            return true
        } catch {
            self.errorMessage = "Failed to reject: \(error.localizedDescription)"
            return false
        }
    }
    
    // MARK: - Send Back Application
    
    func sendBackApplication(applicationId: String, remarks: String) async -> Bool {
        do {
            struct SendBackBody: Codable {
                let managerRemarks: String
            }
            let body = SendBackBody(managerRemarks: remarks)
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "manager/applications/\(applicationId)/send-back",
                method: "PATCH",
                body: body
            )
            await loadEscalatedApplications()
            await loadAllApplications()
            return true
        } catch {
            self.errorMessage = "Failed to send back: \(error.localizedDescription)"
            return false
        }
    }
    // MARK: - Fetch Suggested Interest Rate (AI)

    struct AiSuggestionResponse: Codable {
        let suggestedRate: Double
        let explanation: String
        let aiFailed: Bool?
    }

    func getSuggestedInterestRate(applicationId: String) async -> (Double, String)? {
        do {
            let response: AiSuggestionResponse = try await NetworkService.shared.request(
                path: "manager/applications/\(applicationId)/suggest-rate"
            )
            
            if response.aiFailed == true {
                // Find application to get KYC profile
                let app = self.escalatedApplications.first(where: { $0.id == applicationId }) ?? self.allApplications.first(where: { $0.id == applicationId })
                let kyc = app?.borrower?.kycProfile
                
                let localExplanation = try? await AppleIntelligenceService.shared.generateLocalInterestRateExplanation(
                    suggestedRate: response.suggestedRate,
                    creditScore: kyc?.creditScore ?? 0,
                    dtiRatio: {
                        let income = kyc?.monthlyIncome ?? 0
                        return income > 0 ? Double(kyc?.existingDebts ?? 0) / income : 0.0
                    }(),
                    tenureMonths: app?.tenureMonths ?? 12,
                    employmentType: kyc?.occupation ?? "Unknown",
                    computedRiskScore: app?.riskScore ?? 50
                )
                
                return (response.suggestedRate, localExplanation ?? response.explanation)
            }
            
            return (response.suggestedRate, response.explanation)
        } catch {
            print("Failed to fetch suggested rate: \(error.localizedDescription)")
            return nil
        }
    }
}
