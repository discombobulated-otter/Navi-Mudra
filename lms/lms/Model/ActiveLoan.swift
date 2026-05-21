import Foundation

// MARK: - Active Loan
// Matches: active_loans table
// Changed: loanStatus type → ActiveLoanStatus (added prepaid, npa)
// Added: disbursedAmount, totalRepaidAmount

public struct ActiveLoan: Codable, Identifiable {
    public let id: UUID
    public let applicationId: UUID   // FK → loan_applications.id
    public let borrowerId: UUID      // FK → borrower_profiles.id

    public var loanStatus: ActiveLoanStatus = .active
    public var disbursedAmount: Double
    public var disbursedDate: Date
    public var expectedClosureDate: Date?
    public var actualClosureDate: Date?
    public var totalRepaidAmount: Double = 0

    public var emiSchedule: [EMIEntry] = []

    public let createdAt: Date

    public var totalEMIsPaid: Int    { emiSchedule.filter { $0.status == .paid }.count }
    public var totalEMIsPending: Int { emiSchedule.filter { $0.status == .upcoming || $0.status == .partial }.count }
    public var totalEMIsOverdue: Int { emiSchedule.filter { $0.status == .overdue }.count }
    public var hasOverdueEMIs: Bool  { totalEMIsOverdue > 0 }

    public var nextDueEMI: EMIEntry? {
        emiSchedule
            .filter { $0.status == .upcoming || $0.status == .partial || $0.status == .overdue }
            .min { $0.dueDate < $1.dueDate }
    }

    public var totalOutstandingAmount: Double {
        emiSchedule
            .filter { $0.status != .paid }
            .reduce(0) { $0 + $1.pendingAmount + $1.lateFee }
    }
}

// MARK: - EMI Entry
// Matches: emi_entries table
// Changed: status type → EMIStatus (upcoming|paid|overdue|partial)
// Added: paidAmount, pendingAmount, transactionId, lateFee
// Removed: penaltyCharges (renamed to lateFee to match ER)

public struct EMIEntry: Codable, Identifiable {
    public let id: UUID
    public let loanId: UUID          // FK → active_loans.id
    public var emiNumber: Int
    public var dueDate: Date
    public var amount: Double        // Total scheduled EMI
    public var principalAmount: Double
    public var interestAmount: Double

    public var paidAmount: Double = 0
    public var pendingAmount: Double   // = amount - paidAmount for partial; 0 when paid
    public var paidDate: Date?
    public var transactionId: String?
    public var status: EMIStatus = .upcoming
    public var lateFee: Double = 0

    public let createdAt: Date

    public init(
        loanId: UUID,
        emiNumber: Int,
        dueDate: Date,
        amount: Double,
        principalAmount: Double,
        interestAmount: Double
    ) {
        self.id = UUID()
        self.loanId = loanId
        self.emiNumber = emiNumber
        self.dueDate = dueDate
        self.amount = amount
        self.principalAmount = principalAmount
        self.interestAmount = interestAmount
        self.pendingAmount = amount
        self.createdAt = Date()
    }

    public var totalAmountDue: Double { pendingAmount + lateFee }
    public var isOverdue: Bool        { status == .overdue }
}

// MARK: - Sanction Letter  (Read + Accept/Reject only — created by bank)
// Matches: sanction_letters table
// Mirrors admin SanctionLetter exactly; borrower cannot create, only act on.

public struct SanctionLetter: Codable, Identifiable {
    public let id: UUID
    public let applicationId: UUID   // FK → loan_applications.id
    public let borrowerId: UUID      // FK → borrower_profiles.id

    public let sanctionAmount: Double
    public let sanctionInterestRate: Double
    public let tenureMonths: Int
    public let monthlyEmi: Double
    public let totalRepayableAmount: Double
    public let processingFee: Double

    public let sanctionDate: Date
    public let validUntilDate: Date

    public var status: SanctionLetterStatus
    public var pdfUrl: URL?
    public var sentAt: Date?
    public var acceptedAt: Date?

    public let createdAt: Date

    public var isValid: Bool       { validUntilDate > Date() && status != .expired }
    public var isAccepted: Bool    { status == .accepted && acceptedAt != nil }
    public var isPendingAction: Bool { status == .sent && isValid }
}
