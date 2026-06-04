import Foundation
import SwiftUI
import Combine

// MARK: - Observable Borrower ViewModel

@Observable
public final class BorrowerViewModel {
    public var session: BorrowerSession
    public var isLoading: Bool = false
    public var error: BorrowerError?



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
    
    
    
    public let dataStore: BorrowerDataStore
    public var availableBranches: [Branch] = []
    public var loanProducts: [LoanProduct] = []
    public var isLoadingProducts: Bool = false
    
    public init(borrower: BorrowerProfile, dataStore: BorrowerDataStore) {
        self.dataStore = dataStore
        let existingSession = try? dataStore.startSession(borrowerId: borrower.id, deviceId: "default-device-id")
        self.session = existingSession ?? BorrowerSession(borrowerId: borrower.id, deviceId: "default-device-id")
    }
    
    // MARK: - Onboarding Flow
    
    public func fetchBranches() async {
        do {
            let fetchedBranches: [Branch] = try await NetworkService.shared.request(
                path: "borrower/branches",
                method: "GET",
                requiresAuth: false
            )
            self.availableBranches = fetchedBranches
        } catch {
            print("Failed to fetch branches: \(error)")
        }
    }

    /// Fetches active loan products from the backend, replacing MockData in LoanView.
    public func fetchLoanProducts() async {
        await MainActor.run { isLoadingProducts = true }
        defer { Task { @MainActor in isLoadingProducts = false } }
        do {
            let products: [LoanProduct] = try await NetworkService.shared.request(
                path: "products",
                method: "GET",
                requiresAuth: true
            )
            let activeProducts = products.filter { $0.isActive && !$0.isClosed }
            await MainActor.run { self.loanProducts = activeProducts }
        } catch {
            print("Failed to fetch loan products: \(error)")
        }
    }
    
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
    
    public func uploadMediaToS3(fileData: Data, filename: String, mimeType: String = "image/jpeg") async throws -> URL {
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
            mimeType: mimeType,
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
    
    public func refreshProfile() async {
        do {
            let dbProfile: BorrowerProfile = try await NetworkService.shared.request(path: "kyc/profile")
            self.session.kycProfile = dbProfile.kycProfile
            
            if dbProfile.kycProfile?.isVerified == true {
                self.session.completeOnboarding()
            }
            
            // Also update datastore if needed
            if let index = dataStore.borrowers.firstIndex(where: { $0.id == session.borrowerId }) {
                dataStore.borrowers[index] = dbProfile
            }
            try await saveSession()
        } catch {
            print("Failed to refresh profile: \(error)")
        }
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

        _ = try await NetworkService.shared.request(
            path: "loans/verify-razorpay-payment",
            method: "POST",
            body: body,
            requiresAuth: true
        ) as NetworkService.EmptyData
        
        await fetchActiveLoans()
    }

    public struct AiSuggestionResponse: Codable {
        public let suggestedRate: Double
        public let explanation: String
    }

    public struct RiskProfileDocument: Codable {
        public let documentType: String
        public let name: String
        public let documentUrl: String
    }

    public struct SuggestRateBody: Codable {
        public let productId: String
        public let amount: Double
        public let documents: [RiskProfileDocument]?
    }

    public func getSuggestedInterestRate(productId: String, amount: Double, documents: [RiskProfileDocument]?) async throws -> AiSuggestionResponse {
        let body = SuggestRateBody(productId: productId, amount: amount, documents: documents)
        return try await NetworkService.shared.request(
            path: "applications/suggest-rate",
            method: "POST",
            body: body,
            requiresAuth: true
        )
    }

    
    // MARK: - Loan Application Flow
    
    public func createNewLoanApplication(
        productId: String,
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
    
    // MARK: - Loan Application (Network-backed)
    
    public func createLoanApplicationOnServer(
        productId: String,
        requestedAmount: Double,
        tenureMonths: Int
    ) async throws -> LoanApplication {
        isLoading = true
        defer { isLoading = false }
        
        struct CreateBody: Codable {
            let productId: String
            let requestedAmount: Double
            let tenureMonths: Int
            let ifscCode: String?
        }
        let body = CreateBody(
            productId: productId,
            requestedAmount: requestedAmount,
            tenureMonths: tenureMonths,
            ifscCode: session.profile?.ifscCode
        )
        let app: LoanApplication = try await NetworkService.shared.request(
            path: "applications",
            method: "POST",
            body: body,
            requiresAuth: true
        )
        session.applications.append(app)
        return app
    }
    
    public func submitLoanApplicationOnServer(_ applicationId: UUID, requestedAmount: Double? = nil, tenureMonths: Int? = nil) async throws {
        isLoading = true
        defer { isLoading = false }
        
        struct UpdateBody: Codable {
            let status: String
            let requestedAmount: Double?
            let tenureMonths: Int?
        }
        let body = UpdateBody(status: "submitted", requestedAmount: requestedAmount, tenureMonths: tenureMonths)
        let updated: LoanApplication = try await NetworkService.shared.request(
            path: "applications/\(applicationId.uuidString)",
            method: "PUT",
            body: body,
            requiresAuth: true
        )
        if let idx = session.applications.firstIndex(where: { $0.id == applicationId }) {
            session.applications[idx] = updated
        }
    }
    
    public func addDocumentToApplicationOnServer(
        applicationId: UUID,
        documentType: String,
        name: String,
        documentUrl: String
    ) async throws {
        isLoading = true
        defer { isLoading = false }
        
        struct DocBody: Codable {
            let documentType: String
            let name: String
            let documentUrl: String
        }
        let body = DocBody(documentType: documentType, name: name, documentUrl: documentUrl)
        let _: NetworkService.EmptyData = try await NetworkService.shared.request(
            path: "applications/\(applicationId.uuidString)/documents",
            method: "POST",
            body: body,
            requiresAuth: true
        )
    }
    
    public func fetchApplications() async {
        do {
            let apps: [LoanApplication] = try await NetworkService.shared.request(
                path: "applications",
                method: "GET",
                requiresAuth: true
            )
            session.applications = apps
        } catch {
            print("Failed to fetch applications: \(error)")
        }
    }

    /// Deletes a draft loan application from the server and removes it locally.
    /// Only draft applications can be deleted by the borrower.
    public func deleteDraftApplication(_ application: LoanApplication) async throws {
        guard application.status == .draft else {
            throw BorrowerError.applicationIncomplete
        }
        let _: NetworkService.EmptyData = try await NetworkService.shared.request(
            path: "applications/\(application.id.uuidString)",
            method: "DELETE",
            requiresAuth: true
        )
        session.applications.removeAll { $0.id == application.id }
    }
    
    /// Instantly hides a rejected application from the borrower's dashboard
    /// by stamping [DISMISSED] into the local remarks field. This is synchronous
    /// so the card disappears the moment the user taps Close.
    public func locallyDismiss(_ application: LoanApplication) {
        guard application.status == .rejected else { return }
        if let idx = session.applications.firstIndex(where: { $0.id == application.id }) {
            let current = session.applications[idx].remarks ?? ""
            guard !current.contains("[DISMISSED]") else { return }
            session.applications[idx].remarks = current.isEmpty
                ? "[DISMISSED]"
                : "\(current) [DISMISSED]"
        }
    }

    /// Persists the dismiss to the server. Call after locallyDismiss so the
    /// UI update is instant. Errors are intentionally ignored — the local
    /// state has already been updated.
    public func syncDismissToServer(_ application: LoanApplication) async throws {
        let _: NetworkService.EmptyData = try await NetworkService.shared.request(
            path: "applications/\(application.id.uuidString.lowercased())/dismiss",
            method: "PUT",
            requiresAuth: true
        )
    }

    /// Fetches all documents for a specific loan application with signed S3 URLs.
    public func fetchApplicationDocuments(applicationId: UUID) async throws -> [LoanDocument] {
        let docs: [LoanDocument] = try await NetworkService.shared.request(
            path: "applications/\(applicationId.uuidString)/documents",
            method: "GET",
            requiresAuth: true
        )
        return docs
    }

    public func fetchProducts() async {
        do {
            let fetchedProducts: [LoanProduct] = try await NetworkService.shared.request(
                path: "products",
                method: "GET",
                requiresAuth: true
            )
            dataStore.products = fetchedProducts.filter { $0.isActive && !$0.isClosed }
        } catch {
            print("Failed to fetch products: \(error)")
        }
    }
    
    public func fetchActiveLoans() async {
        do {
            let fetchedLoans: [ActiveLoan] = try await NetworkService.shared.request(
                path: "loans",
                method: "GET",
                requiresAuth: true
            )
            session.activeLoans = fetchedLoans
        } catch {
            print("Failed to fetch active loans: \(error)")
        }
    }

    // MARK: - Load Once Flag
    /// Set to true after the first successful home dashboard load.
    /// Prevents re-fetching when switching tabs.
    public var hasLoadedHome = false

    /// Convenience wrapper called by .refreshable and the initial .task.
    public func refreshHome() async {
        await refreshProfile()
        await fetchApplications()
        await fetchActiveLoans()
        await fetchLoanProducts()
        await fetchProducts()
        hasLoadedHome = true
    }
    
    public func fetchSanctionLetters() async {
        do {
            let fetchedLetters: [SanctionLetter] = try await NetworkService.shared.request(
                path: "letters",
                method: "GET",
                requiresAuth: true
            )
            await MainActor.run {
                self.dataStore.sanctionLetters = fetchedLetters
            }
        } catch {
            print("Failed to fetch sanction letters: \(error)")
        }
    }
    
    // MARK: - EMI Management
    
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

        // Call backend API to record EMI payment
        struct PayEMIBody: Codable {
            let loanId: String
            let emiNumber: Int
            let amount: Double
        }
        let body = PayEMIBody(loanId: loanId.uuidString, emiNumber: emiNumber, amount: amount)
        
        let isDemo = TokenManager.shared.accessToken == "demo_access_token"
        
        if !isDemo {
            // The API returns the updated ActiveLoan
            let _: ActiveLoan = try await NetworkService.shared.request(
                path: "loans/pay-emi",
                method: "POST",
                body: body,
                requiresAuth: true
            )
            
            await fetchActiveLoans()
        } else {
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
    }
    
    @MainActor
    public func downloadEmiReceipt(loanId: UUID, emiId: UUID) async throws -> URL {
        let isDemo = TokenManager.shared.accessToken == "demo_access_token"
        
        if isDemo {
            // Generate a dummy PDF file for demo purposes
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("EMI_Receipt_Demo.pdf")
            let pdfData = "Dummy PDF Content".data(using: .utf8)!
            try pdfData.write(to: url)
            return url
        }
        
        let pdfData: Data = try await NetworkService.shared.downloadData(
            path: "loans/\(loanId.uuidString.lowercased())/emi/\(emiId.uuidString.lowercased())/receipt",
            requiresAuth: true
        )
        
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent("EMI_Receipt_\(emiId.uuidString.prefix(8)).pdf")
        try pdfData.write(to: fileURL)
        
        return fileURL
    }
    
    public func getEMISchedule(loanId: UUID) -> [EMIEntry]? {
        session.activeLoans.first(where: { $0.id == loanId })?.emiSchedule
    }
    
    public func getNextDueEMI(loanId: UUID) -> EMIEntry? {
        session.activeLoans.first(where: { $0.id == loanId })?.nextDueEMI
    }
    
    // MARK: - Notification Management
    
    public func fetchNotifications() async {
        let isDemo = TokenManager.shared.accessToken == "demo_access_token"
        if !isDemo {
            do {
                let fetched: [BorrowerNotification] = try await NetworkService.shared.request(
                    path: "notifications",
                    method: "GET",
                    requiresAuth: true
                )
                session.notifications = fetched
                
                // Initialize WebSocket after fetching notifications
                setupWebSocket()
            } catch {
                print("Failed to fetch notifications: \(error)")
            }
        } else {
            session.notifications = dataStore.notifications.filter { $0.recipientId == session.profile?.userId }
        }
    }
    
    private func setupWebSocket() {
        WebSocketManager.shared.onNewNotification = { [weak self] payload in
            // Parse payload into BorrowerNotification
            if let data = try? JSONSerialization.data(withJSONObject: payload),
               let newNotif = try? JSONDecoder().decode(BorrowerNotification.self, from: data) {
                
                // Avoid duplicates
                if !(self?.session.notifications.contains(where: { $0.id == newNotif.id }) ?? false) {
                    // Prepend new notification
                    self?.session.notifications.insert(newNotif, at: 0)
                }
            }
        }
        WebSocketManager.shared.connect()
    }
    
    public func markNotificationAsRead(_ notificationId: UUID) async throws {
        let isDemo = TokenManager.shared.accessToken == "demo_access_token"
        if !isDemo {
            do {
                // The server returns the updated notification which we can ignore, we'll just update locally to be snappy
                struct NotifResponse: Codable { }
                let _: NotifResponse = try await NetworkService.shared.request(
                    path: "notifications/\(notificationId.uuidString)/read",
                    method: "PUT",
                    requiresAuth: true
                )
                await MainActor.run { session.markNotificationRead(notificationId) }
            } catch {
                print("Failed to mark notification read: \(error)")
                throw error
            }
        } else {
            session.markNotificationRead(notificationId)
            dataStore.syncSession()
            try await saveSession()
        }
    }
    
    public func clearAllNotifications() async {
        let isDemo = TokenManager.shared.accessToken == "demo_access_token"
        if !isDemo {
            do {
                let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                    path: "notifications",
                    method: "DELETE",
                    requiresAuth: true
                )
                await MainActor.run { session.notifications.removeAll() }
            } catch {
                print("Failed to clear notifications: \(error)")
            }
        } else {
            session.notifications.removeAll()
            dataStore.notifications.removeAll(where: { $0.recipientId == session.profile?.userId })
        }
    }

    // MARK: - Profile Management

    public func updateProfile(_ profile: BorrowerProfile) async throws {
        isLoading = true
        defer { isLoading = false }

        let _: NetworkService.EmptyData = try await NetworkService.shared.request(
            path: "kyc/profile",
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

    // MARK: - Branch Lookup

    public struct BranchResponse: Codable, Identifiable {
        public var id: String { ifscCode }
        public let name: String
        public let ifscCode: String
        public let city: String?
        public let state: String?
    }

    public func searchBranches(query: String) async throws -> [BranchResponse] {
        return try await NetworkService.shared.request(
            path: "kyc/branches?search=\(query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")",
            method: "GET",
            requiresAuth: true
        )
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
        WebSocketManager.shared.disconnect()
        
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

    /// Requests account deactivation from the backend.
    /// Throws `DeactivationError` if blocked due to active loans / pending applications.
    public func requestDeactivation() async throws {
        isLoading = true
        defer { Task { @MainActor in isLoading = false } }

        struct DeactivationResponse: Codable {
            let status: String?
        }

        do {
            let _: DeactivationResponse = try await NetworkService.shared.request(
                path: "user/deactivate-request",
                method: "POST",
                requiresAuth: true
            )
        } catch let networkError as NetworkService.NetworkError {
            // Map server error messages to typed DeactivationError
            if case .apiError(let message) = networkError {
                let lower = message.lowercased()
                if lower.contains("active") && lower.contains("loan") {
                    throw DeactivationError.activeLoans
                } else if lower.contains("pending") || lower.contains("application") {
                    throw DeactivationError.pendingApplications
                }
                throw DeactivationError.serverError(message)
            }
            throw DeactivationError.serverError(networkError.localizedDescription)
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
