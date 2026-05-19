import Foundation

// MARK: - State Machine for Borrower Flow

enum BorrowerFlowState: Hashable {
    case initial
    case onboarding(step: OnboardingStep)
    case kycPending
    case kycReuploadRequired
    case kycApproved
    case loanSelection
    case applicationDraft
    case applicationSubmitted
    case applicationUnderReview
    case applicationApproved
    case applicationRejected
    case loanDisbursed
    case activeLoan
    case loanClosed
    
    var canTransitionToLoanSelection: Bool {
        switch self {
        case .kycApproved:
            return true
        default:
            return false
        }
    }
    
    var canSubmitApplication: Bool {
        switch self {
        case .applicationDraft:
            return true
        default:
            return false
        }
    }
    
    var canPayEMI: Bool {
        switch self {
        case .activeLoan:
            return true
        default:
            return false
        }
    }
}

// MARK: - Borrower State Machine

class BorrowerStateMachine {
    private(set) var currentState: BorrowerFlowState = .initial
    private var stateHistory: [BorrowerFlowState] = []
    
    weak var delegate: BorrowerStateMachineDelegate?
    
    func transition(to newState: BorrowerFlowState) -> Bool {
        guard canTransition(from: currentState, to: newState) else {
            return false
        }
        
        let oldState = currentState
        currentState = newState
        stateHistory.append(oldState)
        
        delegate?.stateMachine(self, didTransitionFrom: oldState, to: newState)
        return true
    }
    
    private func canTransition(from: BorrowerFlowState, to: BorrowerFlowState) -> Bool {
        switch (from, to) {
        // Onboarding flows
        case (.initial, .onboarding(.openApp)):
            return true
        case (.onboarding(.openApp), .onboarding(.register)):
            return true
        case (.onboarding(.register), .onboarding(.verifyOTP)):
            return true
        case (.onboarding(.verifyOTP), .onboarding(.setUpProfile)):
            return true
        case (.onboarding(.setUpProfile), .onboarding(.uploadKYCDocs)):
            return true
        case (.onboarding(.uploadKYCDocs), .kycPending):
            return true
        case (.kycPending, .kycApproved):
            return true
        case (.kycPending, .kycReuploadRequired):
            return true
        case (.kycReuploadRequired, .onboarding(.uploadKYCDocs)):
            return true
        case (.kycApproved, .loanSelection):
            return true
            
        // Loan application flows
        case (.loanSelection, .applicationDraft):
            return true
        case (.applicationDraft, .applicationDraft): // Can keep editing draft
            return true
        case (.applicationDraft, .applicationSubmitted):
            return true
        case (.applicationSubmitted, .applicationUnderReview):
            return true
        case (.applicationUnderReview, .applicationApproved):
            return true
        case (.applicationUnderReview, .applicationRejected):
            return true
        case (.applicationUnderReview, .applicationSubmitted): // For corrections
            return true
            
        // Post-approval flows
        case (.applicationApproved, .loanDisbursed):
            return true
        case (.loanDisbursed, .activeLoan):
            return true
        case (.activeLoan, .activeLoan): // Stay in active loan while paying EMIs
            return true
        case (.activeLoan, .loanClosed):
            return true
            
        // Back to previous states for reapplication
        case (.applicationRejected, .loanSelection):
            return true
        case (.loanClosed, .loanSelection):
            return true
            
        default:
            return false
        }
    }
    
    func reset() {
        currentState = .initial
        stateHistory.removeAll()
    }
}

protocol BorrowerStateMachineDelegate: AnyObject {
    func stateMachine(_ machine: BorrowerStateMachine, didTransitionFrom: BorrowerFlowState, to: BorrowerFlowState)
}

// MARK: - Flow Validator with State Context

struct BorrowerFlowContext {
    let session: BorrowerSession
    let stateMachine: BorrowerStateMachine
    
    // MARK: - Validation Methods
    
    func canCompleteOnboarding() -> (isValid: Bool, reason: String?) {
        guard session.kycProfile.isComplete else {
            return (false, "KYC documents not verified")
        }
        return (true, nil)
    }
    
    func canStartLoanApplication() -> (isValid: Bool, reason: String?) {
        guard session.isOnboardingComplete else {
            return (false, "Onboarding not complete")
        }
        guard session.kycProfile.isComplete else {
            return (false, "KYC verification pending")
        }
        return (true, nil)
    }
    
    func canSubmitApplication(_ app: LoanApplication) -> (isValid: Bool, reason: String?) {
        guard app.status == .draft else {
            return (false, "Application is not in draft state")
        }
        guard app.loanAmount > 0 else {
            return (false, "Loan amount must be greater than 0")
        }
        guard app.loanDuration > 0 && app.loanDuration <= 84 else {
            return (false, "Loan duration must be between 1 and 84 months")
        }
        
        // Check if required documents are attached
        let requiredDocs = app.documents.filter { $0.isRequired }
        let submittedRequiredDocs = requiredDocs.filter { $0.submittedWithApplication }
        
        guard requiredDocs.count == submittedRequiredDocs.count else {
            return (false, "All required documents must be submitted")
        }
        
        return (true, nil)
    }
    
    func canPayEMI(_ emi: EMIEntry) -> (isValid: Bool, reason: String?) {
        guard emi.status == .pending else {
            return (false, "EMI is not pending")
        }
        guard emi.dueDate <= Date() else {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            let dueDateStr = formatter.string(from: emi.dueDate)
            return (false, "EMI is due on \(dueDateStr)")
        }
        return (true, nil)
    }
    
    func canCloseLoan(_ loan: ActiveLoan) -> (isValid: Bool, reason: String?) {
        guard loan.loanStatus == .active else {
            return (false, "Loan is not active")
        }
        guard loan.totalEMIPending == 0 else {
            return (false, "All EMIs must be paid before closing the loan")
        }
        return (true, nil)
    }
    
    // MARK: - Dependency Checking
    
    func getBlockersForLoanApplication() -> [String] {
        var blockers: [String] = []
        
        if !session.isOnboardingComplete {
            blockers.append("Complete onboarding process")
        }
        
        if session.kycProfile.documents.isEmpty {
            blockers.append("Upload KYC documents")
        }
        
        if session.kycProfile.overallStatus != .approved {
            blockers.append("Complete KYC verification")
        }
        
        return blockers
    }
    
    func getRequiredDocumentsForApplication(_ loanType: LoanType) -> [String] {
        // Different loan types may require different documents
        switch loanType {
        case .personal:
            return ["Income Proof", "Bank Statement", "Identity Proof"]
        case .home:
            return ["Income Proof", "Bank Statement", "Property Documents", "Insurance Quote"]
        case .auto:
            return ["Income Proof", "Bank Statement", "Insurance Quote"]
        case .business:
            return ["Business Registration", "ITR", "Bank Statement", "Business Plan"]
        case .education:
            return ["Admission Letter", "Fee Quote", "Bank Statement"]
        }
    }
}

// MARK: - Extended State Machine with Context

class BorrowerFlowStateMachine {
    private let stateMachine: BorrowerStateMachine
    private let context: BorrowerFlowContext
    
    init(session: BorrowerSession, stateMachine: BorrowerStateMachine) {
        self.stateMachine = stateMachine
        self.context = BorrowerFlowContext(session: session, stateMachine: stateMachine)
    }
    
    func validateAndTransition(to newState: BorrowerFlowState) -> (success: Bool, errors: [String]) {
        var errors: [String] = []
        
        // Validate based on target state
        switch newState {
        case .loanSelection:
            let (isValid, reason) = context.canStartLoanApplication()
            if !isValid, let reason = reason {
                errors.append(reason)
            }
            
        case .applicationSubmitted:
            if let app = context.session.currentApplication {
                let (isValid, reason) = context.canSubmitApplication(app)
                if !isValid, let reason = reason {
                    errors.append(reason)
                }
            } else {
                errors.append("No application in progress")
            }
            
        case .kycApproved:
            if context.session.kycProfile.documents.isEmpty {
                errors.append("No KYC documents uploaded")
            }
            
        default:
            break
        }
        
        if errors.isEmpty {
            let success = stateMachine.transition(to: newState)
            return (success, success ? [] : ["Invalid state transition"])
        } else {
            return (false, errors)
        }
    }
    
    var currentState: BorrowerFlowState {
        stateMachine.currentState
    }
}
