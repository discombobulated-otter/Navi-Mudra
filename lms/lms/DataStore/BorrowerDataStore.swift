import Foundation

@Observable
public final class BorrowerDataStore {
    // Core data collections
    public var borrowers: [BorrowerProfile] = []
    public var kycProfiles: [KYCProfile] = []
    public var products: [LoanProduct] = []
    public var applications: [LoanApplication] = []
    public var activeLoans: [ActiveLoan] = []
    public var notifications: [BorrowerNotification] = []
    public var supportTickets: [SupportTicket] = []
    public var messages: [LoanMessage] = []
    public var sanctionLetters: [SanctionLetter] = []
    
    // Session state
    public var currentSession: BorrowerSession?
    
    public init() {
        seedMockProducts()
    }
    
    // MARK: - Profile Management
    
    public func createBorrowerProfile(userId: UUID, firstName: String, lastName: String) -> BorrowerProfile {
        let profile = BorrowerProfile(userId: userId, firstName: firstName, lastName: lastName)
        borrowers.append(profile)
        return profile
    }
    
    public func getBorrowerProfile(id: UUID) -> BorrowerProfile? {
        borrowers.first(where: { $0.id == id })
    }
    
    public func updateBorrowerProfile(_ profile: BorrowerProfile) throws {
        guard let index = borrowers.firstIndex(where: { $0.id == profile.id }) else {
            throw BorrowerStoreError.profileNotFound
        }
        borrowers[index] = profile
        
        // Sync with session if active
        if currentSession?.borrowerId == profile.id {
            currentSession?.profile = profile
        }
    }
    
    // MARK: - Session Management
    
    public func startSession(borrowerId: UUID, deviceId: String) throws -> BorrowerSession {
        guard let profile = getBorrowerProfile(id: borrowerId) else {
            throw BorrowerStoreError.profileNotFound
        }
        
        var session = BorrowerSession(borrowerId: borrowerId, deviceId: deviceId)
        session.isLoggedIn = true
        session.sessionToken = UUID().uuidString
        session.profile = profile
        
        // Fetch existing KYC, applications, loans, notifications
        session.kycProfile = kycProfiles.first(where: { $0.borrowerId == borrowerId })
        session.applications = applications.filter { $0.borrowerId == borrowerId }
        session.activeLoans = activeLoans.filter { $0.borrowerId == borrowerId }
        session.notifications = notifications.filter { $0.recipientId == profile.userId }
        
        self.currentSession = session
        return session
    }
    
    public func endSession() {
        currentSession = nil
    }
    
    public func syncSession() {
        guard let session = currentSession else { return }
        
        // Sync any session changes back to our central arrays
        if let kyc = session.kycProfile {
            if let index = kycProfiles.firstIndex(where: { $0.id == kyc.id }) {
                kycProfiles[index] = kyc
            } else {
                kycProfiles.append(kyc)
            }
        }
        
        for app in session.applications {
            if let index = applications.firstIndex(where: { $0.id == app.id }) {
                applications[index] = app
            } else {
                applications.append(app)
            }
        }
        
        for loan in session.activeLoans {
            if let index = activeLoans.firstIndex(where: { $0.id == loan.id }) {
                activeLoans[index] = loan
            } else {
                activeLoans.append(loan)
            }
        }
        
        for notification in session.notifications {
            if let index = notifications.firstIndex(where: { $0.id == notification.id }) {
                notifications[index] = notification
            } else {
                notifications.append(notification)
            }
        }
    }
    
    // MARK: - KYC Profile Management
    
    public func getOrCreateKYCProfile(borrowerId: UUID) -> KYCProfile {
        if let existing = kycProfiles.first(where: { $0.borrowerId == borrowerId }) {
            return existing
        }
        
        let newKYC = KYCProfile(borrowerId: borrowerId)
        kycProfiles.append(newKYC)
        
        if currentSession?.borrowerId == borrowerId {
            currentSession?.kycProfile = newKYC
        }
        
        return newKYC
    }
    
    public func addKYCDocument(borrowerId: UUID, documentType: String, documentUrl: URL) throws -> KYCDocument {
        var kyc = getOrCreateKYCProfile(borrowerId: borrowerId)
        let doc = KYCDocument(kycProfileId: kyc.id, documentType: documentType, documentUrl: documentUrl)
        kyc.documents.append(doc)
        kyc.overallStatus = .submitted
        kyc.updatedAt = Date()
        
        if let index = kycProfiles.firstIndex(where: { $0.id == kyc.id }) {
            kycProfiles[index] = kyc
        }
        
        if currentSession?.borrowerId == borrowerId {
            currentSession?.kycProfile = kyc
            currentSession?.currentOnboardingStep = .kycVerification
        }
        
        return doc
    }
    
    // MARK: - Loan Applications
    
    public func createLoanApplication(
        borrowerId: UUID,
        productId: String,
        requestedAmount: Double,
        tenureMonths: Int
    ) throws -> LoanApplication {
        guard let product = products.first(where: { $0.id == productId }) else {
            throw BorrowerStoreError.productNotFound
        }
        
        let app = LoanApplication(
            borrowerId: borrowerId,
            loanProductId: productId,
            loanType: product.loanType,
            requestedAmount: requestedAmount,
            tenureMonths: tenureMonths
        )
        
        applications.append(app)
        
        if currentSession?.borrowerId == borrowerId {
            currentSession?.applications.append(app)
        }
        
        return app
    }
    
    public func updateLoanApplication(_ application: LoanApplication) throws {
        guard let index = applications.firstIndex(where: { $0.id == application.id }) else {
            throw BorrowerStoreError.applicationNotFound
        }
        applications[index] = application
        
        if let session = currentSession, session.borrowerId == application.borrowerId {
            if let sIndex = currentSession?.applications.firstIndex(where: { $0.id == application.id }) {
                currentSession?.applications[sIndex] = application
            } else {
                currentSession?.applications.append(application)
            }
        }
    }
    
    // MARK: - Sanction Letters
    
    public func getSanctionLetter(applicationId: UUID) -> SanctionLetter? {
        sanctionLetters.first(where: { $0.applicationId == applicationId })
    }
    
    public func acceptSanctionLetter(letterId: UUID) throws {
        guard let index = sanctionLetters.firstIndex(where: { $0.id == letterId }) else {
            throw BorrowerStoreError.sanctionLetterNotFound
        }
        
        var letter = sanctionLetters[index]
        letter.status = .accepted
        letter.acceptedAt = Date()
        sanctionLetters[index] = letter
        
        // Find application and transition status to approved/active
        if let appIndex = applications.firstIndex(where: { $0.id == letter.applicationId }) {
            var app = applications[appIndex]
            app.status = .approved
            app.approvalDate = Date()
            app.approvedAmount = letter.sanctionAmount
            app.interestRate = letter.sanctionInterestRate
            app.tenureMonths = letter.tenureMonths
            app.emiAmount = letter.monthlyEmi
            app.totalRepayment = letter.totalRepayableAmount
            applications[appIndex] = app
            
            if currentSession?.borrowerId == letter.borrowerId {
                if let sIndex = currentSession?.applications.firstIndex(where: { $0.id == app.id }) {
                    currentSession?.applications[sIndex] = app
                }
            }
        }
    }
    
    // MARK: - Active Loans & repayments
    
    public func disburseLoan(applicationId: UUID) throws -> ActiveLoan {
        guard let appIndex = applications.firstIndex(where: { $0.id == applicationId }) else {
            throw BorrowerStoreError.applicationNotFound
        }
        
        var app = applications[appIndex]
        app.status = .disbursed
        app.disbursementDate = Date()
        app.outstandingBalance = app.totalRepayment ?? (app.requestedAmount * 1.1)
        app.disbursedAmount = app.approvedAmount ?? app.requestedAmount
        applications[appIndex] = app
        
        // Generate EMI Schedule
        let loanId = UUID()
        var schedule: [EMIEntry] = []
        let emiAmount = app.emiAmount ?? ((app.disbursedAmount! * 1.1) / Double(app.tenureMonths))
        let principalShare = app.disbursedAmount! / Double(app.tenureMonths)
        let interestShare = emiAmount - principalShare
        
        for i in 1...app.tenureMonths {
            let dueDate = Calendar.current.date(byAdding: .month, value: i, to: Date()) ?? Date()
            let entry = EMIEntry(
                loanId: loanId,
                emiNumber: i,
                dueDate: dueDate,
                amount: emiAmount,
                principalAmount: principalShare,
                interestAmount: interestShare
            )
            schedule.append(entry)
        }
        
        let loan = ActiveLoan(
            id: loanId,
            applicationId: applicationId,
            borrowerId: app.borrowerId,
            loanStatus: .active,
            disbursedAmount: app.disbursedAmount!,
            disbursedDate: Date(),
            expectedClosureDate: schedule.last?.dueDate,
            emiSchedule: schedule,
            createdAt: Date()
        )
        
        activeLoans.append(loan)
        
        if currentSession?.borrowerId == app.borrowerId {
            if let sIndex = currentSession?.applications.firstIndex(where: { $0.id == app.id }) {
                currentSession?.applications[sIndex] = app
            }
            currentSession?.activeLoans.append(loan)
        }
        
        return loan
    }
    
    // MARK: - Notifications
    
    public func addNotification(recipientId: UUID, type: NotificationType, title: String, message: String, metadata: [String: String]? = nil) {
        let notif = BorrowerNotification(
            id: UUID(),
            recipientId: recipientId,
            type: type,
            title: title,
            message: message,
            metadata: metadata,
            createdAt: Date()
        )
        notifications.append(notif)
        
        if let session = currentSession, session.profile?.userId == recipientId {
            currentSession?.notifications.append(notif)
        }
    }
    
    // MARK: - Support Tickets
    
    public func createSupportTicket(userId: UUID, title: String, description: String, screenshots: [String]? = nil) -> SupportTicket {
        let ticket = SupportTicket(userId: userId, title: title, description: description, screenshots: screenshots)
        supportTickets.append(ticket)
        return ticket
    }
    
    // MARK: - Messages
    
    public func sendChatMessage(applicationId: UUID, senderId: UUID, role: String, content: String) -> LoanMessage {
        let msg = LoanMessage(
            id: UUID(),
            applicationId: applicationId,
            senderId: senderId,
            senderRole: role,
            messageType: .text,
            message: content,
            attachmentUrls: nil,
            createdAt: Date()
        )
        messages.append(msg)
        return msg
    }
    
    // MARK: - Helper Seeding
    
    private func seedMockProducts() {
        let types: [LoanType] = LoanType.allCases
        self.products = types.enumerated().map { idx, type in
            let id = UUID().uuidString
            let documentTypes = ["Identity Proof", "Income Proof", "Bank Statement"]
            let reqDocs = documentTypes.map { docType in
                LoanProductDocument(
                    id: UUID().uuidString,
                    loanProductId: id,
                    documentType: docType,
                    isMandatory: true,
                    createdAt: Date()
                )
            }
            
            // Build a simple Form Template for this product
            let pageId = UUID().uuidString
            let field1 = LoanFormField(
                id: UUID().uuidString,
                pageId: pageId,
                label: "Monthly Income",
                fieldKey: "monthly_income",
                fieldType: .number,
                isRequired: true,
                placeholder: "Enter monthly income in INR",
                optionsJson: nil,
                defaultValue: nil,
                helpText: "Net take-home income per month",
                fieldOrder: 1,
                createdAt: Date()
            )
            let field2 = LoanFormField(
                id: UUID().uuidString,
                pageId: pageId,
                label: "Purpose of Loan",
                fieldKey: "purpose",
                fieldType: .textarea,
                isRequired: true,
                placeholder: "Why do you need this loan?",
                optionsJson: nil,
                defaultValue: nil,
                helpText: nil,
                fieldOrder: 2,
                createdAt: Date()
            )
            
            let page = LoanFormPage(
                id: pageId,
                templateId: id,
                title: "Financial Details",
                description: "Tell us about your financials",
                pageNumber: 1,
                fields: [field1, field2],
                createdAt: Date()
            )
            
            let template = LoanFormTemplate(
                id: UUID().uuidString,
                loanProductId: id,
                title: "\(type.rawValue.capitalized) Loan Application Form",
                loanType: type,
                pages: [page],
                createdAt: Date(),
                updatedAt: Date()
            )
            
            let name = "\(type.rawValue.capitalized) Capital"
            let description = "Flexible, fast approval \(type.rawValue) loan to suit your needs."
            let minAmount = 10000.0 * Double(idx + 1)
            let maxAmount = 100000.0 * Double(idx + 1)
            let minTenure = 6
            let maxTenure = 60
            let rate = 8.5 + Double(idx) * 0.5
            let fee = 500.0 * Double(idx + 1)
            let penalty = 2.0
            let minSalary = 15000.0 + Double(idx) * 2000.0
            let minCredit = 650
            let now = Date()
            
            return LoanProduct(
                id: id,
                name: name,
                loanType: type,
                description: description,
                minimumAmount: minAmount,
                maximumAmount: maxAmount,
                minimumTenure: minTenure,
                maximumTenure: maxTenure,
                interestRate: rate,
                processingFee: fee,
                penaltyRate: penalty,
                minimumSalary: minSalary,
                minimumCreditScore: minCredit,
                maxDtiRatio: 50,
                featuresJson: nil,
                isActive: true,
                createdAt: now,
                updatedAt: now,
                closureDate: nil,
                isClosed: false,
                formTemplate: template,
                requiredDocuments: reqDocs
            )
        }
    }
}

// MARK: - Store Errors

public enum BorrowerStoreError: LocalizedError {
    case profileNotFound
    case productNotFound
    case applicationNotFound
    case sanctionLetterNotFound
    case activeLoanNotFound
    case emiNotFound
    
    public var errorDescription: String? {
        switch self {
        case .profileNotFound: return "Profile details not found"
        case .productNotFound: return "Loan product not found"
        case .applicationNotFound: return "Application not found"
        case .sanctionLetterNotFound: return "Sanction letter not found"
        case .activeLoanNotFound: return "Active loan details not found"
        case .emiNotFound: return "EMI schedule entry not found"
        }
    }
}
