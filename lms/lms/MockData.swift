// MockData.swift
// lms
//
// Static mock data used exclusively in #Preview blocks.
// Never used in production paths.
// All values derive from BorrowerLoanModel types — nothing hardcoded in views.

import Foundation

// MARK: - MockData Namespace
enum MockData {

    // MARK: - Bank-wide Base Lending Rate (BLR)
    /// Reference rate used across all loan products (similar to MCLR / repo-linked rate).
    /// Effective rate for any loan = baseLendingRate + category-specific rateMargin.
    static let baseLendingRate: Double = 8.5

    // MARK: - Shared Profile
    static var profile: BorrowerProfile = {
        let userId = UUID()
        var p = BorrowerProfile(
            userId: userId,
            firstName: "Arjun",
            lastName: "Mehta"
        )
        p.dateOfBirth     = Calendar.current.date(from: DateComponents(year: 1992, month: 6, day: 15))
        p.panNumber       = "ABCPM1234Z"
        p.aadharNumber    = "1234 5678 9012"
        p.permanentAddressLine1 = "12, MG Road"
        p.permanentCity         = "Bengaluru"
        p.permanentState        = "Karnataka"
        p.permanentPincode      = "560001"
        p.permanentCountry      = "India"
        
        p.currentAddressLine1   = "Flat 4B, Skyview Apartments, Whitefield"
        p.currentCity           = "Bengaluru"
        p.currentState          = "Karnataka"
        p.currentPincode        = "560066"
        p.currentCountry        = "India"
        p.occupation      = "Salaried"
        p.monthlyIncome   = 85_000
        p.existingDebts   = 5_000
        p.userPhotoUrl    = "https://images.unsplash.com/photo-1534528741775-53994a69daeb?q=80&w=300&auto=format&fit=crop"
        p.digitalSignatureUrl = "https://upload.wikimedia.org/wikipedia/commons/3/3a/Jon_Kirsch_Signature.png"
        
        p.guardianName = "Vikram Mehta"
        p.guardianRelation = "Father"
        p.maritalStatus = "Single"
        p.educationQualification = "Bachelor of Engineering"
        p.nationality = "Indian"
        return p
    }()

    // MARK: - Loan Type Display Items (bound to LoanType enum)
    struct LoanTypeItem: Identifiable, Equatable, Hashable{
        let id = UUID().uuidString
        let systemImage: String
        let name: String
        let subtitle: String
        let iconBg: String      // hex
        let iconFg: String      // hex
        let type: LoanType
        let rateMargin: Double            // spread over baseLendingRate (can be negative)
        let maxAmount: Double
        let tenureOptions: [Int]          // in months

        /// Effective annual interest rate = baseLendingRate + rateMargin
        var defaultInterestRate: Double { MockData.baseLendingRate + rateMargin }
    }

    static let loanTypes: [LoanTypeItem] = [
        LoanTypeItem(
            systemImage: "house.fill",
            name: "Home Loan",
            subtitle: "Up to ₹50L",
            iconBg: "EDE8FD", iconFg: "7E58F4",
            type: .home,
            rateMargin: -0.60,
            maxAmount: 5_000_000,
            tenureOptions: [6, 9, 12, 18, 24, 36, 48, 60]
        ),
        LoanTypeItem(
            systemImage: "person.fill",
            name: "Personal Loan",
            subtitle: "Up to ₹10L",
            iconBg: "FFF8DC", iconFg: "B8860B",
            type: .personal,
            rateMargin: 2.40,
            maxAmount: 1_000_000,
            tenureOptions: [6, 9, 12, 18, 24, 36, 48, 60]
        ),
        LoanTypeItem(
            systemImage: "car.fill",
            name: "Auto Loan",
            subtitle: "Up to ₹20L",
            iconBg: "E3F9ED", iconFg: "1A9A52",
            type: .vehicle,
            rateMargin: 0.65,
            maxAmount: 2_000_000,
            tenureOptions: [6, 9, 12, 18, 24, 36, 48, 60]
        ),
        LoanTypeItem(
            systemImage: "graduationcap.fill",
            name: "Education Loan",
            subtitle: "Up to ₹15L",
            iconBg: "FFE8D6", iconFg: "C05010",
            type: .education,
            rateMargin: 0.90,
            maxAmount: 1_500_000,
            tenureOptions: [6, 9, 12, 18, 24, 36, 48, 60]
        ),
        LoanTypeItem(
            systemImage: "briefcase.fill",
            name: "Business Loan",
            subtitle: "Up to ₹30L",
            iconBg: "E8F4FF", iconFg: "1565C0",
            type: .business,
            rateMargin: 3.90,
            maxAmount: 3_000_000,
            tenureOptions: [6, 9, 12, 18, 24, 36, 48, 60]
        ),
        LoanTypeItem(
            systemImage: "crown.fill",
            name: "Gold Loan",
            subtitle: "Up to ₹25L",
            iconBg: "FFE8FD", iconFg: "C05090",
            type: .gold,
            rateMargin: -1.20,
            maxAmount: 2_500_000,
            tenureOptions: [6, 9, 12, 18, 24, 36, 48, 60]
        ),
        LoanTypeItem(
            systemImage: "shield.fill",
            name: "Insurance Loan",
            subtitle: "Up to ₹12L",
            iconBg: "E3F9ED", iconFg: "1A9A52",
            type: .insurance,
            rateMargin: -0.10,
            maxAmount: 1_200_000,
            tenureOptions: [6, 9, 12, 18, 24, 36, 48, 60]
        ),
        LoanTypeItem(
            systemImage: "percent",
            name: "Taxation Loan",
            subtitle: "Up to ₹8L",
            iconBg: "EDE8FD", iconFg: "7E58F4",
            type: .taxation,
            rateMargin: 1.40,
            maxAmount: 800_000,
            tenureOptions: [6, 9, 12, 18, 24, 36, 48, 60]
        ),
        LoanTypeItem(
            systemImage: "bolt.fill",
            name: "Quick Loan",
            subtitle: "Up to ₹5L",
            iconBg: "FFF8DC", iconFg: "B8860B",
            type: .quick,
            rateMargin: 5.40,
            maxAmount: 500_000,
            tenureOptions: [6, 9, 12, 18, 24, 36, 48, 60]
        ),
        LoanTypeItem(
            systemImage: "building.columns.fill",
            name: "Government Loan",
            subtitle: "Up to ₹40L",
            iconBg: "E8F4FF", iconFg: "1565C0",
            type: .government,
            rateMargin: -2.60,
            maxAmount: 4_000_000,
            tenureOptions: [6, 9, 12, 18, 24, 36, 48, 60]
        )
    ]

    // MARK: - KYC Documents
    static var approvedKYCProfile: KYCProfile = {
        var kyc = KYCProfile(borrowerId: profile.id)
        kyc.overallStatus = .verified
        kyc.verifiedAt    = Calendar.current.date(byAdding: .month, value: -3, to: Date())
        kyc.documents = [
            makeKYCDoc(kycProfileId: kyc.id, type: "Aadhaar Card",   status: .approved),
            makeKYCDoc(kycProfileId: kyc.id, type: "PAN Card",        status: .approved),
            makeKYCDoc(kycProfileId: kyc.id, type: "Address Proof",   status: .approved)
        ]
        return kyc
    }()

    static var pendingKYCProfile: KYCProfile = {
        var kyc = KYCProfile(borrowerId: profile.id)
        kyc.overallStatus = .pending
        kyc.documents = [
            makeKYCDoc(kycProfileId: kyc.id, type: "Aadhaar Card", status: .pending)
        ]
        return kyc
    }()

    static var reuploadKYCProfile: KYCProfile = {
        var kyc = KYCProfile(borrowerId: profile.id)
        kyc.overallStatus = .reuploadRequired
        var aadhar = makeKYCDoc(kycProfileId: kyc.id, type: "Aadhaar Card", status: .rejected)
        aadhar.reuploadRequired = true
        aadhar.officerNotes = "Image is blurry. Please re-upload a clear scan."
        kyc.documents = [
            aadhar,
            makeKYCDoc(kycProfileId: kyc.id, type: "PAN Card", status: .approved)
        ]
        return kyc
    }()

    // MARK: - Session Scenarios

    /// New user: registration done, KYC pending, no loans
    static var newUserSession: BorrowerSession = {
        var session = BorrowerSession(borrowerId: profile.id, deviceId: "default-device-id")
        session.profile = profile
        session.isOnboardingComplete = false
        session.currentOnboardingStep = .uploadKYCDocs
        session.kycProfile = pendingKYCProfile
        session.notifications = newUserNotifications
        return session
    }()

    /// KYC reupload required
    static var kycReuploadSession: BorrowerSession = {
        var session = BorrowerSession(borrowerId: profile.id, deviceId: "default-device-id")
        session.profile = profile
        session.isOnboardingComplete = false
        session.kycProfile = reuploadKYCProfile
        session.notifications = [
            makeNotification(
                type: .general,
                title: "Action Required",
                message: "Your Aadhaar scan was rejected — please re-upload a clear image.",
                hoursAgo: 2
            )
        ]
        return session
    }()

    /// Active loan user: KYC approved, personal loan active with 18 of 42 EMIs paid
    static var activeLoanSession: BorrowerSession = {
        var session = BorrowerSession(borrowerId: profile.id, deviceId: "default-device-id")
        session.profile = profile
        session.isOnboardingComplete = true
        session.kycProfile = approvedKYCProfile

        var app1 = LoanApplication(
            borrowerId: profile.id,
            loanProductId: UUID().uuidString,
            loanType: .personal,
            requestedAmount: 300_000,
            tenureMonths: 42
        )
        app1.status      = .disbursed
        app1.interestRate = 11.5
        app1.applicationDate = Calendar.current.date(byAdding: .month, value: -19, to: Date())!
        app1.approvalDate  = Calendar.current.date(byAdding: .month, value: -19, to: Date())
        app1.disbursementDate = Calendar.current.date(byAdding: .month, value: -18, to: Date())

        let activeLoan1 = makeSampleActiveLoan(
            applicationId: app1.id,
            borrowerId: profile.id,
            principal: 300_000,
            emiAmount: app1.calculatedEMI,
            totalEmis: 42,
            paidCount: 18,
            disbursedMonthsAgo: 18
        )

        var app2 = LoanApplication(
            borrowerId: profile.id,
            loanProductId: UUID().uuidString,
            loanType: .vehicle,
            requestedAmount: 400_000,
            tenureMonths: 36
        )
        app2.status      = .disbursed
        app2.interestRate = 9.75
        app2.applicationDate = Calendar.current.date(byAdding: .month, value: -11, to: Date())!
        app2.approvalDate  = Calendar.current.date(byAdding: .month, value: -11, to: Date())
        app2.disbursementDate = Calendar.current.date(byAdding: .month, value: -10, to: Date())

        let activeLoan2 = makeSampleActiveLoan(
            applicationId: app2.id,
            borrowerId: profile.id,
            principal: 400_000,
            emiAmount: app2.calculatedEMI,
            totalEmis: 36,
            paidCount: 10,
            disbursedMonthsAgo: 10
        )

        session.applications = [app1, app2]
        session.activeLoans    = [activeLoan1, activeLoan2]
        session.notifications  = activeLoanNotifications
        return session
    }()

    /// Application under review
    static var underReviewSession: BorrowerSession = {
        var session = BorrowerSession(borrowerId: profile.id, deviceId: "default-device-id")
        session.profile = profile
        session.isOnboardingComplete = true
        session.kycProfile = approvedKYCProfile

        var app = LoanApplication(
            borrowerId: profile.id,
            loanProductId: UUID().uuidString,
            loanType: .home,
            requestedAmount: 2_500_000,
            tenureMonths: 120
        )
        app.status      = .underReview
        app.interestRate = 8.5
        app.applicationDate = Calendar.current.date(byAdding: .day, value: -3, to: Date())!
        
        app.trackingSteps = [
            ApplicationTrackStep(
                title: "Application submitted",
                description: "Your application for a ₹25,00,000 Home Loan has been received successfully.",
                status: .completed,
                date: Calendar.current.date(byAdding: .day, value: -3, to: Date())!
            ),
            ApplicationTrackStep(
                title: "Document verification by loan officer",
                description: "Verification of your identity proofs, income proofs, and bank statements is complete.",
                status: .completed,
                date: Calendar.current.date(byAdding: .day, value: -2, to: Date())!
            ),
            ApplicationTrackStep(
                title: "Loan sanction",
                description: "Credit underwriting and loan approval checks are in progress.",
                status: .inProgress,
                date: Calendar.current.date(byAdding: .day, value: -1, to: Date())!
            ),
            ApplicationTrackStep(
                title: "Loan Disbursal",
                description: "Direct bank transfer of approved funds to your registered account.",
                status: .pending
            )
        ]
        
        session.applications = [app]
        session.notifications = [
            makeNotification(type: .loanUpdate,
                             title: "Application Under Review",
                             message: "Your Home Loan application is being reviewed by our team.",
                             hoursAgo: 72)
        ]
        return session
    }()

    /// Loan history: one closed loan + one active loan
    static var multiLoanSession: BorrowerSession = {
        var session = BorrowerSession(borrowerId: profile.id, deviceId: "default-device-id")
        session.profile = profile
        session.isOnboardingComplete = true
        session.kycProfile = approvedKYCProfile

        // Closed auto loan
        var closedApp = LoanApplication(
            borrowerId: profile.id,
            loanProductId: UUID().uuidString,
            loanType: .vehicle,
            requestedAmount: 500_000,
            tenureMonths: 36
        )
        closedApp.status      = .disbursed
        closedApp.interestRate = 9.75
        closedApp.applicationDate = Calendar.current.date(byAdding: .month, value: -40, to: Date())!
        closedApp.disbursementDate = Calendar.current.date(byAdding: .month, value: -38, to: Date())

        var closedLoan = makeSampleActiveLoan(
            applicationId: closedApp.id,
            borrowerId: profile.id,
            principal: 500_000,
            emiAmount: closedApp.calculatedEMI,
            totalEmis: 36,
            paidCount: 36,
            disbursedMonthsAgo: 38
        )
        closedLoan.loanStatus = .closed
        closedLoan.actualClosureDate = Calendar.current.date(byAdding: .month, value: -2, to: Date())

        // Active personal loan
        var activeApp = LoanApplication(
            borrowerId: profile.id,
            loanProductId: UUID().uuidString,
            loanType: .personal,
            requestedAmount: 150_000,
            tenureMonths: 12
        )
        activeApp.status      = .disbursed
        activeApp.interestRate = 11.5
        activeApp.applicationDate = Calendar.current.date(byAdding: .month, value: -5, to: Date())!
        activeApp.disbursementDate = Calendar.current.date(byAdding: .month, value: -4, to: Date())

        let activeLoan = makeSampleActiveLoan(
            applicationId: activeApp.id,
            borrowerId: profile.id,
            principal: 150_000,
            emiAmount: activeApp.calculatedEMI,
            totalEmis: 12,
            paidCount: 4,
            disbursedMonthsAgo: 4
        )

        session.applications = [closedApp, activeApp]
        session.activeLoans  = [closedLoan, activeLoan]
        session.notifications = activeLoanNotifications
        return session
    }()

    // MARK: - Notifications

    static let newUserNotifications: [BorrowerNotification] = [
        makeNotification(
            type: .general,
            title: "KYC Pending",
            message: "KYC pending — upload your Aadhaar and PAN to unlock loan features.",
            hoursAgo: 1
        ),
        makeNotification(
            type: .general,
            title: "Welcome to LMS",
            message: "Account created successfully. Welcome aboard!",
            hoursAgo: 25
        )
    ]

    static let activeLoanNotifications: [BorrowerNotification] = [
        makeNotification(
            type: .emiReminder,
            title: "EMI Due Soon",
            message: "Your EMI is due in 3 days. Pay on time to avoid a late penalty.",
            hoursAgo: 0
        ),
        makeNotification(
            type: .emiReminder,
            title: "EMI Payment Received",
            message: "Your EMI payment was received successfully. Thank you!",
            hoursAgo: 5 * 24
        ),
        makeNotification(
            type: .emiReminder,
            title: "EMI Payment Received",
            message: "Your previous month's EMI payment has been confirmed.",
            hoursAgo: 35 * 24
        ),
        makeNotification(
            type: .disbursement,
            title: "Loan Disbursed",
            message: "Your Personal Loan of ₹3,00,000 has been credited to your account.",
            hoursAgo: 18 * 30 * 24
        )
    ]

    // MARK: - Private Helpers

    private static func makeKYCDoc(kycProfileId: UUID, type: String, status: KYCDocumentStatus) -> KYCDocument {
        var doc = KYCDocument(
            kycProfileId: kycProfileId,
            documentType: type,
            documentUrl: URL(string: "https://example.com/docs/\(type.lowercased().replacingOccurrences(of: " ", with: "_"))")!
        )
        doc.verificationStatus = status
        return doc
    }

    static func makeNotification(
        type: NotificationType,
        title: String,
        message: String,
        hoursAgo: Int,
        isRead: Bool = false
    ) -> BorrowerNotification {
        BorrowerNotification(
            id: UUID(),
            recipientId: profile.userId,
            type: type,
            title: title,
            message: message,
            isRead: isRead,
            readAt: isRead ? Date() : nil,
            actionUrl: nil,
            metadata: nil,
            createdAt: Calendar.current.date(byAdding: .hour, value: -hoursAgo, to: Date()) ?? Date()
        )
    }

    static func makeSampleActiveLoan(
        applicationId: UUID,
        borrowerId: UUID,
        principal: Double,
        emiAmount: Double,
        totalEmis: Int,
        paidCount: Int,
        disbursedMonthsAgo: Int
    ) -> ActiveLoan {
        let loanId = UUID()
        let disbursedDate = Calendar.current.date(byAdding: .month, value: -disbursedMonthsAgo, to: Date())!
        var schedule: [EMIEntry] = []
        for i in 1...totalEmis {
            let dueDate = Calendar.current.date(byAdding: .month, value: i - disbursedMonthsAgo, to: Date())!
            var entry = EMIEntry(
                loanId: loanId,
                emiNumber: i,
                dueDate: dueDate,
                amount: emiAmount,
                principalAmount: emiAmount * 0.72,
                interestAmount: emiAmount * 0.28
            )
            if i <= paidCount {
                entry.status   = .paid
                entry.paidDate = Calendar.current.date(byAdding: .day, value: -2, to: dueDate)
                entry.pendingAmount = 0
            }
            schedule.append(entry)
        }
        return ActiveLoan(
            id: loanId,
            applicationId: applicationId,
            borrowerId: borrowerId,
            loanStatus: .active,
            disbursedAmount: principal,
            disbursedDate: disbursedDate,
            expectedClosureDate: Calendar.current.date(byAdding: .month, value: totalEmis - disbursedMonthsAgo, to: Date()),
            actualClosureDate: nil,
            totalRepaidAmount: Double(paidCount) * emiAmount,
            emiSchedule: schedule,
            createdAt: Date()
        )
    }
}

// MARK: - BorrowerViewModel Preview Factories
extension BorrowerViewModel {
    static var previewNewUser: BorrowerViewModel {
        let vm = BorrowerViewModel(borrower: MockData.profile, dataStore: BorrowerDataStore())
        vm.session = MockData.newUserSession
        return vm
    }

    static var previewActiveLoanUser: BorrowerViewModel {
        let store = BorrowerDataStore()
        let vm = BorrowerViewModel(borrower: MockData.profile, dataStore: store)
        vm.session = MockData.activeLoanSession
        
        // Seed mock sanction letters matching the active loans
        for loan in vm.session.activeLoans {
            let app = vm.session.applications.first { $0.id == loan.applicationId }
            let letter = SanctionLetter(
                id: UUID(),
                applicationId: loan.applicationId,
                borrowerId: loan.borrowerId,
                sanctionAmount: loan.disbursedAmount,
                sanctionInterestRate: app?.interestRate ?? 10.0,
                tenureMonths: app?.tenureMonths ?? loan.emiSchedule.count,
                monthlyEmi: app?.emiAmount ?? (loan.emiSchedule.first?.amount ?? (loan.disbursedAmount * 0.046)),
                totalRepayableAmount: app?.totalRepayment ?? (loan.disbursedAmount * 1.15),
                processingFee: 999.0,
                sanctionDate: loan.disbursedDate,
                validUntilDate: loan.disbursedDate.addingTimeInterval(7 * 24 * 3600),
                status: .accepted,
                pdfUrl: nil,
                sentAt: loan.disbursedDate,
                acceptedAt: loan.disbursedDate,
                createdAt: loan.disbursedDate
            )
            store.sanctionLetters.append(letter)
        }
        
        return vm
    }

    static var previewUnderReview: BorrowerViewModel {
        let vm = BorrowerViewModel(borrower: MockData.profile, dataStore: BorrowerDataStore())
        vm.session = MockData.underReviewSession
        return vm
    }

    static var previewKYCReupload: BorrowerViewModel {
        let vm = BorrowerViewModel(borrower: MockData.profile, dataStore: BorrowerDataStore())
        vm.session = MockData.kycReuploadSession
        return vm
    }

    static var previewMultiLoan: BorrowerViewModel {
        let store = BorrowerDataStore()
        let vm = BorrowerViewModel(borrower: MockData.profile, dataStore: store)
        vm.session = MockData.multiLoanSession
        
        // Seed mock sanction letters matching the active loans
        for loan in vm.session.activeLoans {
            let app = vm.session.applications.first { $0.id == loan.applicationId }
            let letter = SanctionLetter(
                id: UUID(),
                applicationId: loan.applicationId,
                borrowerId: loan.borrowerId,
                sanctionAmount: loan.disbursedAmount,
                sanctionInterestRate: app?.interestRate ?? 10.0,
                tenureMonths: app?.tenureMonths ?? loan.emiSchedule.count,
                monthlyEmi: app?.emiAmount ?? (loan.emiSchedule.first?.amount ?? (loan.disbursedAmount * 0.046)),
                totalRepayableAmount: app?.totalRepayment ?? (loan.disbursedAmount * 1.15),
                processingFee: 999.0,
                sanctionDate: loan.disbursedDate,
                validUntilDate: loan.disbursedDate.addingTimeInterval(7 * 24 * 3600),
                status: .accepted,
                pdfUrl: nil,
                sentAt: loan.disbursedDate,
                acceptedAt: loan.disbursedDate,
                createdAt: loan.disbursedDate
            )
            store.sanctionLetters.append(letter)
        }
        
        return vm
    }
}

// MARK: - LoanTypeItem → LoanProduct Bridge
extension MockData.LoanTypeItem {
    /// Creates a LoanProduct matching this loan type item's properties.
    var asLoanProduct: LoanProduct {
        LoanProduct(
            id: UUID().uuidString,
            name: name,
            loanType: type,
            description: subtitle,
            minimumAmount: 10_000,
            maximumAmount: maxAmount,
            minimumTenure: tenureOptions.min() ?? 6,
            maximumTenure: tenureOptions.max() ?? 60,
            interestRate: defaultInterestRate,
            processingFee: 999,
            penaltyRate: 2.0,
            minimumSalary: 15_000,
            minimumCreditScore: 650,
            maxDtiRatio: 50,
            featuresJson: nil,
            isActive: true,
            createdAt: Date(),
            updatedAt: Date(),
            closureDate: nil,
            isClosed: false
        )
    }
}
