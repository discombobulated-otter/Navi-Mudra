import Foundation
import SwiftUI
import Combine

// MARK: - Observable Borrower ViewModel

@Observable
public final class BorrowerViewModel {
    public var session: BorrowerSession
    public var isLoading: Bool = false
    public var error: BorrowerError?
    
<<<<<<< Updated upstream
=======
    public struct Branch: Codable, Hashable {
        public let name: String
        public let ifscCode: String
        public let city: String?
        public let state: String?
    }

    public struct RazorpayOrderResponse: Codable {
        public let order: RazorpayOrder
        public let key: RazorpayKeyConfig
        public let amount: Double
        public let emi: EMIEntry
    }

    public struct RazorpayOrder: Codable {
        public let id: String
        public let amount: Int
        public let currency: String
        public let receipt: String?
    }

    public struct RazorpayKeyConfig: Codable {
        public let keyId: String?
        public let enabled: Bool
    }

    public struct RazorpayVerificationPayload: Codable {
        public let loanId: String
        public let emiNumber: Int
        public let razorpay_order_id: String
        public let razorpay_payment_id: String
        public let razorpay_signature: String
        public let amount: Double
        public let paymentMethod: String?
    }
    public var availableBranches: [Branch] = []
    
>>>>>>> Stashed changes
    public let dataStore: BorrowerDataStore
    
    public init(borrower: BorrowerProfile, dataStore: BorrowerDataStore) {
        self.dataStore = dataStore
        let existingSession = try? dataStore.startSession(borrowerId: borrower.id, deviceId: "default-device-id")
        self.session = existingSession ?? BorrowerSession(borrowerId: borrower.id, deviceId: "default-device-id")
    }
    
    // MARK: - Onboarding Flow
    
    public func completeOnboarding() async throws {
        isLoading = true
        defer { isLoading = false }
        
        // Validate KYC is complete
        guard let kyc = session.kycProfile, kyc.isVerified else {
            throw BorrowerError.kycNotComplete
        }
        
        session.completeOnboarding()
        try await saveSession()
    }
    
    // MARK: - KYC Management
    
    public func uploadProfilePictureToCloudinary(fileData: Data, filename: String) async throws -> URL {
        isLoading = true
        defer { isLoading = false }
        
        struct CloudinaryData: Codable {
            let url: String
        }
        
        let response: CloudinaryData = try await NetworkService.shared.uploadFile(
            path: "upload/cloudinary",
            fileData: fileData,
            filename: filename,
            mimeType: "image/jpeg",
            requiresAuth: true
        )
        
        guard let url = URL(string: response.url) else {
            throw BorrowerError.unknownError
        }
        
        return url
    }

    public func uploadMediaToS3(fileData: Data, filename: String) async throws -> URL {
        isLoading = true
        defer { isLoading = false }
        
        // NetworkService.uploadFile already unwraps the ApiResponseEnvelope,
        // returning envelope.data as T. The backend sends: { "data": { "url": "..." } }
        // so T here is the inner object with just a `url` field.
        struct S3Data: Codable {
            let url: String
        }
        
        let response: S3Data = try await NetworkService.shared.uploadFile(
            path: "upload/s3bucket",
            fileData: fileData,
            filename: filename,
            mimeType: "image/jpeg",
            requiresAuth: true
        )
        
        guard let url = URL(string: response.url) else {
            throw BorrowerError.unknownError
        }
        
        return url
    }

    
    public func uploadKYCDocument(documentType: String, documentUrl: URL, filename: String? = nil) async throws {
        isLoading = true
        defer { isLoading = false }
        
        struct DocUploadBody: Codable {
            let documentType: String
            let documentUrl: String
            let filename: String?
        }
        let body = DocUploadBody(documentType: documentType, documentUrl: documentUrl.absoluteString, filename: filename)
        let _: NetworkService.EmptyData = try await NetworkService.shared.request(
            path: "kyc/document",
            method: "POST",
            body: body,
            requiresAuth: true
        )
        
        _ = try dataStore.addKYCDocument(borrowerId: session.borrowerId, documentType: documentType, documentUrl: documentUrl)
        
        // Refresh session
        if let updatedSession = dataStore.currentSession {
            self.session = updatedSession
        }
        
        try await saveSession()
    }
    
    public func reuploadKYCDocument(documentId: UUID, documentType: String, documentUrl: URL, filename: String? = nil) async throws {
        isLoading = true
        defer { isLoading = false }
        
        struct DocUploadBody: Codable {
            let documentType: String
            let documentUrl: String
            let filename: String?
        }
        let body = DocUploadBody(documentType: documentType, documentUrl: documentUrl.absoluteString, filename: filename)
        let _: NetworkService.EmptyData = try await NetworkService.shared.request(
            path: "kyc/document/\(documentId.uuidString)",
            method: "PUT",
            body: body,
            requiresAuth: true
        )
        
        guard var kyc = session.kycProfile else {
            throw BorrowerError.kycNotComplete
        }
        
        guard let index = kyc.documents.firstIndex(where: { $0.id == documentId }) else {
            throw BorrowerError.documentNotFound
        }
        
        let doc = KYCDocument(kycProfileId: kyc.id, documentType: documentType, documentUrl: documentUrl)
        kyc.documents[index] = doc
        kyc.overallStatus = .submitted
        kyc.updatedAt = Date()
        
        session.kycProfile = kyc
        if let idx = dataStore.kycProfiles.firstIndex(where: { $0.id == kyc.id }) {
            dataStore.kycProfiles[idx] = kyc
        }
        dataStore.syncSession()
        
        try await saveSession()
    }
    
    // MARK: - Loan Application Flow
    
    public func createNewLoanApplication(
        productId: UUID,
        requestedAmount: Double,
        tenureMonths: Int
    ) throws -> LoanApplication {
        guard session.canApplyForLoan else {
            throw BorrowerError.cannotApplyForLoan
        }
        
        let application = try dataStore.createLoanApplication(
            borrowerId: session.borrowerId,
            productId: productId,
            requestedAmount: requestedAmount,
            tenureMonths: tenureMonths
        )
        
        session.applications = dataStore.applications.filter { $0.borrowerId == session.borrowerId }
        return application
    }
    
    public func createNewLoanApplication(
        loanType: LoanType,
        amount: Double,
        duration: Int,
        interestRate: Double
    ) throws -> LoanApplication {
        guard let product = dataStore.products.first(where: { $0.loanType == loanType }) else {
            throw BorrowerError.cannotApplyForLoan
        }
        var app = try createNewLoanApplication(productId: product.id, requestedAmount: amount, tenureMonths: duration)
        app.interestRate = interestRate
        return app
    }
    
    public func saveDraftApplication(_ application: LoanApplication) async throws {
        var appToSave = application
        appToSave.status = .draft
        
        try dataStore.updateLoanApplication(appToSave)
        
        session.applications = dataStore.applications.filter { $0.borrowerId == session.borrowerId }
        session.lastActivityAt = Date()
        try await saveSession()
    }
    
    public func submitLoanApplication(_ application: LoanApplication) async throws {
        guard BorrowerFlowValidator.canSubmitApplication(application) else {
            throw BorrowerError.applicationIncomplete
        }
        
        var appToSubmit = application
        appToSubmit.status = .submitted
        appToSubmit.applicationDate = Date()
        
        try dataStore.updateLoanApplication(appToSubmit)
        
        session.applications = dataStore.applications.filter { $0.borrowerId == session.borrowerId }
        session.lastActivityAt = Date()
        try await saveSession()
        
        dataStore.addNotification(
            recipientId: session.profile?.userId ?? session.borrowerId,
            type: .loanUpdate,
            title: "Application Submitted",
            message: "Your \(application.loanType.rawValue) loan application has been submitted for review.",
            metadata: ["applicationId": application.id.uuidString]
        )
        
        session.notifications = dataStore.notifications.filter { $0.recipientId == session.profile?.userId }
    }
    
    public func addDocumentToApplication(_ document: LoanDocument, applicationId: UUID) async throws {
        guard let index = session.applications.firstIndex(where: { $0.id == applicationId }) else {
            throw BorrowerError.applicationNotFound
        }
        
        var app = session.applications[index]
        app.documents.append(document)
        
        try dataStore.updateLoanApplication(app)
        session.applications[index] = app
        session.lastActivityAt = Date()
        try await saveSession()
    }
    
    // MARK: - EMI Management

    public func createRazorpayOrder(loanId: UUID, emiNumber: Int, amount: Double) async throws -> RazorpayOrderResponse {
        struct CreateOrderBody: Codable {
            let loanId: String
            let emiNumber: Int
            let amount: Double
        }

        let body = CreateOrderBody(loanId: loanId.uuidString, emiNumber: emiNumber, amount: amount)
        return try await NetworkService.shared.request(
            path: "loans/create-razorpay-order",
            method: "POST",
            body: body,
            requiresAuth: true
        )
    }

    public func verifyRazorpayPayment(orderId: String, paymentId: String, signature: String, loanId: UUID, emiNumber: Int, amount: Double, paymentMethod: String?) async throws {
        let body = RazorpayVerificationPayload(
            loanId: loanId.uuidString,
            emiNumber: emiNumber,
            razorpay_order_id: orderId,
            razorpay_payment_id: paymentId,
            razorpay_signature: signature,
            amount: amount,
            paymentMethod: paymentMethod
        )

        let _: NetworkService.EmptyData = try await NetworkService.shared.request(
            path: "loans/verify-razorpay-payment",
            method: "POST",
            body: body,
            requiresAuth: true
        )

        await fetchActiveLoans()
    }

    public func payEMI(loanId: UUID, emiNumber: Int, amount: Double) async throws {
        guard let loanIndex = session.activeLoans.firstIndex(where: { $0.id == loanId }) else {
            throw BorrowerError.loanNotFound
        }
        
        var loan = session.activeLoans[loanIndex]
        guard let emiIndex = loan.emiSchedule.firstIndex(where: { $0.emiNumber == emiNumber }) else {
            throw BorrowerError.emiNotFound
        }
        
        let emi = loan.emiSchedule[emiIndex]
        guard BorrowerFlowValidator.canPayEMI(emi) else {
            throw BorrowerError.emiCannotBePaid
        }
        
        loan.emiSchedule[emiIndex].status = .paid
        loan.emiSchedule[emiIndex].paidDate = Date()
        loan.emiSchedule[emiIndex].pendingAmount = 0
        loan.totalRepaidAmount += amount
        
        if loan.totalEMIsPending == 0 {
            loan.loanStatus = .closed
            loan.actualClosureDate = Date()
        }
        
        if let idx = dataStore.activeLoans.firstIndex(where: { $0.id == loanId }) {
            dataStore.activeLoans[idx] = loan
        }
        session.activeLoans[loanIndex] = loan
        session.lastActivityAt = Date()
        try await saveSession()
        
        dataStore.addNotification(
            recipientId: session.profile?.userId ?? session.borrowerId,
            type: .emiReminder,
            title: "EMI Payment Successful",
            message: "Your EMI #\(emiNumber) of ₹\(Int(amount)) has been paid successfully.",
            metadata: ["loanId": loanId.uuidString, "emiNumber": String(emiNumber)]
        )
        
        session.notifications = dataStore.notifications.filter { $0.recipientId == session.profile?.userId }
    }
    
    public func getEMISchedule(loanId: UUID) -> [EMIEntry]? {
        session.activeLoans.first(where: { $0.id == loanId })?.emiSchedule
    }
    
    public func getNextDueEMI(loanId: UUID) -> EMIEntry? {
        session.activeLoans.first(where: { $0.id == loanId })?.nextDueEMI
    }
    
    // MARK: - Notification Management
    
    public func markNotificationAsRead(_ notificationId: UUID) async throws {
        session.markNotificationRead(notificationId)
        dataStore.syncSession()
        try await saveSession()
    }
    
    public func clearAllNotifications() {
        session.notifications.removeAll()
        dataStore.notifications.removeAll(where: { $0.recipientId == session.profile?.userId })
    }

    // MARK: - Profile Management

    /// Fetches the borrower's profile from the backend and updates session.profile.
    /// The backend returns profilePictureUrl, email (from user), kycStatus, etc.
    public func fetchProfile() async throws {
        isLoading = true
        defer { isLoading = false }

        // Response shape from GET /borrower/me/profile
        struct ProfileResponse: Codable {
            let id: UUID
            let userId: UUID
            let firstName: String
            let middleName: String?
            let lastName: String
            let gender: String?
            let dateOfBirth: Date?
            let phone: String?
            let email: String?           // joined from users table
            let educationQualification: String?
            let nationality: String?
            let profilePictureUrl: String?
            let kycStatus: String?       // overallStatus from kycProfile
            let kycVerifiedAt: Date?
            let createdAt: Date
            let updatedAt: Date
        }

        let response: ProfileResponse = try await NetworkService.shared.request(
            path: "borrower/me/profile",
            method: "GET",
            requiresAuth: true
        )

        // Merge the fresh data into session.profile, preserving any locally-held fields
        var updated = session.profile ?? BorrowerProfile(
            userId: response.userId,
            firstName: response.firstName,
            lastName: response.lastName
        )
        updated.firstName            = response.firstName
        updated.lastName             = response.lastName
        updated.gender               = response.gender
        updated.dateOfBirth          = response.dateOfBirth
        updated.phone                = response.phone
        updated.email                = response.email
        updated.educationQualification = response.educationQualification
        updated.nationality          = response.nationality
        updated.profilePictureUrl    = response.profilePictureUrl
        updated.updatedAt            = response.updatedAt

        session.profile = updated
        session.lastActivityAt = Date()
    }

    public func updateProfile(_ profile: BorrowerProfile) async throws {
        isLoading = true
        defer { isLoading = false }

        let _: NetworkService.EmptyData = try await NetworkService.shared.request(
            path: "borrower/me/profile",
            method: "PUT",
            body: profile,
            requiresAuth: true
        )

        var updatedProfile = profile
        updatedProfile.updatedAt = Date()

        if dataStore.borrowers.contains(where: { $0.id == updatedProfile.id }) {
            try dataStore.updateBorrowerProfile(updatedProfile)
        }

        session.profile = updatedProfile
        session.lastActivityAt = Date()
        try await saveSession()
    }

    public func createSupportTicket(title: String, description: String) async throws {
        guard let userId = session.profile?.userId else {
            throw BorrowerError.profileNotFound
        }

        isLoading = true
        defer { isLoading = false }

        _ = dataStore.createSupportTicket(userId: userId, title: title, description: description)
        dataStore.addNotification(
            recipientId: userId,
            type: .general,
            title: "Support request received",
            message: "We created a ticket for your request. Our team will respond soon."
        )
        session.notifications = dataStore.notifications.filter { $0.recipientId == userId }
        session.lastActivityAt = Date()
        try await saveSession()
    }

//    public func logout() {
//        session.isLoggedIn = false
//        session.sessionToken = nil
//        session.lastActivityAt = Date()
//        dataStore.endSession()
//    }
    
    // MARK: - Authentication / Session Control
    
    public func logout() {
        dataStore.endSession()
        session.isLoggedIn = false
        let token = TokenManager.shared.accessToken
        TokenManager.shared.clearTokens()
        
        if token != nil {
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
    
    
    // MARK: - Data Persistence
    
    private func saveSession() async throws {
        try? await Task.sleep(nanoseconds: 100_000_000) // Simulate network delay
    }
}

// MARK: - Error Handling

public enum BorrowerError: LocalizedError {
    case kycNotComplete
    case cannotApplyForLoan
    case applicationIncomplete
    case applicationNotFound
    case documentNotFound
    case profileNotFound
    case loanNotFound
    case emiNotFound
    case emiCannotBePaid
    case networkError
    case unknownError
    
    public var errorDescription: String? {
        switch self {
        case .kycNotComplete:
            return "KYC verification is not complete. Please complete your KYC first."
        case .cannotApplyForLoan:
            return "You cannot apply for a loan at this time. Please complete onboarding and KYC."
        case .applicationIncomplete:
            return "Please fill all required fields and attach necessary documents."
        case .applicationNotFound:
            return "The application could not be found."
        case .documentNotFound:
            return "The document could not be found."
        case .profileNotFound:
            return "Profile details could not be found."
        case .loanNotFound:
            return "The loan record could not be found."
        case .emiNotFound:
            return "The EMI record could not be found."
        case .emiCannotBePaid:
            return "This EMI cannot be paid at this time."
        case .networkError:
            return "A network error occurred. Please try again."
        case .unknownError:
            return "An unknown error occurred."
        }
    }
}

// MARK: - Sample Usage

extension BorrowerViewModel {
    public static func createSampleBorrower(dataStore: BorrowerDataStore) -> BorrowerViewModel {
        let profile = BorrowerProfile(
            userId: UUID(),
            firstName: "Rajesh",
            lastName: "Kumar"
        )
        _ = dataStore.createBorrowerProfile(userId: profile.userId, firstName: profile.firstName, lastName: profile.lastName)
        return BorrowerViewModel(borrower: profile, dataStore: dataStore)
    }
}
