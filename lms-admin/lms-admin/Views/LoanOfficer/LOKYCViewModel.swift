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
    
    /// Verify a document (sends "approved" to backend)
    func verifyDocument(kycId: String, documentId: String) async -> Bool {
        do {
            struct DocumentStatusUpdate: Codable {
                let verificationStatus: String
                let officerNotes: String?
            }
            let body = DocumentStatusUpdate(verificationStatus: "approved", officerNotes: nil)
            let _: LOKYCDocumentResponse = try await NetworkService.shared.request(
                path: "officer/kyc/document/\(documentId)",
                method: "PATCH",
                body: body
            )
            return true
        } catch {
            self.errorMessage = "Failed to verify document: \(error.localizedDescription)"
            return false
        }
    }
    
    /// Request resubmission of a document (sends "rejected" with reuploadRequired flag + notes)
    func requestResubmission(kycId: String, documentId: String, notes: String) async -> Bool {
        do {
            struct DocumentStatusUpdate: Codable {
                let verificationStatus: String
                let officerNotes: String?
            }
            let body = DocumentStatusUpdate(verificationStatus: "rejected", officerNotes: notes)
            let _: LOKYCDocumentResponse = try await NetworkService.shared.request(
                path: "officer/kyc/document/\(documentId)",
                method: "PATCH",
                body: body
            )
            return true
        } catch {
            self.errorMessage = "Failed to request resubmission: \(error.localizedDescription)"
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
    let userPhotoUrl: String?
    let digitalSignatureUrl: String?
    let borrower: LOKYCBorrowerResponse
    let documents: [LOKYCDocumentResponse]
    
    func toDomainModel() -> LOKYCProfileModel {
        var domainStatus: LOKYCStatus = .pending
        if overallStatus == "verified" { domainStatus = .verified }
        else if overallStatus == "submitted" { domainStatus = .submitted }
        else if overallStatus == "reupload_required" { domainStatus = .reuploadRequired }
        else if overallStatus == "rejected" { domainStatus = .rejected }
        
        let domainDocs = documents.map { $0.toDomainModel() }
        
        // Add userPhoto and digitalSignature as viewable documents if available
        var allDocs = domainDocs
        if let photoUrl = userPhotoUrl, !photoUrl.isEmpty {
            allDocs.append(LOKYCDocument(
                name: "Live Photograph",
                type: "photograph",
                status: .verified,
                remarks: "",
                networkId: nil,
                url: photoUrl
            ))
        }
        if let sigUrl = digitalSignatureUrl, !sigUrl.isEmpty {
            allDocs.append(LOKYCDocument(
                name: "Digital Signature",
                type: "signature",
                status: .verified,
                remarks: "",
                networkId: nil,
                url: sigUrl
            ))
        }
        
        return LOKYCProfileModel(
            id: id,
            status: domainStatus,
            borrowerName: "\(borrower.firstName) \(borrower.lastName)",
            documents: allDocs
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
    let reuploadRequired: Bool?
    
    func toDomainModel() -> LOKYCDocument {
        // Map Prisma KYCDocumentStatus: pending | approved | rejected
        var status: LODocumentStatus = .pending
        if verificationStatus == "approved" { status = .verified }
        else if verificationStatus == "rejected" {
            // If reuploadRequired is true, show as resubmit
            if reuploadRequired == true {
                status = .resubmit
            } else {
                status = .rejected
            }
        }
        
        // Map document types to user-friendly names
        let displayName = Self.displayName(for: documentType)
        
        return LOKYCDocument(
            id: UUID(uuidString: id) ?? UUID(),
            name: displayName,
            type: documentType,
            status: status,
            remarks: officerNotes ?? "",
            networkId: id,
            url: documentUrl
        )
    }
    
    static func displayName(for type: String) -> String {
        let lower = type.lowercased()
        if lower.contains("aadhaar") && lower.contains("front") { return "Aadhaar Card (Front)" }
        if lower.contains("aadhaar") && lower.contains("back") { return "Aadhaar Card (Back)" }
        if lower.contains("aadhaar") { return "Aadhaar Card" }
        if lower.contains("pan") { return "PAN Card" }
        if lower.contains("photo") || lower.contains("photograph") || lower.contains("selfie") { return "Live Photograph" }
        if lower.contains("signature") { return "Digital Signature" }
        return type.capitalized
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
