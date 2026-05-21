import Foundation

// MARK: - Borrower Flow Validator

public struct BorrowerFlowValidator {

    /// Borrower can start a loan application only after onboarding is complete and KYC is verified.
    public static func canStartLoanApplication(_ session: BorrowerSession) -> Bool {
        session.isOnboardingComplete && (session.kycProfile?.isVerified ?? false)
    }

    /// Application must be in draft with an amount and tenure to be submittable.
    public static func canSubmitApplication(_ application: LoanApplication) -> Bool {
        application.status == .draft
            && application.requestedAmount > 0
            && application.tenureMonths > 0
            && !application.documents.isEmpty
    }

    /// Borrower can pay an EMI if it is upcoming, partial, or overdue and has a pending balance.
    public static func canPayEMI(_ emi: EMIEntry) -> Bool {
        (emi.status == .upcoming || emi.status == .partial || emi.status == .overdue)
            && emi.pendingAmount > 0
    }

    /// Borrower can accept a sanction letter only while it is sent and still valid.
    public static func canAcceptSanctionLetter(_ letter: SanctionLetter) -> Bool {
        letter.status == .sent && letter.isValid
    }

    /// A loan can be marked closed only when active and all EMIs are paid.
    public static func canCloseLoan(_ loan: ActiveLoan) -> Bool {
        loan.loanStatus == .active
            && loan.totalEMIsPending == 0
            && !loan.hasOverdueEMIs
    }
}
