import SwiftUI

// MARK: - Manager Application API ViewModel
// Connects the Manager views to the backend API for escalated applications.

@Observable
class ManagerApplicationAPIViewModel {
    var escalatedApplications: [LOServerApplication] = []
    var isLoading = false
    var errorMessage: String? = nil
    
    // MARK: - Fetch Escalated Applications
    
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
            return true
        } catch {
            self.errorMessage = "Failed to send back: \(error.localizedDescription)"
            return false
        }
    }
}
