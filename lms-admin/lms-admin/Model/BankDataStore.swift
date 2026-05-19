//
//  BankDataStore.swift
//  lms-admin
//
//  Created by Kartik Kaushik on 19/05/26.
//

import Foundation

// MARK: - Mock Data Store

@Observable
final class MockBankDataStore {
	
	// MARK: - Shared Singleton
	
	static let shared = MockBankDataStore()
	
	private init() {
		seedMockData()
	}
	
	// MARK: - Employees
	
	var employees: [BankEmployee] = []
	
	// MARK: - Applications
	
	var applications: [BankLoanApplication] = []
	
	// MARK: - Officer Reviews
	
	var officerReviews: [LoanOfficerReview] = []
	
	// MARK: - Manager Reviews
	
	var managerReviews: [ManagerReview] = []
	
	// MARK: - Loan Configurations
	
	var loanConfigurations: [LoanConfiguration] = []
	
	// MARK: - Audit Logs
	
	var auditLogs: [AuditLog] = []
	
	// MARK: - Portfolio Analytics
	
	var portfolioAnalytics = PortfolioAnalytics(
		totalApplications: 120,
		approvedLoans: 92,
		rejectedLoans: 18,
		totalDisbursedAmount: 2_40_00_000,
		pendingCollections: 12_00_000,
		npaRatio: 2.8,
		collectionEfficiency: 94.2
	)
}

// MARK: - Mock Seeder

private extension MockBankDataStore {
	
	func seedMockData() {
		
		// MARK: Employees
		
		let officer = BankEmployee(
			employeeCode: "OFF-1001",
			firstName: "Arjun",
			lastName: "Rao",
			email: "arjun.rao@bank.com",
			phoneNumber: "+91-9876543210",
			branchName: "Bangalore Main Branch",
			region: "South Zone",
			role: .loanOfficer
		)
		
		let manager = BankEmployee(
			employeeCode: "MGR-2001",
			firstName: "Priya",
			lastName: "Sharma",
			email: "priya.sharma@bank.com",
			phoneNumber: "+91-9999999999",
			branchName: "Bangalore Main Branch",
			region: "South Zone",
			role: .manager
		)
		
		let admin = BankEmployee(
			employeeCode: "ADM-3001",
			firstName: "Karan",
			lastName: "Mehta",
			email: "karan.mehta@bank.com",
			phoneNumber: "+91-8888888888",
			branchName: "Head Office",
			region: "India",
			role: .admin
		)
		
		employees = [
			officer,
			manager,
			admin
		]
		
		// MARK: Borrowers
		
		let borrower1 = BorrowerSnapshot(
			borrowerId: UUID(),
			fullName: "Rahul Kumar",
			phoneNumber: "+91-9000000001",
			creditScore: 765,
			monthlyIncome: 85_000
		)
		
		let borrower2 = BorrowerSnapshot(
			borrowerId: UUID(),
			fullName: "Sneha Patel",
			phoneNumber: "+91-9000000002",
			creditScore: 689,
			monthlyIncome: 52_000
		)
		
		// MARK: Applications
		
		var application1 = BankLoanApplication(
			borrower: borrower1,
			loanType: "Home Loan",
			requestedAmount: 45_00_000,
			tenureInMonths: 240,
			interestRate: 8.5
		)
		
		application1.assignedOfficerId = officer.id
		
		var application2 = BankLoanApplication(
			borrower: borrower2,
			loanType: "Personal Loan",
			requestedAmount: 6_00_000,
			tenureInMonths: 48,
			interestRate: 12.5
		)
		
		application2.assignedOfficerId = officer.id
		
		applications = [
			application1,
			application2
		]
		
		// MARK: Risk Assessment
		
		let assessment = RiskAssessment(
			creditScore: 765,
			existingLoans: 2_50_000,
			monthlyIncome: 85_000,
			eligibilityScore: 91.4,
			riskLevel: .low,
			assessedAt: Date()
		)
		
		// MARK: Officer Reviews
		
		var review1 = LoanOfficerReview(
			applicationId: application1.id,
			officerId: officer.id
		)
		
		review1.status = .recommended
		
		review1.riskAssessment = assessment
		
		review1.recommendedAmount = 42_00_000
		review1.recommendedInterestRate = 8.35
		
		review1.comments = [
			OfficerComment(
				officerId: officer.id,
				applicationId: application1.id,
				comment: "Stable income and strong repayment history."
			)
		]
		
		review1.reviewedAt = Date()
		
		var review2 = LoanOfficerReview(
			applicationId: application2.id,
			officerId: officer.id
		)
		
		review2.status = .documentsRequested
		
		review2.requestedDocuments = [
			RequestedDocument(
				documentName: "Salary Slips",
				reason: "Latest 3 months salary slips required."
			)
		]
		
		review2.comments = [
			OfficerComment(
				officerId: officer.id,
				applicationId: application2.id,
				comment: "Need updated salary proof before proceeding."
			)
		]
		
		officerReviews = [
			review1,
			review2
		]
		
		// MARK: Manager Reviews
		
		var managerReview = ManagerReview(
			applicationId: application1.id,
			managerId: manager.id,
			officerReviewId: review1.id
		)
		
		managerReview.decision = .approved
		managerReview.approvedAmount = 40_00_000
		managerReview.approvedInterestRate = 8.4
		managerReview.remarks = "Approved based on strong profile."
		managerReview.reviewedAt = Date()
		
		managerReviews = [
			managerReview
		]
		
		// MARK: Loan Configurations
		
		let homeLoan = LoanConfiguration(
			loanType: "Home Loan",
			minimumAmount: 5_00_000,
			maximumAmount: 1_00_00_000,
			minimumInterestRate: 8.2,
			maximumInterestRate: 10.5,
			processingFeePercentage: 1.2,
			eligibilityCriteria: "Minimum salary ₹40,000/month"
		)
		
		let personalLoan = LoanConfiguration(
			loanType: "Personal Loan",
			minimumAmount: 50_000,
			maximumAmount: 20_00_000,
			minimumInterestRate: 10.5,
			maximumInterestRate: 18.0,
			processingFeePercentage: 2.0,
			eligibilityCriteria: "Minimum salary ₹25,000/month"
		)
		
		loanConfigurations = [
			homeLoan,
			personalLoan
		]
		
		// MARK: Audit Logs
		
		auditLogs = [
			AuditLog(
				actorId: admin.id,
				actorRole: .admin,
				action: "Created Loan Configuration",
				entityId: homeLoan.id
			),
			
			AuditLog(
				actorId: officer.id,
				actorRole: .loanOfficer,
				action: "Recommended Loan Application",
				entityId: application1.id
			),
			
			AuditLog(
				actorId: manager.id,
				actorRole: .manager,
				action: "Approved Loan",
				entityId: application1.id
			)
		]
	}
}
