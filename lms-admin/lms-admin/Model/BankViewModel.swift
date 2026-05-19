//
//  BankViewModel.swift
//  lms-admin
//
//  Created by Kartik Kaushik on 19/05/26.
//

import Foundation
import SwiftUI

@Observable
final class BankViewModel {
	
	// MARK: - Session State
	
	var officerSession: LoanOfficerSession?
	var managerSession: ManagerSession?
	var adminSession: AdminSession?
	
	var isLoading: Bool = false
	var error: BankError?
	
	// MARK: - Init
	
	init() { }
	
	// MARK: - Authentication
	
	func loginEmployee(_ employee: BankEmployee) async throws {
		isLoading = true
		defer { isLoading = false }
		
		switch employee.role {
		case .loanOfficer:
			officerSession = LoanOfficerSession(profile: employee)
			
		case .manager:
			managerSession = ManagerSession(profile: employee)
			
		case .admin:
			adminSession = AdminSession(profile: employee)
		}
		
		try await persistSession()
	}
	
	func logout() {
		officerSession = nil
		managerSession = nil
		adminSession = nil
	}
	
	// MARK: - Loan Officer Functions
	
	func assignApplicationToOfficer(
		_ application: BankLoanApplication
	) async throws {
		guard officerSession != nil else {
			throw BankError.invalidSession
		}
		
		officerSession?.assignedApplications.append(application)
		officerSession?.lastActivityAt = Date()
		
		try await persistSession()
	}
	
	func requestAdditionalDocuments(
		applicationId: UUID,
		document: RequestedDocument
	) async throws {
		
		guard let reviewIndex = officerSession?.reviews.firstIndex(where: {
			$0.applicationId == applicationId
		}) else {
			throw BankError.reviewNotFound
		}
		
		officerSession?.reviews[reviewIndex]
			.requestedDocuments
			.append(document)
		
		officerSession?.reviews[reviewIndex]
			.status = .documentsRequested
		
		officerSession?.reviews[reviewIndex]
			.reviewedAt = Date()
		
		try await persistSession()
	}
	
	func addOfficerComment(
		applicationId: UUID,
		comment: String
	) async throws {
		
		guard let officerId = officerSession?.officerId else {
			throw BankError.invalidSession
		}
		
		guard let reviewIndex = officerSession?.reviews.firstIndex(where: {
			$0.applicationId == applicationId
		}) else {
			throw BankError.reviewNotFound
		}
		
		let officerComment = OfficerComment(
			officerId: officerId,
			applicationId: applicationId,
			comment: comment
		)
		
		officerSession?.reviews[reviewIndex]
			.comments
			.append(officerComment)
		
		officerSession?.reviews[reviewIndex]
			.reviewedAt = Date()
		
		try await persistSession()
	}
	
	func completeRiskAssessment(
		applicationId: UUID,
		assessment: RiskAssessment
	) async throws {
		
		guard let reviewIndex = officerSession?.reviews.firstIndex(where: {
			$0.applicationId == applicationId
		}) else {
			throw BankError.reviewNotFound
		}
		
		officerSession?.reviews[reviewIndex]
			.riskAssessment = assessment
		
		officerSession?.reviews[reviewIndex]
			.status = .riskAssessmentCompleted
		
		officerSession?.reviews[reviewIndex]
			.reviewedAt = Date()
		
		try await persistSession()
	}
	
	func recommendLoan(
		applicationId: UUID,
		amount: Double,
		interestRate: Double
	) async throws {
		
		guard let reviewIndex = officerSession?.reviews.firstIndex(where: {
			$0.applicationId == applicationId
		}) else {
			throw BankError.reviewNotFound
		}
		
		officerSession?.reviews[reviewIndex]
			.recommendedAmount = amount
		
		officerSession?.reviews[reviewIndex]
			.recommendedInterestRate = interestRate
		
		officerSession?.reviews[reviewIndex]
			.status = .recommended
		
		officerSession?.reviews[reviewIndex]
			.reviewedAt = Date()
		
		try await persistSession()
	}
	
	func escalateToManager(
		application: BankLoanApplication,
		review: LoanOfficerReview
	) async throws {
		
		guard managerSession != nil else {
			throw BankError.managerSessionUnavailable
		}
		
		managerSession?.escalatedApplications.append(application)
		
		let managerReview = ManagerReview(
			applicationId: application.id,
			managerId: managerSession!.managerId,
			officerReviewId: review.id
		)
		
		managerSession?.reviews.append(managerReview)
		
		try await persistSession()
	}
	
	// MARK: - Manager Functions
	
	func approveLoan(
		applicationId: UUID,
		approvedAmount: Double,
		approvedInterestRate: Double,
		remarks: String?
	) async throws {
		
		guard let reviewIndex = managerSession?.reviews.firstIndex(where: {
			$0.applicationId == applicationId
		}) else {
			throw BankError.reviewNotFound
		}
		
		managerSession?.reviews[reviewIndex]
			.decision = .approved
		
		managerSession?.reviews[reviewIndex]
			.approvedAmount = approvedAmount
		
		managerSession?.reviews[reviewIndex]
			.approvedInterestRate = approvedInterestRate
		
		managerSession?.reviews[reviewIndex]
			.remarks = remarks
		
		managerSession?.reviews[reviewIndex]
			.reviewedAt = Date()
		
		try await persistSession()
	}
	
	func rejectLoan(
		applicationId: UUID,
		remarks: String
	) async throws {
		
		guard let reviewIndex = managerSession?.reviews.firstIndex(where: {
			$0.applicationId == applicationId
		}) else {
			throw BankError.reviewNotFound
		}
		
		managerSession?.reviews[reviewIndex]
			.decision = .rejected
		
		managerSession?.reviews[reviewIndex]
			.remarks = remarks
		
		managerSession?.reviews[reviewIndex]
			.reviewedAt = Date()
		
		try await persistSession()
	}
	
	func sendBackToOfficer(
		applicationId: UUID,
		remarks: String
	) async throws {
		
		guard let reviewIndex = managerSession?.reviews.firstIndex(where: {
			$0.applicationId == applicationId
		}) else {
			throw BankError.reviewNotFound
		}
		
		managerSession?.reviews[reviewIndex]
			.decision = .sentBack
		
		managerSession?.reviews[reviewIndex]
			.remarks = remarks
		
		managerSession?.reviews[reviewIndex]
			.reviewedAt = Date()
		
		try await persistSession()
	}
	
	// MARK: - Admin Functions
	
	func addEmployee(_ employee: BankEmployee) async throws {
		guard adminSession != nil else {
			throw BankError.invalidSession
		}
		
		adminSession?.employees.append(employee)
		adminSession?.lastActivityAt = Date()
		
		try await persistSession()
	}
	
	func deactivateEmployee(_ employeeId: UUID) async throws {
		
		guard let employeeIndex = adminSession?.employees.firstIndex(where: {
			$0.id == employeeId
		}) else {
			throw BankError.employeeNotFound
		}
		
		adminSession?.employees[employeeIndex]
			.status = .inactive
		
		adminSession?.lastActivityAt = Date()
		
		try await persistSession()
	}
	
	func updateLoanConfiguration(
		_ configuration: LoanConfiguration
	) async throws {
		
		guard let index = adminSession?.loanConfigurations.firstIndex(where: {
			$0.id == configuration.id
		}) else {
			throw BankError.configurationNotFound
		}
		
		adminSession?.loanConfigurations[index] = configuration
		
		adminSession?.lastActivityAt = Date()
		
		try await persistSession()
	}
	
	func addAuditLog(
		action: String,
		entityId: UUID,
		metadata: [String: String]? = nil
	) async {
		
		guard let adminId = adminSession?.adminId else {
			return
		}
		
		let log = AuditLog(
			actorId: adminId,
			actorRole: .admin,
			action: action,
			entityId: entityId,
			metadata: metadata
		)
		
		adminSession?.auditLogs.append(log)
	}
	
	// MARK: - Portfolio Analytics
	
	func updatePortfolioAnalytics(
		_ analytics: PortfolioAnalytics
	) {
		managerSession?.analytics = analytics
	}
	
	// MARK: - Persistence
	
	private func persistSession() async throws {
		try? await Task.sleep(
			nanoseconds: 300_000_000
		)
	}
}

// MARK: - Errors

enum BankError: LocalizedError {
	
	case invalidSession
	case reviewNotFound
	case employeeNotFound
	case configurationNotFound
	case managerSessionUnavailable
	
	var errorDescription: String? {
		switch self {
			
		case .invalidSession:
			return "Invalid employee session."
			
		case .reviewNotFound:
			return "Loan review not found."
			
		case .employeeNotFound:
			return "Employee not found."
			
		case .configurationNotFound:
			return "Loan configuration not found."
			
		case .managerSessionUnavailable:
			return "Manager session unavailable."
		}
	}	
}
