//
//  KYCNetworkService.swift
//  lms-admin
//

import Foundation

// MARK: - API Response Models

struct KYCBorrowerInfo: Codable, Identifiable {
    let id: String
    let firstName: String
    let middleName: String?
    let lastName: String
    let phone: String?
    let gender: String?
    let dateOfBirth: String?

    var fullName: String {
        [firstName, middleName, lastName].compactMap { $0 }.joined(separator: " ")
    }
}

struct KYCDocumentResponse: Codable, Identifiable {
    let id: String
    let documentType: String
    let documentUrl: String?
    let filename: String?
    let verificationStatus: String  // "pending" | "approved" | "rejected"
    let officerNotes: String?
    let reuploadRequired: Bool
    let uploadedAt: String?
}

struct KYCSubmissionResponse: Codable, Identifiable {
    let id: String
    let borrowerId: String
    let overallStatus: String  // "pending" | "submitted" | "verified" | "rejected" | "reupload_required"
    let officerAssignedId: String?
    let panNumber: String?
    let aadharNumber: String?
    let occupation: String?
    let companyName: String?
    let monthlyIncome: Double?
    let yearlyIncome: Double?
    let existingDebts: Double?
    let creditScore: Int?
    let permanentCity: String?
    let permanentState: String?
    let userPhotoUrl: String?
    let createdAt: String?
    let updatedAt: String?
    let borrower: KYCBorrowerInfo
    var documents: [KYCDocumentResponse]
}

struct DocumentViewUrlResponse: Codable {
    let url: String
}

struct VerifyDocumentRequest: Codable {
    let action: String  // "approved" | "rejected"
    let notes: String?
}

struct CompleteKYCRequest: Codable {
    let status: String  // "verified" | "rejected" | "reupload_required"
}

// MARK: - KYC Network Service

final class KYCNetworkService {
    static let shared = KYCNetworkService()
    private init() {}

    func fetchKYCSubmissions() async throws -> [KYCSubmissionResponse] {
        try await NetworkService.shared.request(path: "officer/kyc/submissions")
    }

    func fetchKYCSubmissionDetail(kycProfileId: String) async throws -> KYCSubmissionResponse {
        try await NetworkService.shared.request(path: "officer/kyc/submissions/\(kycProfileId)")
    }

    func verifyDocument(documentId: String, action: String, notes: String?) async throws -> KYCDocumentResponse {
        let body = VerifyDocumentRequest(action: action, notes: notes)
        return try await NetworkService.shared.request(
            path: "officer/kyc/documents/\(documentId)/verify",
            method: "PUT",
            body: body
        )
    }

    func completeKYCReview(kycProfileId: String, status: String) async throws -> KYCSubmissionResponse {
        let body = CompleteKYCRequest(status: status)
        return try await NetworkService.shared.request(
            path: "officer/kyc/submissions/\(kycProfileId)/complete",
            method: "PUT",
            body: body
        )
    }

    func getDocumentViewUrl(documentId: String) async throws -> String {
        let response: DocumentViewUrlResponse = try await NetworkService.shared.request(
            path: "officer/kyc/documents/\(documentId)/view"
        )
        return response.url
    }
}
