import Foundation

// MARK: - Borrower Profile
// Matches: borrower_profiles table
// Removed: email, phoneNumber (live in users table — fetched via userId)
// Added: gender, occupation, companyName, yearlyIncome, creditScore,
//        addressLine1, addressLine2, assignedLoanOfficerId

public struct BorrowerProfile: Codable, Identifiable {
    public let id: UUID
    public let userId: UUID          // FK → users.id

    public var firstName: String
    public var lastName: String

    public var email: String?
    public var phone: String?

    public var gender: String?
    public var dateOfBirth: Date?

    public var panNumber: String?    // unique
    public var aadharNumber: String? // unique

    public var occupation: String?
    public var companyName: String?

    public var monthlyIncome: Double?
    public var yearlyIncome: Double?
    public var existingDebts: Double?
    public var creditScore: Int?

    public var permanentAddressLine1: String?
    public var permanentAddressLine2: String?
    public var permanentCity: String?
    public var permanentState: String?
    public var permanentPincode: String?
    public var permanentCountry: String?

    public var currentAddressLine1: String?
    public var currentAddressLine2: String?
    public var currentCity: String?
    public var currentState: String?
    public var currentPincode: String?
    public var currentCountry: String?

    public var guardianName: String?
    public var guardianRelation: String?
    public var maritalStatus: String?
    public var educationQualification: String?
    public var nationality: String?
    public var ifscCode: String?

    public var assignedLoanOfficerId: UUID? // FK → bank_employees.id (set by bank)

    public var profilePictureUrl: String?
    public var userPhotoUrl: String?
    public var digitalSignatureUrl: String?

    public var kycProfile: KYCProfile?

    public var createdAt: Date
    public var updatedAt: Date

    public var fullName: String { "\(firstName) \(lastName)" }

    public init(userId: UUID, firstName: String, lastName: String) {
        self.id = UUID()
        self.userId = userId
        self.firstName = firstName
        self.lastName = lastName
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}

// MARK: - Support Ticket
// Matches: support_tickets table
// New model — not present in old borrower model.

public struct SupportTicket: Codable, Identifiable {
    public let id: UUID
    public let userId: UUID          // FK → users.id

    public var title: String
    public var description: String
    public var screenshots: [String]? // JSON array of image URLs
    public var resolved: Bool = false

    public let createdAt: Date

    public init(userId: UUID, title: String, description: String, screenshots: [String]? = nil) {
        self.id = UUID()
        self.userId = userId
        self.title = title
        self.description = description
        self.screenshots = screenshots
        self.createdAt = Date()
    }
}

// MARK: - Borrower Session
// Matches: borrower_sessions table
// Removed: profile embedded in session (profile is a separate fetch → BorrowerProfile)
// Removed: kycProfile embedded (separate fetch → KYCProfile)
// Added: deviceId, expiresAt (match DB columns)
// Local aggregated state (applications, loans, notifications) remains for
// in-memory session management on the client; not stored in this table.

public struct BorrowerSession: Codable, Identifiable {
    public let id: UUID
    public let borrowerId: UUID      // FK → borrower_profiles.id

    public var deviceId: String
    public var sessionToken: String?
    public var isLoggedIn: Bool = false

    public var currentOnboardingStep: OnboardingStep?
    public var isOnboardingComplete: Bool = false

    public let createdAt: Date
    public var lastActivityAt: Date
    public var expiresAt: Date?

    // ── Client-side aggregated state (fetched, not persisted here) ──────────
    public var profile: BorrowerProfile?
    public var kycProfile: KYCProfile?
    public var applications: [LoanApplication] = []
    public var activeLoans: [ActiveLoan] = []
    public var notifications: [BorrowerNotification] = []
    // ────────────────────────────────────────────────────────────────────────

    public var unreadNotificationCount: Int {
        notifications.filter { !$0.isRead }.count
    }

    public var canApplyForLoan: Bool {
        kycProfile?.isVerified ?? false
    }

    public var currentApplication: LoanApplication? {
        applications.first { $0.status == .draft || $0.status == .submitted }
    }

    public var currentApplications: [LoanApplication] {
        applications.filter { $0.status == .draft || $0.status == .submitted }
    }

    public var activeLoansRequiringPayment: [ActiveLoan] {
        activeLoans.filter { $0.nextDueEMI != nil }
    }

    public init(borrowerId: UUID, deviceId: String) {
        self.id = UUID()
        self.borrowerId = borrowerId
        self.deviceId = deviceId
        self.createdAt = Date()
        self.lastActivityAt = Date()
    }

    public mutating func completeOnboarding() {
        isOnboardingComplete = true
        currentOnboardingStep = nil
        lastActivityAt = Date()
    }

    public mutating func markNotificationRead(_ notificationId: UUID) {
        guard let index = notifications.firstIndex(where: { $0.id == notificationId }) else { return }
        notifications[index].markRead()
    }
}
