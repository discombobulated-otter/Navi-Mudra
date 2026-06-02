//
//  lmsAdminTests.swift
//  lmsAdminTests
//
//  Created by Kartik Kaushik on 01/06/26.
//

import Testing
import Foundation
@testable import lms_admin

struct lmsAdminTests {

    // MARK: - BankEmployee Tests
    struct BankEmployeeTests {
        @Test("Test employee full name formatting")
        func testEmployeeFullName() {
            var employee = BankEmployee(
                userId: UUID(),
                employeeCode: "EMP001",
                firstName: "Aarav",
                lastName: "Sharma",
                email: "aarav.sharma@bank.com",
                phoneNumber: "+91 98765 43210",
                branchName: "Mumbai Main",
                branchId: "BR-MUM01",
                region: "West",
                role: .officer
            )
            
            #expect(employee.fullName == "Aarav Sharma")
            
            // Empty last name
            employee.lastName = ""
            #expect(employee.fullName == "Aarav")
            
            // Whitespace last name
            employee.lastName = "   "
            #expect(employee.fullName == "Aarav")
        }
    }
    
    // MARK: - BankEmployeeSession Tests
    struct BankEmployeeSessionTests {
        @Test("Test session expiration and activity updates")
        func testSessionExpirationAndActivity() {
            let employee = BankEmployee(
                userId: UUID(),
                employeeCode: "EMP002",
                firstName: "Priya",
                lastName: "Patel",
                email: "priya.patel@bank.com",
                phoneNumber: "+91 98765 43211",
                branchName: "Delhi East",
                branchId: "BR-DEL02",
                region: "North",
                role: .manager
            )
            
            var session = BankEmployeeSession(employee: employee)
            #expect(!session.isSessionExpired)
            
            // Explicitly set past expiration date
            session.expiresAt = Date().addingTimeInterval(-10)
            #expect(session.isSessionExpired)
            
            // Test update activity
            let originalActivity = session.lastActivityAt
            // Wait slightly or simulate future date
            session.updateActivity()
            #expect(session.lastActivityAt >= originalActivity)
        }
    }
    
    // MARK: - KYCVerification Tests
    struct KYCVerificationTests {
        @Test("Test KYC verification completion, pending and rejected document filtering")
        func testKYCVerificationLogic() {
            let borrowerId = UUID()
            var kyc = KYCVerification(borrowerId: borrowerId)
            
            #expect(!kyc.isComplete)
            #expect(kyc.pendingDocuments.isEmpty)
            #expect(kyc.rejectedDocuments.isEmpty)
            
            let doc1 = KYCVerificationDocument(
                documentType: "pan",
                documentUrl: URL(string: "https://bank.com/docs/pan.jpg")!
            )
            
            var doc2 = KYCVerificationDocument(
                documentType: "aadhaar",
                documentUrl: URL(string: "https://bank.com/docs/aadhaar.jpg")!
            )
            doc2.verificationStatus = .rejected
            
            kyc.documents = [doc1, doc2]
            
            // One pending, one rejected
            #expect(kyc.pendingDocuments.count == 1)
            #expect(kyc.pendingDocuments.first?.documentType == "pan")
            #expect(kyc.rejectedDocuments.count == 1)
            #expect(kyc.rejectedDocuments.first?.documentType == "aadhaar")
            #expect(!kyc.isComplete)
            
            // Update overall status to approved — according to the model definition, this makes verification complete
            kyc.overallStatus = .approved
            #expect(kyc.isComplete)
            
            // Set to rejected — should not be complete
            kyc.overallStatus = .rejected
            #expect(!kyc.isComplete)
        }
    }
    
    // MARK: - OfficerReview & ManagerReview Tests
    struct ReviewTests {
        @Test("Test officer review status properties")
        func testOfficerReviewStatus() {
            var review = OfficerReview(
                applicationId: UUID(),
                officerId: UUID(),
                riskAssessmentId: UUID(),
                recommendedAmount: 500000,
                recommendedInterestRate: 9.5,
                recommendedTenureMonths: 24
            )
            
            review.status = .approved
            #expect(review.isApproved)
            #expect(!review.isRejected)
            
            review.status = .rejected
            #expect(!review.isApproved)
            #expect(review.isRejected)
            
            review.status = .sendToManager
            #expect(!review.isApproved)
            #expect(!review.isRejected)
        }
        
        @Test("Test manager review decision properties")
        func testManagerReviewDecision() {
            var review = ManagerReview(
                applicationId: UUID(),
                managerId: UUID(),
                officerReviewId: UUID(),
                approvedAmount: 450000,
                approvedInterestRate: 9.8,
                approvedTenureMonths: 24
            )
            
            review.decision = .approved
            #expect(review.isApproved)
            
            review.decision = .rejected
            #expect(!review.isApproved)
        }
    }
    
    // MARK: - RiskAssessment Tests
    struct RiskAssessmentTests {
        @Test("Test calculateRiskLevel validation for low, medium, high, and very high profiles")
        func testRiskAssessmentCalculation() {
            // 1. Low Risk Profile (High credit score, low debt-to-income)
            var lowRisk = RiskAssessment(
                applicationId: UUID(),
                borrowerId: UUID(),
                creditScore: 800,
                existingLoans: 0,
                monthlyIncome: 100000,
                existingDebts: 5000 // 5% DTI
            )
            lowRisk.calculateRiskLevel()
            #expect(lowRisk.riskLevel == .low)
            #expect(lowRisk.eligibilityScore >= 80)
            #expect(lowRisk.riskFactors.isEmpty)
            
            // 2. Medium Risk Profile (Fair credit score)
            var medRisk = RiskAssessment(
                applicationId: UUID(),
                borrowerId: UUID(),
                creditScore: 680,
                existingLoans: 1,
                monthlyIncome: 100000,
                existingDebts: 20000 // 20% DTI
            )
            medRisk.calculateRiskLevel()
            #expect(medRisk.riskLevel == .medium)
            #expect(medRisk.riskFactors.isEmpty)
            
            // 3. High Risk Profile (Low credit score, multiple loans, high DTI)
            var highRisk = RiskAssessment(
                applicationId: UUID(),
                borrowerId: UUID(),
                creditScore: 600,
                existingLoans: 3,
                monthlyIncome: 50000,
                existingDebts: 30000 // 60% DTI
            )
            highRisk.calculateRiskLevel()
            #expect(highRisk.riskLevel == .high)
            #expect(highRisk.riskFactors.contains("Low credit score"))
            #expect(highRisk.riskFactors.contains("High debt-to-income ratio"))
            #expect(highRisk.riskFactors.contains("Multiple existing loans"))
            
            // 4. Very High Risk Profile
            var veryHighRisk = RiskAssessment(
                applicationId: UUID(),
                borrowerId: UUID(),
                creditScore: 450,
                existingLoans: 5,
                monthlyIncome: 30000,
                existingDebts: 25000 // 83% DTI
            )
            veryHighRisk.calculateRiskLevel()
            #expect(veryHighRisk.riskLevel == .veryHigh)
        }
    }
    
    // MARK: - SanctionLetter Tests
    struct SanctionLetterTests {
        @Test("Test sanction letter validation logic")
        func testSanctionLetterValidation() {
            var letter = SanctionLetter(
                applicationId: UUID(),
                borrowerId: UUID(),
                sanctionAmount: 500000,
                sanctionInterestRate: 10.5,
                tenureMonths: 36,
                monthlyEmi: 16250,
                totalRepayableAmount: 585000,
                processingFee: 5000
            )
            
            #expect(letter.isValid)
            #expect(!letter.isAccepted)
            
            // Expired status
            letter.status = .expired
            #expect(!letter.isValid)
            
            // Restore status, set expired date
            letter.status = .generated
            letter.validUntilDate = Date().addingTimeInterval(-10)
            #expect(!letter.isValid)
            
            // Accepted status
            letter.status = .accepted
            letter.acceptedAt = Date()
            #expect(letter.isAccepted)
        }
    }
    
    // MARK: - LoanProcessingTask Tests
    struct LoanProcessingTaskTests {
        @Test("Test loan processing task overdue checks")
        func testTaskOverdueCheck() {
            var task = LoanProcessingTask(
                applicationId: UUID(),
                assignedToId: UUID(),
                assignedById: UUID(),
                taskType: .kycVerification
            )
            
            #expect(!task.isOverdue) // No due date
            
            // Due date in the future
            task.dueDate = Date().addingTimeInterval(3600)
            #expect(!task.isOverdue)
            
            // Due date in the past, status pending
            task.dueDate = Date().addingTimeInterval(-3600)
            task.status = "pending"
            #expect(task.isOverdue)
            
            // Due date in the past, status completed
            task.status = "completed"
            #expect(!task.isOverdue)
        }
    }
    
    // MARK: - PortfolioAnalytics Tests
    struct PortfolioAnalyticsTests {
        @Test("Test portfolio approval percentage")
        func testPortfolioApprovalPercentage() {
            var analytics = PortfolioAnalytics(
                branchId: "BR001",
                region: "North",
                totalApplications: 100,
                approvedLoans: 75,
                rejectedLoans: 25,
                totalDisbursedAmount: 5000000,
                totalRecoveredAmount: 2000000,
                pendingCollections: 3000000
            )
            
            #expect(analytics.approvalPercentage == 75.0)
            
            analytics.totalApplications = 0
            #expect(analytics.approvalPercentage == 0.0)
        }
    }

    // MARK: - AdminAuthViewModel Tests
    @MainActor
    struct AdminAuthViewModelTests {
        @Test("Test reset password mismatch")
        func testResetPasswordMismatch() async {
            let vm = AdminAuthViewModel()
            vm.resetToken = "token-123"
            let success = await vm.resetPassword(password: "pass123", confirmPassword: "pass456")
            #expect(!success)
            #expect(vm.errorMessage == "Passwords do not match.")
        }
        
        @Test("Test reset password no token")
        func testResetPasswordNoToken() async {
            let vm = AdminAuthViewModel()
            let success = await vm.resetPassword(password: "pass123", confirmPassword: "pass123")
            #expect(!success)
            #expect(vm.errorMessage == "Reset token missing.")
        }
        
        @Test("Test reset states")
        func testResetStates() {
            let vm = AdminAuthViewModel()
            vm.isLoading = true
            vm.errorMessage = "error"
            vm.isAuthenticated = true
            vm.mustChangePassword = true
            vm.otpSent = true
            vm.otpVerified = true
            
            vm.resetStates()
            
            #expect(!vm.isLoading)
            #expect(vm.errorMessage == nil)
            #expect(!vm.isAuthenticated)
            #expect(!vm.mustChangePassword)
            #expect(!vm.otpSent)
            #expect(!vm.otpVerified)
            #expect(vm.loggedInUser == nil)
        }
        
        @Test("Test clear error")
        func testClearError() {
            let vm = AdminAuthViewModel()
            vm.errorMessage = "some error"
            vm.clearError()
            #expect(vm.errorMessage == nil)
        }
        
        @Test("Test sign in validation error cases")
        func testSignInValidation() async {
            let vm = AdminAuthViewModel()
            
            // Invalid email
            var success = await vm.signIn(email: "invalid-email", password: "password123")
            #expect(!success)
            #expect(vm.errorMessage == "Please enter a valid email address.")
            
            // Short password
            success = await vm.signIn(email: "test@bank.com", password: "123")
            #expect(!success)
            #expect(vm.errorMessage == "Password must be at least 6 characters long.")
        }
        
        @Test("Test change password validation")
        func testChangePasswordValidation() async {
            let vm = AdminAuthViewModel()
            let success = await vm.changePassword(current: "oldPass", new: "short")
            #expect(!success)
            #expect(vm.errorMessage == "New password must be at least 8 characters long.")
        }
    }
    
    // MARK: - BankDataStore Tests
    struct BankDataStoreTests {
        @Test("Test employee operations: add, get, and duplicate code error")
        func testEmployeeOperations() throws {
            let store = BankDataStore()
            
            let emp1 = BankEmployee(
                userId: UUID(), employeeCode: "EMP001", firstName: "Alice", lastName: "Smith",
                email: "alice@bank.com", phoneNumber: "123", branchName: "Main", branchId: "BR1", region: "North", role: .officer
            )
            
            try store.addEmployee(emp1)
            #expect(store.employees.count == 1)
            #expect(store.getEmployee(id: emp1.id)?.firstName == "Alice")
            
            // Duplicate employee code throws error
            let emp2 = BankEmployee(
                userId: UUID(), employeeCode: "EMP001", firstName: "Bob", lastName: "Smith",
                email: "bob@bank.com", phoneNumber: "456", branchName: "Main", branchId: "BR1", region: "North", role: .manager
            )
            
            #expect(throws: BankDataStoreError.employeeAlreadyExists) {
                try store.addEmployee(emp2)
            }
        }
        
        @Test("Test role-based employee filtering")
        func testRoleBasedEmployeeFiltering() throws {
            let store = BankDataStore()
            
            let officer = BankEmployee(
                userId: UUID(), employeeCode: "EMP001", firstName: "Alice", lastName: "Smith",
                email: "alice@bank.com", phoneNumber: "123", branchName: "Main", branchId: "BR1", region: "North", role: .officer
            )
            let manager = BankEmployee(
                userId: UUID(), employeeCode: "EMP002", firstName: "Bob", lastName: "Smith",
                email: "bob@bank.com", phoneNumber: "456", branchName: "Main", branchId: "BR1", region: "North", role: .manager
            )
            let admin = BankEmployee(
                userId: UUID(), employeeCode: "EMP003", firstName: "Charlie", lastName: "Smith",
                email: "charlie@bank.com", phoneNumber: "789", branchName: "Main", branchId: "BR1", region: "North", role: .admin
            )
            
            try store.addEmployee(officer)
            try store.addEmployee(manager)
            try store.addEmployee(admin)
            
            let officers = store.getEmployeesByRole(.officer)
            let managers = store.getEmployeesByRole(.manager)
            let admins = store.getEmployeesByRole(.admin)
            
            #expect(officers.count == 1)
            #expect(officers.first?.firstName == "Alice")
            #expect(managers.count == 1)
            #expect(managers.first?.firstName == "Bob")
            #expect(admins.count == 1)
            #expect(admins.first?.firstName == "Charlie")
        }
        
        @Test("Test permission management: grant, revoke, and check")
        func testPermissionManagement() throws {
            let store = BankDataStore()
            
            let empId = UUID()
            let perm1 = Permission(name: "approve_loan", module: "loans", action: .approve, description: "Approve a loan")
            let perm2 = Permission(name: "view_kyc", module: "kyc", action: .view, description: "View KYC documents")
            
            store.permissions = [perm1, perm2]
            
            #expect(!store.hasPermission(employeeId: empId, permissionName: "approve_loan"))
            
            // Grant permission
            try store.grantPermission(employeeId: empId, permissionId: perm1.id)
            #expect(store.hasPermission(employeeId: empId, permissionName: "approve_loan"))
            #expect(!store.hasPermission(employeeId: empId, permissionName: "view_kyc"))
            
            // Revoke permission
            try store.revokePermission(employeeId: empId, permissionId: perm1.id)
            #expect(!store.hasPermission(employeeId: empId, permissionName: "approve_loan"))
        }
        
        @Test("Test session management flow")
        func testSessionManagementFlow() {
            let store = BankDataStore()
            #expect(!store.isSessionValid())
            
            let employee = BankEmployee(
                userId: UUID(), employeeCode: "EMP001", firstName: "Alice", lastName: "Smith",
                email: "alice@bank.com", phoneNumber: "123", branchName: "Main", branchId: "BR1", region: "North", role: .officer
            )
            
            store.createSession(employee: employee)
            #expect(store.isSessionValid())
            #expect(store.currentSession?.employee.firstName == "Alice")
            
            store.endSession()
            #expect(!store.isSessionValid())
            #expect(store.currentSession == nil)
        }
    }
}
