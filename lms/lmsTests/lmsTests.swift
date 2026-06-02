//
//  lmsTests.swift
//  lmsTests
//
//  Created by Kartik Kaushik on 29/05/26.
//

import Testing
import Foundation
@testable import lms

struct lmsTests {
	
	// MARK: - BorrowerFlowValidator Tests
	struct BorrowerFlowValidatorTests {
		
		@Test("Test canStartLoanApplication validation logic")
		func testCanStartLoanApplication() {
			let borrowerId = UUID()
			var session = BorrowerSession(borrowerId: borrowerId, deviceId: "device-123")
			
			// Initial state: onboarding not complete, no kyc profile
			#expect(!BorrowerFlowValidator.canStartLoanApplication(session))
			
			// Onboarding complete but no KYC profile
			session.isOnboardingComplete = true
			#expect(!BorrowerFlowValidator.canStartLoanApplication(session))
			
			// Onboarding complete, KYC profile exists but pending
			var kyc = KYCProfile(borrowerId: borrowerId)
			kyc.overallStatus = .pending
			session.kycProfile = kyc
			#expect(!BorrowerFlowValidator.canStartLoanApplication(session))
			
			// Onboarding complete, KYC profile verified
			kyc.overallStatus = .verified
			session.kycProfile = kyc
			#expect(BorrowerFlowValidator.canStartLoanApplication(session))
		}
		
		@Test("Test canSubmitApplication validation logic")
		func testCanSubmitApplication() {
			let borrowerId = UUID()
			let productId = UUID().uuidString
			var app = LoanApplication(
				borrowerId: borrowerId,
				loanProductId: productId,
				loanType: .personal,
				requestedAmount: 50000,
				tenureMonths: 12
			)
			
			// No documents initially (status draft, amount > 0, tenure > 0)
			#expect(!BorrowerFlowValidator.canSubmitApplication(app))
			
			// With documents, status draft
			let doc = LoanDocument(
				applicationId: app.id,
				documentType: "PAN",
				name: "pan.pdf",
				documentUrl: URL(string: "https://example.com/pan.pdf")!,
				uploadedBy: borrowerId
			)
			app.documents = [doc]
			#expect(BorrowerFlowValidator.canSubmitApplication(app))
			
			// Amount <= 0
			app.requestedAmount = 0
			#expect(!BorrowerFlowValidator.canSubmitApplication(app))
			app.requestedAmount = 50000
			
			// Tenure <= 0
			app.tenureMonths = 0
			#expect(!BorrowerFlowValidator.canSubmitApplication(app))
			app.tenureMonths = 12
			
			// Status other than draft
			app.status = .submitted
			#expect(!BorrowerFlowValidator.canSubmitApplication(app))
		}
		
		@Test("Test canPayEMI validation logic")
		func testCanPayEMI() {
			let loanId = UUID()
			var emi = EMIEntry(
				loanId: loanId,
				emiNumber: 1,
				dueDate: Date(),
				amount: 5000,
				principalAmount: 4000,
				interestAmount: 1000
			)
			
			// Status upcoming, pendingAmount > 0
			emi.status = .upcoming
			emi.pendingAmount = 5000
			#expect(BorrowerFlowValidator.canPayEMI(emi))
			
			// Status paid
			emi.status = .paid
			emi.pendingAmount = 0
			#expect(!BorrowerFlowValidator.canPayEMI(emi))
			
			// Status partial, pendingAmount > 0
			emi.status = .partial
			emi.pendingAmount = 2000
			#expect(BorrowerFlowValidator.canPayEMI(emi))
			
			// Status overdue, pendingAmount > 0
			emi.status = .overdue
			emi.pendingAmount = 5000
			#expect(BorrowerFlowValidator.canPayEMI(emi))
			
			// Pending amount <= 0
			emi.status = .upcoming
			emi.pendingAmount = 0
			#expect(!BorrowerFlowValidator.canPayEMI(emi))
		}
		
		@Test("Test canAcceptSanctionLetter validation logic")
		func testCanAcceptSanctionLetter() {
			let appId = UUID()
			let borrowerId = UUID()
			let now = Date()
			let futureDate = Calendar.current.date(byAdding: .day, value: 30, to: now)!
			let pastDate = now.addingTimeInterval(-86400)
			
			// Status is generated (not sent yet) — should NOT be acceptable
			let generatedLetter = SanctionLetter(
				id: UUID(), applicationId: appId, borrowerId: borrowerId,
				sanctionAmount: 100000, sanctionInterestRate: 10.5,
				tenureMonths: 24, monthlyEmi: 4637.5,
				totalRepayableAmount: 111300, processingFee: 1000,
				sanctionDate: now, validUntilDate: futureDate,
				status: .generated, pdfUrl: nil, sentAt: nil,
				acceptedAt: nil, createdAt: now
			)
			#expect(!BorrowerFlowValidator.canAcceptSanctionLetter(generatedLetter))
			
			// Status is sent with a valid future date — SHOULD be acceptable
			let sentLetter = SanctionLetter(
				id: UUID(), applicationId: appId, borrowerId: borrowerId,
				sanctionAmount: 100000, sanctionInterestRate: 10.5,
				tenureMonths: 24, monthlyEmi: 4637.5,
				totalRepayableAmount: 111300, processingFee: 1000,
				sanctionDate: now, validUntilDate: futureDate,
				status: .sent, pdfUrl: nil, sentAt: now,
				acceptedAt: nil, createdAt: now
			)
			#expect(BorrowerFlowValidator.canAcceptSanctionLetter(sentLetter))
			
			// Status is expired — should NOT be acceptable
			let expiredLetter = SanctionLetter(
				id: UUID(), applicationId: appId, borrowerId: borrowerId,
				sanctionAmount: 100000, sanctionInterestRate: 10.5,
				tenureMonths: 24, monthlyEmi: 4637.5,
				totalRepayableAmount: 111300, processingFee: 1000,
				sanctionDate: now, validUntilDate: futureDate,
				status: .expired, pdfUrl: nil, sentAt: now,
				acceptedAt: nil, createdAt: now
			)
			#expect(!BorrowerFlowValidator.canAcceptSanctionLetter(expiredLetter))
			
			// Status is sent but validUntilDate is in the past — should NOT be acceptable
			let expiredDateLetter = SanctionLetter(
				id: UUID(), applicationId: appId, borrowerId: borrowerId,
				sanctionAmount: 100000, sanctionInterestRate: 10.5,
				tenureMonths: 24, monthlyEmi: 4637.5,
				totalRepayableAmount: 111300, processingFee: 1000,
				sanctionDate: now, validUntilDate: pastDate,
				status: .sent, pdfUrl: nil, sentAt: now,
				acceptedAt: nil, createdAt: now
			)
			#expect(!BorrowerFlowValidator.canAcceptSanctionLetter(expiredDateLetter))
			
			// Status is already accepted — should NOT be acceptable
			let acceptedLetter = SanctionLetter(
				id: UUID(), applicationId: appId, borrowerId: borrowerId,
				sanctionAmount: 100000, sanctionInterestRate: 10.5,
				tenureMonths: 24, monthlyEmi: 4637.5,
				totalRepayableAmount: 111300, processingFee: 1000,
				sanctionDate: now, validUntilDate: futureDate,
				status: .accepted, pdfUrl: nil, sentAt: now,
				acceptedAt: now, createdAt: now
			)
			#expect(!BorrowerFlowValidator.canAcceptSanctionLetter(acceptedLetter))
		}
		
		@Test("Test canCloseLoan validation logic")
		func testCanCloseLoan() {
			let borrowerId = UUID()
			var loan = ActiveLoan(
				id: UUID(),
				applicationId: UUID(),
				borrowerId: borrowerId,
				loanStatus: .active,
				disbursedAmount: 100000,
				disbursedDate: Date(),
				expectedClosureDate: nil,
				actualClosureDate: nil,
				totalRepaidAmount: 100000,
				emiSchedule: [],
				createdAt: Date()
			)
			
			// Status active, no pending/overdue EMIs
			#expect(BorrowerFlowValidator.canCloseLoan(loan))
			
			// With pending EMIs
			var emi = EMIEntry(
				loanId: loan.id,
				emiNumber: 1,
				dueDate: Date(),
				amount: 5000,
				principalAmount: 4000,
				interestAmount: 1000
			)
			emi.status = .upcoming
			loan.emiSchedule = [emi]
			#expect(!BorrowerFlowValidator.canCloseLoan(loan))
			
			// With overdue EMIs
			emi.status = .overdue
			loan.emiSchedule = [emi]
			#expect(!BorrowerFlowValidator.canCloseLoan(loan))
			
			// Status is already closed
			loan.loanStatus = .closed
			emi.status = .paid
			loan.emiSchedule = [emi]
			#expect(!BorrowerFlowValidator.canCloseLoan(loan))
		}
	}
	
	// MARK: - BorrowerSession Tests
	struct BorrowerSessionTests {
		
		@Test("Test onboarding completion updates session status")
		func testCompleteOnboarding() {
			var session = BorrowerSession(borrowerId: UUID(), deviceId: "d-1")
			session.isOnboardingComplete = false
			session.currentOnboardingStep = .uploadKYCDocs
			
			session.completeOnboarding()
			
			#expect(session.isOnboardingComplete)
			#expect(session.currentOnboardingStep == nil)
		}
		
		@Test("Test notification handling logic")
		func testNotificationHandling() {
			let userId = UUID()
			var session = BorrowerSession(borrowerId: UUID(), deviceId: "d-1")
			
			let notif1 = BorrowerNotification(
				id: UUID(),
				recipientId: userId,
				type: .general,
				title: "Welcome",
				message: "Hello user",
				isRead: false,
				readAt: nil,
				actionUrl: nil,
				metadata: nil,
				createdAt: Date()
			)
			
			let notif2 = BorrowerNotification(
				id: UUID(),
				recipientId: userId,
				type: .emiReminder,
				title: "EMI Due",
				message: "Pay now",
				isRead: true,
				readAt: Date(),
				actionUrl: nil,
				metadata: nil,
				createdAt: Date()
			)
			
			session.notifications = [notif1, notif2]
			
			// unreadNotificationCount property
			#expect(session.unreadNotificationCount == 1)
			
			// Mark read
			session.markNotificationRead(notif1.id)
			#expect(session.unreadNotificationCount == 0)
			#expect(session.notifications[0].isRead)
			#expect(session.notifications[0].readAt != nil)
		}
		
		@Test("Test activeLoansRequiringPayment property")
		func testActiveLoansRequiringPayment() {
			let borrowerId = UUID()
			var session = BorrowerSession(borrowerId: borrowerId, deviceId: "d-1")
			
			var loan1 = ActiveLoan(
				id: UUID(),
				applicationId: UUID(),
				borrowerId: borrowerId,
				loanStatus: .active,
				disbursedAmount: 100000,
				disbursedDate: Date(),
				expectedClosureDate: nil,
				actualClosureDate: nil,
				totalRepaidAmount: 0,
				emiSchedule: [],
				createdAt: Date()
			)
			
			let loan2 = ActiveLoan(
				id: UUID(),
				applicationId: UUID(),
				borrowerId: borrowerId,
				loanStatus: .active,
				disbursedAmount: 50000,
				disbursedDate: Date(),
				expectedClosureDate: nil,
				actualClosureDate: nil,
				totalRepaidAmount: 0,
				emiSchedule: [],
				createdAt: Date()
			)
			
			// loan1 has an upcoming emi, loan2 has paid all emis (empty schedule means no pending nextDueEMI)
			let emi = EMIEntry(
				loanId: loan1.id,
				emiNumber: 1,
				dueDate: Date(),
				amount: 5000,
				principalAmount: 4000,
				interestAmount: 1000
			)
			loan1.emiSchedule = [emi]
			
			session.activeLoans = [loan1, loan2]
			
			let loansRequiringPayment = session.activeLoansRequiringPayment
			#expect(loansRequiringPayment.count == 1)
			#expect(loansRequiringPayment.first?.id == loan1.id)
		}
	}
	
	// MARK: - LoanApplication Tests
	struct LoanApplicationTests {
		
		@Test("Test isEditable property")
		func testIsEditable() {
			var app = LoanApplication(
				borrowerId: UUID(),
				loanProductId: UUID().uuidString,
				loanType: .personal,
				requestedAmount: 10000,
				tenureMonths: 6
			)
			
			app.status = .draft
			#expect(app.isEditable)
			
			app.status = .submitted
			#expect(!app.isEditable)
			
			app.status = .active
			#expect(!app.isEditable)
		}
	}
	
	// MARK: - ActiveLoan & EMIEntry Tests
	struct ActiveLoanAndEMITests {
		
		@Test("Test active loan computed EMI counters")
		func testActiveLoanCounters() {
			let loanId = UUID()
			var emi1 = EMIEntry(loanId: loanId, emiNumber: 1, dueDate: Date().addingTimeInterval(-86400), amount: 5000, principalAmount: 4000, interestAmount: 1000)
			emi1.status = .overdue
			
			var emi2 = EMIEntry(loanId: loanId, emiNumber: 2, dueDate: Date().addingTimeInterval(86400), amount: 5000, principalAmount: 4000, interestAmount: 1000)
			emi2.status = .upcoming
			
			var emi3 = EMIEntry(loanId: loanId, emiNumber: 3, dueDate: Date().addingTimeInterval(172800), amount: 5000, principalAmount: 4000, interestAmount: 1000)
			emi3.status = .paid
			
			let loan = ActiveLoan(
				id: loanId,
				applicationId: UUID(),
				borrowerId: UUID(),
				loanStatus: .active,
				disbursedAmount: 15000,
				disbursedDate: Date(),
				expectedClosureDate: nil,
				actualClosureDate: nil,
				totalRepaidAmount: 5000,
				emiSchedule: [emi1, emi2, emi3],
				createdAt: Date()
			)
			
			#expect(loan.totalEMIsPaid == 1)
			#expect(loan.totalEMIsPending == 1) // upcoming or partial
			#expect(loan.totalEMIsOverdue == 1)
			#expect(loan.hasOverdueEMIs)
			#expect(loan.nextDueEMI?.id == emi1.id) // overdue comes first by date
			#expect(loan.totalOutstandingAmount == 10000) // emi1 pending (5000) + emi2 pending (5000)
		}
	}
	
	// MARK: - EMIEngine Tests
	struct EMIEngineTests {
		@Test("Test Flat EMI Calculation")
		func testFlatEMICalculation() {
			let emi = EMIEngine.flatEMI(principal: 100000, annualRate: 12.0, months: 12)
			#expect(abs(emi - 9333.33) < 0.1)
		}
		
		@Test("Test Flat EMI with Zero Months")
		func testFlatEMIZeroMonths() {
			let emi = EMIEngine.flatEMI(principal: 100000, annualRate: 12.0, months: 0)
			#expect(emi == 0)
		}
		
		@Test("Test Reducing EMI Calculation")
		func testReducingEMICalculation() {
			let emi = EMIEngine.reducingEMI(principal: 100000, annualRate: 12.0, months: 12)
			#expect(abs(emi - 8884.88) < 0.1)
		}
		
		@Test("Test Reducing EMI with Zero Rate")
		func testReducingEMIZeroRate() {
			let emi = EMIEngine.reducingEMI(principal: 100000, annualRate: 0.0, months: 12)
			#expect(abs(emi - 8333.33) < 0.1)
		}
		
		@Test("Test Flat Schedule Length")
		func testFlatScheduleLength() {
			let schedule = EMIEngine.flatSchedule(principal: 100000, annualRate: 12.0, months: 12)
			#expect(schedule.count == 12)
			#expect(schedule.first?.month == 1)
			#expect(schedule.last?.month == 12)
		}
		
		@Test("Test Reducing Schedule Outstanding Balance Decreases")
		func testReducingScheduleOutstandingDecreases() {
			let schedule = EMIEngine.reducingSchedule(principal: 100000, annualRate: 12.0, months: 12)
			#expect(schedule.count == 12)
			for i in 0..<11 {
				#expect(schedule[i].outstandingBalance > schedule[i+1].outstandingBalance)
			}
			#expect(abs(schedule.last!.outstandingBalance - 0.0) < 0.1)
		}
		
		@Test("Test EMI Dispatcher")
		func testEMIDispatcher() {
			let flatVal = EMIEngine.emi(principal: 100000, annualRate: 12.0, months: 12, type: .flat)
			let reducingVal = EMIEngine.emi(principal: 100000, annualRate: 12.0, months: 12, type: .reducingBalance)
			
			#expect(flatVal == EMIEngine.flatEMI(principal: 100000, annualRate: 12.0, months: 12))
			#expect(reducingVal == EMIEngine.reducingEMI(principal: 100000, annualRate: 12.0, months: 12))
			
			let flatSched = EMIEngine.schedule(principal: 100000, annualRate: 12.0, months: 12, type: .flat)
			let reducingSched = EMIEngine.schedule(principal: 100000, annualRate: 12.0, months: 12, type: .reducingBalance)
			
			#expect(flatSched.count == 12)
			#expect(reducingSched.count == 12)
		}
	}
	
	// MARK: - BLRConfig Tests
	struct BLRConfigTests {
		@Test("Test spread for each loan type")
		func testSpreadForEachLoanType() {
			#expect(BLRConfig.spread(for: .home) == 0.25)
			#expect(BLRConfig.spread(for: .vehicle) == 0.50)
			#expect(BLRConfig.spread(for: .education) == 0.40)
			#expect(BLRConfig.spread(for: .government) == 0.15)
			#expect(BLRConfig.spread(for: .personal) == 2.50)
			#expect(BLRConfig.spread(for: .quick) == 3.50)
			#expect(BLRConfig.spread(for: .business) == 1.50)
			#expect(BLRConfig.spread(for: .gold) == 0.75)
			#expect(BLRConfig.spread(for: .insurance) == 1.00)
			#expect(BLRConfig.spread(for: .taxation) == 2.00)
		}
		
		@Test("Test margin range")
		func testMarginRange() {
			let range = BLRConfig.marginRange(for: .home)
			#expect(range.lowerBound == 0.0)
			#expect(range.upperBound == 1.75)
		}
		
		@Test("Test effective rate")
		func testEffectiveRate() {
			#expect(BLRConfig.effectiveRate(base: 8.5, margin: 1.5) == 10.0)
			#expect(BLRConfig.effectiveRate(base: 8.5, margin: -10.0) == 1.0)
		}
	}
	
	// MARK: - LoanApplicationExtension Tests
	struct LoanApplicationExtensionTests {
		@Test("Test calculated EMI with custom interest rate")
		func testCalculatedEMIWithInterestRate() {
			var app = LoanApplication(borrowerId: UUID(), loanProductId: UUID().uuidString, loanType: .personal, requestedAmount: 100000, tenureMonths: 12)
			app.interestRate = 12.0
			#expect(abs(app.calculatedEMI - 8884.88) < 0.1)
		}
		
		@Test("Test calculated EMI with zero tenure")
		func testCalculatedEMIZeroTenure() {
			let app = LoanApplication(borrowerId: UUID(), loanProductId: UUID().uuidString, loanType: .personal, requestedAmount: 100000, tenureMonths: 0)
			#expect(app.calculatedEMI == 0)
		}
		
		@Test("Test calculated EMI defaults to 11.5%")
		func testCalculatedEMIDefaultRate() {
			let app = LoanApplication(borrowerId: UUID(), loanProductId: UUID().uuidString, loanType: .personal, requestedAmount: 100000, tenureMonths: 12)
			#expect(app.interestRate == nil)
			#expect(abs(app.calculatedEMI - 8861.50) < 0.5)
		}
		
		@Test("Test total amount payable")
		func testTotalAmountPayable() {
			var app = LoanApplication(borrowerId: UUID(), loanProductId: UUID().uuidString, loanType: .personal, requestedAmount: 100000, tenureMonths: 12)
			app.interestRate = 12.0
			#expect(abs(app.totalAmountPayable - 106618.56) < 2.0)
		}
	}
	
	// MARK: - KYCProfile Tests
	struct KYCProfileTests {
		@Test("Test overall status verification computed properties")
		func testIsVerifiedAndNeedsReupload() {
			let borrowerId = UUID()
			var kyc = KYCProfile(borrowerId: borrowerId)
			
			kyc.overallStatus = .verified
			#expect(kyc.isVerified)
			#expect(!kyc.needsReupload)
			
			kyc.overallStatus = .reuploadRequired
			#expect(!kyc.isVerified)
			#expect(kyc.needsReupload)
			
			kyc.overallStatus = .pending
			#expect(!kyc.isVerified)
			#expect(!kyc.needsReupload)
		}
		
		@Test("Test pending documents filters correctly")
		func testPendingDocuments() {
			let kycId = UUID()
			var kyc = KYCProfile(borrowerId: UUID())
			
			var doc1 = KYCDocument(kycProfileId: kycId, documentType: "PAN", documentUrl: URL(string: "http://test.com/pan")!)
			doc1.verificationStatus = .pending
			
			var doc2 = KYCDocument(kycProfileId: kycId, documentType: "AADHAAR", documentUrl: URL(string: "http://test.com/aadhaar")!)
			doc2.verificationStatus = .approved
			
			kyc.documents = [doc1, doc2]
			
			#expect(kyc.pendingDocuments.count == 1)
			#expect(kyc.pendingDocuments.first?.documentType == "PAN")
		}
		
		@Test("Test init default parameters")
		func testInitDefaults() {
			let borrowerId = UUID()
			let kyc = KYCProfile(borrowerId: borrowerId)
			#expect(kyc.overallStatus == .pending)
			#expect(kyc.documents.isEmpty)
			#expect(kyc.borrowerId == borrowerId)
		}
	}
	
	// MARK: - BorrowerProfile Tests
	struct BorrowerProfileTests {
		@Test("Test fullName concatenation")
		func testFullName() {
			let profile = BorrowerProfile(userId: UUID(), firstName: "John", lastName: "Doe")
			#expect(profile.fullName == "John Doe")
		}
		
		@Test("Test support ticket default state")
		func testSupportTicketDefaults() {
			let ticket = SupportTicket(userId: UUID(), title: "Login issue", description: "Can't login")
			#expect(!ticket.resolved)
			#expect(ticket.screenshots == nil)
		}
	}
	
	// MARK: - LoanMessage Tests
	struct LoanMessageTests {
		@Test("Test isSentByBorrower computed property")
		func testIsSentByBorrower() {
			let msgBorrower = LoanMessage(id: UUID(), applicationId: UUID(), senderId: UUID(), senderRole: "borrower", messageType: .text, message: "Hello", createdAt: Date())
			let msgOfficer = LoanMessage(id: UUID(), applicationId: UUID(), senderId: UUID(), senderRole: "officer", messageType: .text, message: "Hi", createdAt: Date())
			
			#expect(msgBorrower.isSentByBorrower)
			#expect(!msgOfficer.isSentByBorrower)
		}
	}
	
	// MARK: - SanctionLetterComputedTests
	struct SanctionLetterComputedTests {
		@Test("Test sanction letter validation logic")
		func testIsValidAndAccepted() {
			var letter = SanctionLetter(
				id: UUID(),
				applicationId: UUID(),
				borrowerId: UUID(),
				sanctionAmount: 100000,
				sanctionInterestRate: 11.5,
				tenureMonths: 12,
				monthlyEmi: 8800,
				totalRepayableAmount: 105600,
				processingFee: 1000,
				sanctionDate: Date(),
				validUntilDate: Date().addingTimeInterval(3600),
				status: .sent,
				pdfUrl: nil,
				sentAt: Date(),
				acceptedAt: nil,
				createdAt: Date()
			)
			
			#expect(letter.isValid)
			#expect(!letter.isAccepted)
			#expect(letter.isPendingAction)
			
			letter.status = .expired
			#expect(!letter.isValid)
			#expect(!letter.isPendingAction)
			
			letter.status = .accepted
			letter.acceptedAt = Date()
			#expect(letter.isAccepted)
			#expect(!letter.isPendingAction)
		}
	}
	
	// MARK: - EMIEntry Tests
	struct EMIEntryTests {
		@Test("Test EMI entry totalAmountDue")
		func testTotalAmountDue() {
			var emi = EMIEntry(loanId: UUID(), emiNumber: 1, dueDate: Date(), amount: 5000, principalAmount: 4000, interestAmount: 1000)
			emi.lateFee = 250
			#expect(emi.totalAmountDue == 5250)
		}
		
		@Test("Test EMI entry isOverdue")
		func testIsOverdue() {
			var emi = EMIEntry(loanId: UUID(), emiNumber: 1, dueDate: Date(), amount: 5000, principalAmount: 4000, interestAmount: 1000)
			#expect(!emi.isOverdue)
			
			emi.status = .overdue
			#expect(emi.isOverdue)
		}
		
		@Test("Test EMI entry pendingAmount initialization")
		func testInitSetsAmountAsPending() {
			let emi = EMIEntry(loanId: UUID(), emiNumber: 1, dueDate: Date(), amount: 5000, principalAmount: 4000, interestAmount: 1000)
			#expect(emi.pendingAmount == 5000)
		}
	}
	
	// MARK: - DoubleExtension Tests
	struct DoubleExtensionTests {
		@Test("Test INR currency formatted")
		func testInrFormatted() {
			let val: Double = 1245000
			#expect(val.inrFormatted.contains("12,45,000"))
		}
		
		@Test("Test INR compact representation")
		func testInrCompact() {
			let crVal: Double = 12000000
			let lVal: Double = 1250000
			let kVal: Double = 50000
			let smallVal: Double = 750
			
			#expect(crVal.inrCompact == "₹1.2Cr")
			#expect(lVal.inrCompact == "₹12.5L")
			#expect(kVal.inrCompact == "₹50K")
			#expect(smallVal.inrCompact == "₹750")
		}
		
		@Test("Test percent formatted")
		func testPercentFormatted() {
			let rate: Double = 8.5
			#expect(rate.percentFormatted == "8.50%")
		}
	}
	
	// MARK: - AuthViewModel Tests
	@MainActor
	struct AuthViewModelTests {
		@Test("Test reset password mismatch")
		func testResetPasswordMismatch() async {
			let vm = AuthViewModel()
			vm.resetToken = "valid-token"
			let success = await vm.resetPassword(password: "pass123", confirmPassword: "pass456")
			#expect(!success)
			#expect(vm.errorMessage == "Passwords do not match.")
		}
		
		@Test("Test reset password no token")
		func testResetPasswordNoToken() async {
			let vm = AuthViewModel()
			let success = await vm.resetPassword(password: "pass123", confirmPassword: "pass123")
			#expect(!success)
			#expect(vm.errorMessage == "Reset token missing.")
		}
		
		@Test("Test reset states")
		func testResetStates() {
			let vm = AuthViewModel()
			vm.isLoading = true
			vm.errorMessage = "error"
			vm.signUpSuccess = true
			vm.otpSent = true
			vm.otpVerified = true
			vm.resetPasswordSuccess = true
			vm.shouldShowKYCAfterSignUp = true
			
			vm.resetStates()
			
			#expect(!vm.isLoading)
			#expect(vm.errorMessage == nil)
			#expect(!vm.signUpSuccess)
			#expect(!vm.otpSent)
			#expect(!vm.otpVerified)
			#expect(!vm.resetPasswordSuccess)
			#expect(!vm.shouldShowKYCAfterSignUp)
		}
		
		@Test("Test clear error")
		func testClearError() {
			let vm = AuthViewModel()
			vm.errorMessage = "some error"
			vm.clearError()
			#expect(vm.errorMessage == nil)
		}
	}
}
