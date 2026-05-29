import SwiftUI

@Observable
class LOKYCViewModel {
    var pendingProfiles: [LOKYCProfileModel] = []
    var approvedProfiles: [LOKYCProfileModel] = []
    var rejectedProfiles: [LOKYCProfileModel] = []
    
    var isLoading = false
    var errorMessage: String? = nil
    
    func loadAssignedKYC() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let response: [LOKYCProfileResponse] = try await NetworkService.shared.request(path: "officer/kyc")
            
            let allProfiles = response.map { $0.toDomainModel() }
            
            self.pendingProfiles = allProfiles.filter { $0.status == .pending || $0.status == .submitted }
            self.approvedProfiles = allProfiles.filter { $0.status == .verified }
            self.rejectedProfiles = allProfiles.filter { $0.status == .reuploadRequired || $0.status == .rejected }
            
        } catch {
            self.errorMessage = "Failed to load KYC applications: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    func updateDocumentStatus(kycId: String, documentId: String, status: String, notes: String?) async -> Bool {
        do {
            struct DocumentStatusUpdate: Codable {
                let verificationStatus: String
                let officerNotes: String?
            }
            let body = DocumentStatusUpdate(verificationStatus: status, officerNotes: notes)
            let _: LOKYCDocumentResponse = try await NetworkService.shared.request(
                path: "officer/kyc/document/\(documentId)",
                method: "PATCH",
                body: body
            )
            return true
        } catch {
            self.errorMessage = "Failed to update document: \(error.localizedDescription)"
            return false
        }
    }
    
    func updateOverallStatus(kycId: String, status: String) async -> Bool {
        do {
            struct ProfileStatusUpdate: Codable {
                let status: String
            }
            let body = ProfileStatusUpdate(status: status)
            let _: LOKYCProfileResponse = try await NetworkService.shared.request(
                path: "officer/kyc/\(kycId)/status",
                method: "PATCH",
                body: body
            )
            return true
        } catch {
            self.errorMessage = "Failed to update KYC status: \(error.localizedDescription)"
            return false
        }
    }
}

// MARK: - Network Models

struct LOKYCProfileResponse: Codable {
    let id: String
    let overallStatus: String
    let borrower: LOKYCBorrowerResponse
    let documents: [LOKYCDocumentResponse]
    
    func toDomainModel() -> LOKYCProfileModel {
        var domainStatus: LOKYCStatus = .pending
        if overallStatus == "verified" { domainStatus = .verified }
        else if overallStatus == "submitted" { domainStatus = .submitted }
        else if overallStatus == "reuploadRequired" { domainStatus = .reuploadRequired }
        else if overallStatus == "rejected" { domainStatus = .rejected }
        
        let domainDocs = documents.map { $0.toDomainModel() }
        
        return LOKYCProfileModel(
            id: id,
            status: domainStatus,
            borrowerName: "\(borrower.firstName) \(borrower.lastName)",
            documents: domainDocs
        )
    }
}

struct LOKYCBorrowerResponse: Codable {
    let id: String
    let firstName: String
    let lastName: String
}

struct LOKYCDocumentResponse: Codable {
    let id: String
    let documentType: String
    let documentUrl: String
    let verificationStatus: String
    let officerNotes: String?
    
    func toDomainModel() -> LOKYCDocument {
        var status: LODocumentStatus = .pending
        if verificationStatus == "verified" { status = .verified }
        else if verificationStatus == "rejected" { status = .rejected }
        else if verificationStatus == "missing" { status = .missing }
        
        return LOKYCDocument(
            id: UUID(uuidString: id) ?? UUID(),
            name: documentType.capitalized,
            type: documentType,
            status: status,
            remarks: officerNotes ?? "",
            networkId: id,
            url: documentUrl
        )
    }
}

// MARK: - Domain Models for KYC

enum LOKYCStatus: String {
    case pending
    case submitted
    case verified
    case reuploadRequired
    case rejected
}

struct LOKYCProfileModel: Identifiable {
    let id: String
    let status: LOKYCStatus
    let borrowerName: String
    let documents: [LOKYCDocument]
}
