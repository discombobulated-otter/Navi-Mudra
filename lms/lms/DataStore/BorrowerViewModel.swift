//import Foundation
//import SwiftUI
//import Combine
//
//// MARK: - Observable Borrower ViewModel
//
//@Observable
//final class BorrowerViewModel {
//    var session: BorrowerSession
//    var isLoading: Bool = false
//    var error: BorrowerError?
//    
//    init(borrower: BorrowerProfile) {
//        self.session = BorrowerSession(borrowerId: borrower.id, profile: borrower)
//    }
//    
//    // MARK: - Onboarding Flow
//    
//    func completeOnboarding() async throws {
//        isLoading = true
//        defer { isLoading = false }
//        
//        // Validate KYC is complete
//        guard session.kycProfile.isComplete else {
//            throw BorrowerError.kycNotComplete
//        }
//        
//        session.completeOnboarding()
//        try await saveSession()
//    }
//    
//    // MARK: - KYC Management
//    
//    func uploadKYCDocument(_ document: KYCDocument) async throws {
//        // In real app, upload to server/cloud storage
//        var doc = document
//        doc.verificationStatus = .pending
//        
//        session.kycProfile.documents.append(doc)
//        session.lastActivityAt = Date()
//        try await saveSession()
//    }
//    
//    func reuploadKYCDocument(documentId: UUID, newDocument: KYCDocument) async throws {
//        guard let index = session.kycProfile.documents.firstIndex(where: { $0.id == documentId }) else {
//            throw BorrowerError.documentNotFound
//        }
//        
//        var updatedDoc = newDocument
//        updatedDoc.verificationStatus = .pending
//        updatedDoc.reuploadRequired = false
//        
//        session.kycProfile.documents[index] = updatedDoc
//        session.lastActivityAt = Date()
//        try await saveSession()
//    }
//    
//    // MARK: - Loan Application Flow
//    
//    func createNewLoanApplication(
//        loanType: LoanType,
//        amount: Double,
//        duration: Int,
//        interestRate: Double
//    ) throws -> LoanApplication {
//        guard session.canApplyForLoan else {
//            throw BorrowerError.cannotApplyForLoan
//        }
//        
//        let application = LoanApplication(
//            borrowerId: session.borrowerId,
//            loanType: loanType,
//            loanAmount: amount,
//            loanDuration: duration,
//            interestRate: interestRate
//        )
//        
//        return application
//    }
//    
//    func saveDraftApplication(_ application: LoanApplication) async throws {
//        var appToSave = application
//        if session.currentApplication?.id == application.id {
//            appToSave.status = .draft
//            if let index = session.applications.firstIndex(where: { $0.id == application.id }) {
//                session.applications[index] = appToSave
//            } else {
//                session.applications.append(appToSave)
//            }
//        } else {
//            appToSave.status = .draft
//            session.applications.append(appToSave)
//        }
//        
//        session.lastActivityAt = Date()
//        try await saveSession()
//    }
//    
//    func submitLoanApplication(_ application: LoanApplication) async throws {
//        // Validate application is ready
//        guard BorrowerFlowValidator.canSubmitApplication(application) else {
//            throw BorrowerError.applicationIncomplete
//        }
//        
//        session.submitLoanApplication(application)
//        session.lastActivityAt = Date()
//        
//        try await saveSession()
//        
//        // Create notification for submission
//        let notification = BorrowerNotification(
//            id: UUID(),
//            borrowerId: session.borrowerId,
//            type: .applicationSubmitted,
//            title: "Application Submitted",
//            message: "Your \(application.loanType.rawValue) loan application has been submitted for review.",
//            createdAt: Date(),
//            actionURL: nil,
//            metadata: ["applicationId": application.id.uuidString]
//        )
//        await addNotification(notification)
//    }
//    
//    func addDocumentToApplication(_ document: LoanDocument, applicationId: UUID) async throws {
//        guard let index = session.applications.firstIndex(where: { $0.id == applicationId }) else {
//            throw BorrowerError.applicationNotFound
//        }
//        
//        var doc = document
//        doc.submittedWithApplication = true
//        session.applications[index].documents.append(doc)
//        session.lastActivityAt = Date()
//        try await saveSession()
//    }
//    
//    // MARK: - Loan Tracking & Notifications
//    
//    func handleApplicationStatusUpdate(_ applicationId: UUID, newStatus: ApplicationStatus) async throws {
//        guard let index = session.applications.firstIndex(where: { $0.id == applicationId }) else {
//            throw BorrowerError.applicationNotFound
//        }
//        
//        let oldStatus = session.applications[index].status
//        session.applications[index].status = newStatus
//        
//        let notification = createNotificationForStatusChange(oldStatus, newStatus, applicationId)
//        await addNotification(notification)
//        
//        session.lastActivityAt = Date()
//        try await saveSession()
//    }
//    
//    // MARK: - EMI Management
//    
//    func payEMI(loanId: UUID, emiNumber: Int, amount: Double) async throws {
//        guard let loanIndex = session.activeLoans.firstIndex(where: { $0.id == loanId }) else {
//            throw BorrowerError.loanNotFound
//        }
//        
//        guard let emiIndex = session.activeLoans[loanIndex].emiSchedule.firstIndex(where: { $0.emiNumber == emiNumber }) else {
//            throw BorrowerError.emiNotFound
//        }
//        
//        let emi = session.activeLoans[loanIndex].emiSchedule[emiIndex]
//        guard BorrowerFlowValidator.canPayEMI(emi) else {
//            throw BorrowerError.emiCannotBePaid
//        }
//        
//        // Process payment
//        session.activeLoans[loanIndex].emiSchedule[emiIndex].status = .completed
//        session.activeLoans[loanIndex].emiSchedule[emiIndex].paidDate = Date()
//        
//        // Check if all EMIs are paid
//        if session.activeLoans[loanIndex].totalEMIPending == 0 {
//            session.activeLoans[loanIndex].loanStatus = .closed
//            session.activeLoans[loanIndex].closedDate = Date()
//        }
//        
//        session.lastActivityAt = Date()
//        try await saveSession()
//        
//        let notification = BorrowerNotification(
//            id: UUID(),
//            borrowerId: session.borrowerId,
//            type: .emiReminder,
//            title: "EMI Payment Successful",
//            message: "Your EMI #\(emiNumber) of ₹\(Int(amount)) has been paid successfully.",
//            createdAt: Date(),
//            actionURL: nil,
//            metadata: ["loanId": loanId.uuidString, "emiNumber": String(emiNumber)]
//        )
//        await addNotification(notification)
//    }
//    
//    func getEMISchedule(loanId: UUID) -> [EMIEntry]? {
//        session.activeLoans.first(where: { $0.id == loanId })?.emiSchedule
//    }
//    
//    func getNextDueEMI(loanId: UUID) -> EMIEntry? {
//        session.activeLoans.first(where: { $0.id == loanId })?.nextDueEMI
//    }
//    
//    // MARK: - Notification Management
//    
//    func addNotification(_ notification: BorrowerNotification) async {
//        var notif = notification
//        session.addNotification(notif)
//        // In real app, save to persistence layer
//    }
//    
//    func markNotificationAsRead(_ notificationId: UUID) async throws {
//        session.markNotificationAsRead(notificationId)
//        try await saveSession()
//    }
//    
//    func clearAllNotifications() {
//        session.notifications.removeAll()
//    }
//    
//    // MARK: - Data Persistence
//    
//    private func saveSession() async throws {
//        // Implement actual persistence logic here
//        // For now, this is a placeholder
//        try? await Task.sleep(nanoseconds: 500_000_000) // Simulate network delay
//    }
//    
//    // MARK: - Helper Methods
//    
//    private func createNotificationForStatusChange(
//        _ oldStatus: ApplicationStatus,
//        _ newStatus: ApplicationStatus,
//        _ applicationId: UUID
//    ) -> BorrowerNotification {
//        let (title, message, type): (String, String, BorrowerNotification.NotificationType) = {
//            switch newStatus {
//            case .submitted:
//                return ("Application Submitted", "Your application is now under review.", .applicationSubmitted)
//            case .underReview:
//                return ("Under Review", "Your application is being reviewed by our team.", .applicationUnderReview)
//            case .approved:
//                return ("Approved", "Great news! Your loan application has been approved.", .applicationApproved)
//            case .rejected:
//                return ("Rejected", "Unfortunately, your loan application was not approved.", .applicationRejected)
//            case .disbursed:
//                return ("Loan Disbursed", "Your loan amount has been successfully disbursed.", .loanDisbursed)
//            default:
//                return ("Update", "Your application status has been updated.", .applicationGeneral)
//            }
//        }()
//        
//        return BorrowerNotification(
//            id: UUID(),
//            borrowerId: session.borrowerId,
//            type: type,
//            title: title,
//            message: message,
//            createdAt: Date(),
//            actionURL: nil,
//            metadata: ["applicationId": applicationId.uuidString]
//        )
//    }
//}
//
//// MARK: - Error Handling
//
//enum BorrowerError: LocalizedError {
//    case kycNotComplete
//    case cannotApplyForLoan
//    case applicationIncomplete
//    case applicationNotFound
//    case documentNotFound
//    case loanNotFound
//    case emiNotFound
//    case emiCannotBePaid
//    case networkError
//    case unknownError
//    
//    var errorDescription: String? {
//        switch self {
//        case .kycNotComplete:
//            return "KYC verification is not complete. Please complete your KYC first."
//        case .cannotApplyForLoan:
//            return "You cannot apply for a loan at this time. Please complete onboarding and KYC."
//        case .applicationIncomplete:
//            return "Please fill all required fields and attach necessary documents."
//        case .applicationNotFound:
//            return "The application could not be found."
//        case .documentNotFound:
//            return "The document could not be found."
//        case .loanNotFound:
//            return "The loan record could not be found."
//        case .emiNotFound:
//            return "The EMI record could not be found."
//        case .emiCannotBePaid:
//            return "This EMI cannot be paid at this time."
//        case .networkError:
//            return "A network error occurred. Please try again."
//        case .unknownError:
//            return "An unknown error occurred."
//        }
//    }
//}
//
//// MARK: - Sample Usage
//
//extension BorrowerViewModel {
//    static func createSampleBorrower() -> BorrowerViewModel {
//        let profile = BorrowerProfile(
//            firstName: "Rajesh",
//            lastName: "Kumar",
//            email: "rajesh@example.com",
//            phoneNumber: "+91-9876543210"
//        )
//        return BorrowerViewModel(borrower: profile)
//    }
//}
