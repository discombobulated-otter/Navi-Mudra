//import Foundation
//
//// MARK: - State Machine for Borrower Flow
//
//public enum BorrowerFlowState: Hashable {
//    case initial
//    case onboarding(step: OnboardingStep)
//    case kycPending
//    case kycReuploadRequired
//    case kycApproved
//    case loanSelection
//    case applicationDraft
//    case applicationSubmitted
//    case applicationUnderReview
//    case applicationApproved
//    case applicationRejected
//    case loanDisbursed
//    case activeLoan
//    case loanClosed
//    
//    public var canTransitionToLoanSelection: Bool {
//        switch self {
//        case .kycApproved:
//            return true
//        default:
//            return false
//        }
//    }
//    
//    public var canSubmitApplication: Bool {
//        switch self {
//        case .applicationDraft:
//            return true
//        default:
//            return false
//        }
//    }
//    
//    public var canPayEMI: Bool {
//        switch self {
//        case .activeLoan:
//            return true
//        default:
//            return false
//        }
//    }
//}
//
//// MARK: - Borrower State Machine
//
//public class BorrowerStateMachine {
//    public private(set) var currentState: BorrowerFlowState = .initial
//    public private(set) var stateHistory: [BorrowerFlowState] = []
//    
//    public weak var delegate: BorrowerStateMachineDelegate?
//    
//    public init() {}
//    
//    public func transition(to newState: BorrowerFlowState) -> Bool {
//        guard canTransition(from: currentState, to: newState) else {
//            return false
//        }
//        
//        let oldState = currentState
//        currentState = newState
//        stateHistory.append(oldState)
//        
//        delegate?.stateMachine(self, didTransitionFrom: oldState, to: newState)
//        return true
//    }
//    
//    private func canTransition(from: BorrowerFlowState, to: BorrowerFlowState) -> Bool {
//        switch (from, to) {
//        // Onboarding flows
//        case (.initial, .onboarding(.openApp)):
//            return true
//        case (.onboarding(.openApp), .onboarding(.register)):
//            return true
//        case (.onboarding(.register), .onboarding(.verifyOTP)):
//            return true
//        case (.onboarding(.verifyOTP), .onboarding(.setUpProfile)):
//            return true
//        case (.onboarding(.setUpProfile), .onboarding(.uploadKYCDocs)):
//            return true
//        case (.onboarding(.uploadKYCDocs), .kycPending):
//            return true
//        case (.kycPending, .kycApproved):
//            return true
//        case (.kycPending, .kycReuploadRequired):
//            return true
//        case (.kycReuploadRequired, .onboarding(.uploadKYCDocs)):
//            return true
//        case (.kycApproved, .loanSelection):
//            return true
//            
//        // Loan application flows
//        case (.loanSelection, .applicationDraft):
//            return true
//        case (.applicationDraft, .applicationDraft): // Can keep editing draft
//            return true
//        case (.applicationDraft, .applicationSubmitted):
//            return true
//        case (.applicationSubmitted, .applicationUnderReview):
//            return true
//        case (.applicationUnderReview, .applicationApproved):
//            return true
//        case (.applicationUnderReview, .applicationRejected):
//            return true
//        case (.applicationUnderReview, .applicationSubmitted): // For corrections
//            return true
//            
//        // Post-approval flows
//        case (.applicationApproved, .loanDisbursed):
//            return true
//        case (.loanDisbursed, .activeLoan):
//            return true
//        case (.activeLoan, .activeLoan): // Stay in active loan while paying EMIs
//            return true
//        case (.activeLoan, .loanClosed):
//            return true
//            
//        // Back to previous states for reapplication
//        case (.applicationRejected, .loanSelection):
//            return true
//        case (.loanClosed, .loanSelection):
//            return true
//            
//        default:
//            return false
//        }
//    }
//    
//    public func reset() {
//        currentState = .initial
//        stateHistory.removeAll()
//    }
//}
//
//public protocol BorrowerStateMachineDelegate: AnyObject {
//    func stateMachine(_ machine: BorrowerStateMachine, didTransitionFrom: BorrowerFlowState, to: BorrowerFlowState)
//}
//
//// MARK: - Flow Validator with State Context
//
//public struct BorrowerFlowContext {
//    public let session: BorrowerSession
//    public let stateMachine: BorrowerStateMachine
//    
//    public init(session: BorrowerSession, stateMachine: BorrowerStateMachine) {
//        self.session = session
//        self.stateMachine = stateMachine
//    }
//    
//    // MARK: - Validation Methods
//    
//    public func canCompleteOnboarding() -> (isValid: Bool, reason: String?) {
//        guard let kyc = session.kycProfile, kyc.isVerified else {
//            return (false, "KYC documents not verified")
//        }
//        return (true, nil)
//    }
//    
//    public func canStartLoanApplication() -> (isValid: Bool, reason: String?) {
//        guard session.isOnboardingComplete else {
//            return (false, "Onboarding not complete")
//        }
//        guard let kyc = session.kycProfile, kyc.isVerified else {
//            return (false, "KYC verification pending")
//        }
//        return (true, nil)
//    }
//    
//    public func canSubmitApplication(_ app: LoanApplication) -> (isValid: Bool, reason: String?) {
//        guard app.status == .draft else {
//            return (false, "Application is not in draft state")
//        }
//        guard app.requestedAmount > 0 else {
//            return (false, "Loan amount must be greater than 0")
//        }
//        guard app.tenureMonths > 0 && app.tenureMonths <= 84 else {
//            return (false, "Loan duration must be between 1 and 84 months")
//        }
//        
//        // Check if required documents are attached
//        let requiredDocTypes = getRequiredDocumentsForApplication(app.loanType)
//        let uploadedDocTypes = app.documents.map { $0.documentType }
//        
//        let hasAllRequired = requiredDocTypes.allSatisfy { req in
//            uploadedDocTypes.contains { uploaded in
//                uploaded.localizedCaseInsensitiveCompare(req) == .orderedSame
//            }
//        }
//        
//        guard hasAllRequired else {
//            return (false, "All required documents must be submitted (\(requiredDocTypes.joined(separator: ", ")))")
//        }
//        
//        return (true, nil)
//    }
//    
//    public func canPayEMI(_ emi: EMIEntry) -> (isValid: Bool, reason: String?) {
//        guard emi.status != .paid else {
//            return (false, "EMI is already paid")
//        }
//        guard emi.pendingAmount > 0 else {
//            return (false, "EMI pending amount is 0")
//        }
//        guard emi.dueDate <= Date() else {
//            let formatter = DateFormatter()
//            formatter.dateStyle = .medium
//            let dueDateStr = formatter.string(from: emi.dueDate)
//            return (false, "EMI is due on \(dueDateStr)")
//        }
//        return (true, nil)
//    }
//    
//    public func canCloseLoan(_ loan: ActiveLoan) -> (isValid: Bool, reason: String?) {
//        guard loan.loanStatus == .active else {
//            return (false, "Loan is not active")
//        }
//        guard loan.totalEMIsPending == 0 && !loan.hasOverdueEMIs else {
//            return (false, "All EMIs must be paid before closing the loan")
//        }
//        return (true, nil)
//    }
//    
//    // MARK: - Dependency Checking
//    
//    public func getBlockersForLoanApplication() -> [String] {
//        var blockers: [String] = []
//        
//        if !session.isOnboardingComplete {
//            blockers.append("Complete onboarding process")
//        }
//        
//        guard let kycProfile = session.kycProfile else {
//            blockers.append("Create KYC profile and upload documents")
//            return blockers
//        }
//        
//        if kycProfile.documents.isEmpty {
//            blockers.append("Upload KYC documents")
//        }
//        
//        if kycProfile.overallStatus != .verified {
//            blockers.append("Complete KYC verification")
//        }
//        
//        return blockers
//    }
//    
//    public func getRequiredDocumentsForApplication(_ loanType: LoanType) -> [String] {
//        // Different loan types may require different documents
//        switch loanType {
//        case .personal:
//            return ["Income Proof", "Bank Statement", "Identity Proof"]
//        case .home:
//            return ["Income Proof", "Bank Statement", "Property Documents", "Insurance Quote"]
//        case .vehicle:
//            return ["Income Proof", "Bank Statement", "Insurance Quote"]
//        case .business:
//            return ["Business Registration", "ITR", "Bank Statement", "Business Plan"]
//        case .education:
//            return ["Admission Letter", "Fee Quote", "Bank Statement"]
//        case .gold:
//            return ["Gold Valuation Certificate", "Identity Proof"]
//        case .insurance:
//            return ["Insurance Policy Document", "Premium Receipt"]
//        case .taxation:
//            return ["Tax Return Document", "Income Proof"]
//        case .quick:
//            return ["Salary Slip", "Bank Statement"]
//        case .government:
//            return ["Government ID/Scheme Document", "Eligibility Certificate"]
//        }
//    }
//}
//
//// MARK: - Extended State Machine with Context
//
//public class BorrowerFlowStateMachine {
//    private let stateMachine: BorrowerStateMachine
//    private let context: BorrowerFlowContext
//    
//    public init(session: BorrowerSession, stateMachine: BorrowerStateMachine) {
//        self.stateMachine = stateMachine
//        self.context = BorrowerFlowContext(session: session, stateMachine: stateMachine)
//    }
//    
//    public func validateAndTransition(to newState: BorrowerFlowState) -> (success: Bool, errors: [String]) {
//        var errors: [String] = []
//        
//        // Validate based on target state
//        switch newState {
//        case .loanSelection:
//            let (isValid, reason) = context.canStartLoanApplication()
//            if !isValid, let reason = reason {
//                errors.append(reason)
//            }
//            
//        case .applicationSubmitted:
//            if let app = context.session.currentApplication {
//                let (isValid, reason) = context.canSubmitApplication(app)
//                if !isValid, let reason = reason {
//                    errors.append(reason)
//                }
//            } else {
//                errors.append("No application in progress")
//            }
//            
//        case .kycApproved:
//            if context.session.kycProfile?.documents.isEmpty ?? true {
//                errors.append("No KYC documents uploaded")
//            }
//            
//        default:
//            break
//        }
//        
//        if errors.isEmpty {
//            let success = stateMachine.transition(to: newState)
//            return (success, success ? [] : ["Invalid state transition"])
//        } else {
//            return (false, errors)
//        }
//    }
//    
//    public var currentState: BorrowerFlowState {
//        stateMachine.currentState
//    }
//}
