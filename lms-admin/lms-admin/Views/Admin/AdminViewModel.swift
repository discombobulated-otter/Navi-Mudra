//
//  AdminViewModel.swift
//  lms-admin
//
//  Observable view model powering all 4 Admin tabs.
//  Data is local/mock — consistent with Manager & Officer views.
//

import SwiftUI

// MARK: - Admin-specific Models

public struct AdminUser: Identifiable {
    public let id: UUID
    public var name: String
    public var email: String
    public var role: AdminUserRole
    public var status: AdminUserStatus
    public let joinedDate: Date
    public var branch: String
    public var employeeCode: String?
}

public struct AdminBranch: Identifiable, Codable {
    public let id: UUID
    public var name: String
    public var ifscCode: String
    public var city: String?
    public var state: String?
    public let createdAt: Date
    
    public init(id: UUID = UUID(), name: String, ifscCode: String, city: String? = nil, state: String? = nil, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.ifscCode = ifscCode
        self.city = city
        self.state = state
        self.createdAt = createdAt
    }
}

public enum AdminUserRole: String, CaseIterable {
    case admin    = "Admin"
    case manager  = "Manager"
    case officer  = "Loan Officer"
    case borrower = "Borrower"

    var icon: String {
        switch self {
        case .admin:    return "shield.fill"
        case .manager:  return "person.badge.shield.checkmark.fill"
        case .officer:  return "person.text.rectangle.fill"
        case .borrower: return "person.fill"
        }
    }

    var color: Color {
        switch self {
        case .admin:    return .purple
        case .manager:  return AppTheme.Colors.primary
        case .officer:  return AppTheme.Colors.success
        case .borrower: return AppTheme.Colors.warning
        }
    }
}

public enum AdminUserStatus: String, CaseIterable {
    case active      = "Active"
    case suspended   = "Suspended"
    case deactivated = "Deactivated"

    var color: Color {
        switch self {
        case .active:      return AppTheme.Colors.success
        case .suspended:   return AppTheme.Colors.warning
        case .deactivated: return AppTheme.Colors.danger
        }
    }

    var icon: String {
        switch self {
        case .active:      return "checkmark.circle.fill"
        case .suspended:   return "pause.circle.fill"
        case .deactivated: return "xmark.circle.fill"
        }
    }
}

public struct AdminLoanConfig: Identifiable {
    public let id: UUID
    public var loanType: LoanType
    public var name: String
    public var icon: String
    public var iconColor: Color
    public var interestRate: Double      // annual %
    public var processingFee: Double     // %
    public var penaltyRate: Double       // %
    public var minAmount: Double         // ₹
    public var maxAmount: Double         // ₹
    public var minTenureMonths: Int
    public var maxTenureMonths: Int
    public var minMonthlySalary: Double  // ₹
    public var minCreditScore: Int
    public var isActive: Bool
}

public enum AuditEntityType: String, CaseIterable {
    case application = "Application"
    case kyc         = "KYC"
    case user        = "User"
    case loanConfig  = "Loan Config"

    var icon: String {
        switch self {
        case .application: return "doc.text.fill"
        case .kyc:         return "checkmark.shield.fill"
        case .user:        return "person.fill"
        case .loanConfig:  return "slider.horizontal.3"
        }
    }

    var color: Color {
        switch self {
        case .application: return AppTheme.Colors.primary
        case .kyc:         return AppTheme.Colors.success
        case .user:        return AppTheme.Colors.warning
        case .loanConfig:  return Color(hex: "E05050")
        }
    }
}

public enum AuditActorRole: String, CaseIterable {
    case admin    = "Admin"
    case manager  = "Manager"
    case officer  = "Officer"
    case borrower = "Borrower"

    var color: Color {
        switch self {
        case .admin:    return AppTheme.Colors.primary
        case .manager:  return Color(hex: "0891B2")
        case .officer:  return AppTheme.Colors.success
        case .borrower: return AppTheme.Colors.textSecondary
        }
    }
}

public struct AdminAuditEntry: Identifiable {
    public let id: UUID
    public let actorName: String
    public let actorRole: AuditActorRole
    public let action: String
    public let entityType: AuditEntityType
    public let entityRef: String
    public let timestamp: Date
    public let details: String?
}

public enum AuditDateFilter: String, CaseIterable {
    case today   = "Today"
    case week    = "This Week"
    case month   = "This Month"
    case allTime = "All Time"

    func startDate() -> Date? {
        let cal = Calendar.current
        switch self {
        case .today:   return cal.startOfDay(for: Date())
        case .week:    return cal.date(byAdding: .day,   value: -7,  to: Date())
        case .month:   return cal.date(byAdding: .month, value: -1,  to: Date())
        case .allTime: return nil
        }
    }
}

// MARK: - Admin View Model

@Observable
public final class AdminViewModel {

    // MARK: Bank-wide Stats
    public var totalApplications: Int    = 0
    public var totalBorrowers: Int       = 0
    public var totalEmployees: Int       = 0
    public var totalBranches: Int        = 0
    public var totalDisbursedAmount: Double = 0
    public var activeLoans: Int          = 0
    public var npaRatio: Double          = 0

    // Application status breakdown
    public var pendingCount: Int         = 0
    public var approvedCount: Int        = 0
    public var rejectedCount: Int        = 0
    public var disbursedCount: Int       = 0

    // Loan type mini-distribution (dashboard chip row)
    public var loanTypeCounts: [(name: String, count: Int, icon: String)] = []

    // MARK: - User Management
    public var users: [AdminUser] = []

    // MARK: - Branch Management
    public var branches: [AdminBranch] = []
    public var isLoadingBranches = false

    // MARK: - Loan Configuration
    public var loanConfigs: [AdminLoanConfig] = []

    // MARK: - Audit Logs
    public var auditLogs: [AdminAuditEntry] = []

    // MARK: - Toast
    public var showToast: Bool    = false
    public var toastMessage: String = ""

    // MARK: - Admin Identity
    public var adminName: String

    public var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good Morning," }
        else if hour < 17 { return "Good Afternoon," }
        else { return "Good Evening," }
    }

    public var totalDisbursedText: String {
        if totalDisbursedAmount >= 10_000_000 {
            return "₹\(String(format: "%.1f", totalDisbursedAmount / 10_000_000)) Cr"
        }
        return "₹\(String(format: "%.1f", totalDisbursedAmount / 100_000)) L"
    }

    // MARK: - Init

    public init(adminName: String = "Raj Kumar", seedMockData: Bool = false) {
        self.adminName = adminName
        
        if seedMockData {
            self.totalApplications = 1_284
            self.totalBorrowers    = 847
            self.totalEmployees    = 63
            self.totalDisbursedAmount = 284_600_000
            self.activeLoans       = 612
            self.npaRatio          = 3.2

            self.pendingCount      = 142
            self.approvedCount     = 891
            self.rejectedCount     = 187
            self.disbursedCount    = 64
            
            self.loanTypeCounts = [
                ("Home",     312, "house.fill"),
                ("Personal", 287, "person.fill"),
                ("Business", 198, "briefcase.fill"),
                ("Vehicle",  156, "car.fill"),
                ("Education",143, "graduationcap.fill"),
                ("Gold",      87, "star.fill"),
                ("Quick",     62, "bolt.fill"),
                ("Govt",      39, "building.columns.fill"),
            ]
            
            seedLoanConfigs()
            seedAuditLogs()
            self.branches = [
                AdminBranch(name: "Mumbai HQ", ifscCode: "MUM001", city: "Mumbai", state: "Maharashtra"),
                AdminBranch(name: "Delhi Central", ifscCode: "DEL002", city: "Delhi", state: "Delhi"),
                AdminBranch(name: "Bengaluru South", ifscCode: "BEN003", city: "Bengaluru", state: "Karnataka"),
                AdminBranch(name: "Hyderabad", ifscCode: "HYD004", city: "Hyderabad", state: "Telangana"),
                AdminBranch(name: "Chennai", ifscCode: "CHE005", city: "Chennai", state: "Tamil Nadu")
            ]
            self.totalBranches = self.branches.count
        }
    }

    public var isLoadingUsers = false
    
    // MARK: - Actions

    public func loadEmployees() async {
        isLoadingUsers = true
        defer { isLoadingUsers = false }
        
        do {
            // --- Employee shape from /admin/employees ---
            struct EmployeeResponse: Codable {
                let id: String
                let name: String
                let email: String
                let role: String
                let status: String
                let createdAt: Date
                let branch: String?
                let employeeCode: String?
            }
            
            // --- Borrower shape from /admin/borrowers ---
            struct BorrowerUser: Codable {
                let id: String
                let firstName: String
                let lastName: String
                let createdAt: Date
                let user: BorrowerUserInfo
                
                struct BorrowerUserInfo: Codable {
                    let email: String
                }
            }
            
            // Fetch both concurrently
            async let employeesFetch: [EmployeeResponse] = NetworkService.shared.request(path: "admin/employees")
            async let borrowersFetch: [BorrowerUser] = NetworkService.shared.request(path: "admin/borrowers")
            
            let (employees, borrowers) = try await (employeesFetch, borrowersFetch)
            
            DispatchQueue.main.async {
                // Map employees
                let employeeUsers = employees.map { emp -> AdminUser in
                    let mappedRole: AdminUserRole
                    if emp.role == "officer" { mappedRole = .officer }
                    else if emp.role == "manager" { mappedRole = .manager }
                    else if emp.role == "admin" { mappedRole = .admin }
                    else { mappedRole = .borrower }
                    
                    let mappedStatus: AdminUserStatus
                    if emp.status == "suspended" { mappedStatus = .suspended }
                    else if emp.status == "deactivated" { mappedStatus = .deactivated }
                    else { mappedStatus = .active }

                    return AdminUser(
                        id: UUID(uuidString: emp.id) ?? UUID(),
                        name: emp.name,
                        email: emp.email,
                        role: mappedRole,
                        status: mappedStatus,
                        joinedDate: emp.createdAt,
                        branch: emp.branch ?? "Head Office",
                        employeeCode: emp.employeeCode
                    )
                }
                
                // Map borrowers
                let borrowerUsers = borrowers.map { b -> AdminUser in
                    AdminUser(
                        id: UUID(uuidString: b.id) ?? UUID(),
                        name: "\(b.firstName) \(b.lastName)",
                        email: b.user.email,
                        role: .borrower,
                        status: .active,
                        joinedDate: b.createdAt,
                        branch: "Self-Registered",
                        employeeCode: nil
                    )
                }
                
                self.users = employeeUsers + borrowerUsers
            }
        } catch {
            print("Failed to load users: \(error)")
        }
    }

    public func addEmployee(name: String, email: String, role: AdminUserRole, branch: String, ifscCode: String) async {
        do {
            struct InviteBody: Codable {
                let name: String
                let email: String
                let role: String
                let branch: String
                let ifscCode: String
            }

            print("adding emp")
            
            let apiRole = role == .manager ? "manager" : "officer"
            let body = InviteBody(name: name, email: email, role: apiRole, branch: branch, ifscCode: ifscCode)
            
            struct InviteResponse: Codable {
                let id: String
                // ... we don't strictly need to parse the response if we just reload
            }
            
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "admin/employees",
                method: "POST",
                body: body
            )
            
            await loadEmployees()
            
            DispatchQueue.main.async {
                self.showToastMessage("✅ \(role.rawValue) added — invite sent to \(email)")
            }
        } catch {
            print("Failed to add employee: \(error)")
        }
    }

    public func loadBranches() async {
        isLoadingBranches = true
        defer { isLoadingBranches = false }
        
        do {
            let fetchedBranches: [AdminBranch] = try await NetworkService.shared.request(path: "admin/branches")
            DispatchQueue.main.async {
                self.branches = fetchedBranches
                self.totalBranches = fetchedBranches.count
            }
        } catch {
            print("Failed to load branches: \(error)")
        }
    }
    
    public func addBranch(name: String, ifscCode: String, city: String?, state: String?) async {
        do {
            struct AddBranchBody: Codable {
                let name: String
                let ifscCode: String
                let city: String?
                let state: String?
            }
            let body = AddBranchBody(name: name, ifscCode: ifscCode, city: city, state: state)
            
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "admin/branches",
                method: "POST",
                body: body
            )
            
            await loadBranches()
            
            DispatchQueue.main.async {
                self.showToastMessage("✅ Branch \(name) configured successfully")
            }
        } catch {
            print("Failed to add branch: \(error)")
            DispatchQueue.main.async {
                self.showToastMessage("❌ Failed to add branch: \(error.localizedDescription)")
            }
        }
    }
    
    public func deleteBranch(id: UUID) async {
        do {
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "admin/branches/\(id.uuidString.lowercased())",
                method: "DELETE"
            )
            
            await loadBranches()
            
            DispatchQueue.main.async {
                self.showToastMessage("✅ Branch deleted successfully")
            }
        } catch {
            print("Failed to delete branch: \(error)")
            DispatchQueue.main.async {
                self.showToastMessage("❌ Failed to delete branch: \(error.localizedDescription)")
            }
        }
    }

    public func addBorrower(
        firstName: String,
        middleName: String? = nil,
        lastName: String,
        email: String,
        phone: String? = nil,
        gender: String? = nil,
        dateOfBirth: String? = nil,
        educationQualification: String? = nil,
        nationality: String? = nil
    ) async {
        do {
            struct InviteBody: Codable {
                let firstName: String
                let middleName: String?
                let lastName: String
                let email: String
                let phone: String?
                let gender: String?
                let dateOfBirth: String?
                let educationQualification: String?
                let nationality: String?
            }
            let body = InviteBody(
                firstName: firstName,
                middleName: middleName,
                lastName: lastName,
                email: email,
                phone: phone,
                gender: gender,
                dateOfBirth: dateOfBirth,
                educationQualification: educationQualification,
                nationality: nationality
            )

            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "admin/borrowers",
                method: "POST",
                body: body
            )

            await loadEmployees()

            DispatchQueue.main.async {
                self.showToastMessage("✅ Borrower account created — credentials sent to \(email)")
            }
        } catch {
            print("Failed to add borrower: \(error)")
            DispatchQueue.main.async {
                self.showToastMessage("❌ Failed to create borrower: \(error.localizedDescription)")
            }
        }
    }

    public func updateUserStatus(id: UUID, status: AdminUserStatus) async {
        do {
            struct StatusBody: Codable {
                let status: String
            }
            let apiStatus = status == .active ? "active" : (status == .suspended ? "suspended" : "deactivated")
            let body = StatusBody(status: apiStatus)
            
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "admin/employees/\(id.uuidString.lowercased())/status",
                method: "PATCH",
                body: body
            )
            
            DispatchQueue.main.async {
                if let idx = self.users.firstIndex(where: { $0.id == id }) {
                    self.users[idx].status = status
                }
                self.showToastMessage("✅ User status updated to \(status.rawValue)")
            }
        } catch {
            print("Failed to update status: \(error)")
        }
    }

    public func updateLoanConfig(_ config: AdminLoanConfig) {
        if let idx = loanConfigs.firstIndex(where: { $0.id == config.id }) {
            loanConfigs[idx] = config
        }
        showToastMessage("✅ \(config.name) configuration saved")
    }

    private func showToastMessage(_ message: String) {
        toastMessage = message
        withAnimation(.spring(duration: 0.3)) { showToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            withAnimation(.spring(duration: 0.3)) { self?.showToast = false }
        }
    }

    // MARK: - Preview Helper

    public static func preview() -> AdminViewModel {
        AdminViewModel(adminName: "Raj Kumar", seedMockData: true)
    }

    // MARK: - Seeding

    private func seedUsers() {
        func past(_ d: Int) -> Date {
            Calendar.current.date(byAdding: .day, value: -d, to: Date()) ?? Date()
        }
        users = [
            // Managers
            AdminUser(id: UUID(), name: "Arjun Mehta",   email: "arjun.mehta@bank.in",   role: .manager,  status: .active,      joinedDate: past(180), branch: "Mumbai HQ",       employeeCode: "MGR-001"),
            AdminUser(id: UUID(), name: "Priya Singh",   email: "priya.singh@bank.in",    role: .manager,  status: .active,      joinedDate: past(240), branch: "Delhi Central",   employeeCode: "MGR-002"),
            AdminUser(id: UUID(), name: "Vikram Nair",   email: "vikram.nair@bank.in",    role: .manager,  status: .suspended,   joinedDate: past(300), branch: "Bengaluru South", employeeCode: "MGR-003"),
            AdminUser(id: UUID(), name: "Kavya Reddy",   email: "kavya.reddy@bank.in",    role: .manager,  status: .active,      joinedDate: past(90),  branch: "Hyderabad",       employeeCode: "MGR-004"),
            // Officers
            AdminUser(id: UUID(), name: "Neha Sharma",   email: "neha.sharma@bank.in",    role: .officer,  status: .active,      joinedDate: past(120), branch: "Mumbai HQ",       employeeCode: "LO-001"),
            AdminUser(id: UUID(), name: "Amit Patel",    email: "amit.patel@bank.in",     role: .officer,  status: .active,      joinedDate: past(150), branch: "Delhi Central",   employeeCode: "LO-002"),
            AdminUser(id: UUID(), name: "Riya Kapoor",   email: "riya.kapoor@bank.in",    role: .officer,  status: .active,      joinedDate: past(80),  branch: "Mumbai HQ",       employeeCode: "LO-003"),
            AdminUser(id: UUID(), name: "Rohan Desai",   email: "rohan.desai@bank.in",    role: .officer,  status: .deactivated, joinedDate: past(400), branch: "Pune",            employeeCode: "LO-004"),
            AdminUser(id: UUID(), name: "Sanya Iyer",    email: "sanya.iyer@bank.in",     role: .officer,  status: .active,      joinedDate: past(60),  branch: "Chennai",         employeeCode: "LO-005"),
            // Borrowers
            AdminUser(id: UUID(), name: "Rahul Sharma",  email: "rahul.sharma@email.com", role: .borrower, status: .active,      joinedDate: past(30),  branch: "Self-Registered", employeeCode: nil),
            AdminUser(id: UUID(), name: "Ananya Singh",  email: "ananya.singh@email.com", role: .borrower, status: .active,      joinedDate: past(45),  branch: "Self-Registered", employeeCode: nil),
            AdminUser(id: UUID(), name: "Rohit Verma",   email: "rohit.verma@email.com",  role: .borrower, status: .active,      joinedDate: past(20),  branch: "Self-Registered", employeeCode: nil),
            AdminUser(id: UUID(), name: "Priya Mehta",   email: "priya.mehta@email.com",  role: .borrower, status: .suspended,   joinedDate: past(60),  branch: "Self-Registered", employeeCode: nil),
            AdminUser(id: UUID(), name: "Karan Patel",   email: "karan.patel@email.com",  role: .borrower, status: .active,      joinedDate: past(10),  branch: "Self-Registered", employeeCode: nil),
            AdminUser(id: UUID(), name: "Meera Nair",    email: "meera.nair@email.com",   role: .borrower, status: .active,      joinedDate: past(25),  branch: "Self-Registered", employeeCode: nil),
        ]
    }

    private func seedLoanConfigs() {
        loanConfigs = [
            AdminLoanConfig(id: UUID(), loanType: .personal,   name: "Personal Loan",    icon: "person.fill",           iconColor: AppTheme.Colors.primary,           interestRate: 11.5, processingFee: 2.0,  penaltyRate: 3.0, minAmount: 50_000,      maxAmount: 25_00_000,   minTenureMonths: 12, maxTenureMonths: 60,  minMonthlySalary: 20_000, minCreditScore: 600, isActive: true),
            AdminLoanConfig(id: UUID(), loanType: .home,        name: "Home Loan",        icon: "house.fill",            iconColor: AppTheme.Colors.success,           interestRate: 8.5,  processingFee: 0.5,  penaltyRate: 2.0, minAmount: 5_00_000,    maxAmount: 100_00_000,  minTenureMonths: 60, maxTenureMonths: 300, minMonthlySalary: 35_000, minCreditScore: 700, isActive: true),
            AdminLoanConfig(id: UUID(), loanType: .vehicle,     name: "Vehicle Loan",     icon: "car.fill",              iconColor: AppTheme.Colors.warning,           interestRate: 9.2,  processingFee: 1.0,  penaltyRate: 2.5, minAmount: 1_00_000,    maxAmount: 50_00_000,   minTenureMonths: 12, maxTenureMonths: 84,  minMonthlySalary: 25_000, minCreditScore: 650, isActive: true),
            AdminLoanConfig(id: UUID(), loanType: .business,    name: "Business Loan",    icon: "briefcase.fill",        iconColor: AppTheme.Colors.danger,            interestRate: 12.0, processingFee: 1.5,  penaltyRate: 4.0, minAmount: 2_00_000,    maxAmount: 200_00_000,  minTenureMonths: 12, maxTenureMonths: 120, minMonthlySalary: 50_000, minCreditScore: 675, isActive: true),
            AdminLoanConfig(id: UUID(), loanType: .education,   name: "Education Loan",   icon: "graduationcap.fill",    iconColor: Color(hex: "0EA5E9"),               interestRate: 7.5,  processingFee: 0.5,  penaltyRate: 1.5, minAmount: 1_00_000,    maxAmount: 30_00_000,   minTenureMonths: 12, maxTenureMonths: 120, minMonthlySalary: 0,      minCreditScore: 550, isActive: true),
            AdminLoanConfig(id: UUID(), loanType: .gold,        name: "Gold Loan",        icon: "star.fill",             iconColor: Color(hex: "D97706"),               interestRate: 10.0, processingFee: 0.5,  penaltyRate: 2.0, minAmount: 20_000,      maxAmount: 50_00_000,   minTenureMonths: 3,  maxTenureMonths: 36,  minMonthlySalary: 10_000, minCreditScore: 500, isActive: true),
            AdminLoanConfig(id: UUID(), loanType: .insurance,   name: "Insurance Loan",   icon: "shield.fill",           iconColor: Color(hex: "8B5CF6"),               interestRate: 9.0,  processingFee: 1.0,  penaltyRate: 2.5, minAmount: 50_000,      maxAmount: 10_00_000,   minTenureMonths: 6,  maxTenureMonths: 60,  minMonthlySalary: 15_000, minCreditScore: 580, isActive: true),
            AdminLoanConfig(id: UUID(), loanType: .taxation,    name: "Taxation Loan",    icon: "doc.text.fill",         iconColor: Color(hex: "059669"),               interestRate: 8.0,  processingFee: 1.0,  penaltyRate: 2.0, minAmount: 50_000,      maxAmount: 20_00_000,   minTenureMonths: 6,  maxTenureMonths: 48,  minMonthlySalary: 30_000, minCreditScore: 620, isActive: true),
            AdminLoanConfig(id: UUID(), loanType: .quick,       name: "Quick Loan",       icon: "bolt.fill",             iconColor: Color(hex: "F59E0B"),               interestRate: 14.5, processingFee: 3.0,  penaltyRate: 5.0, minAmount: 10_000,      maxAmount: 5_00_000,    minTenureMonths: 1,  maxTenureMonths: 12,  minMonthlySalary: 15_000, minCreditScore: 550, isActive: true),
            AdminLoanConfig(id: UUID(), loanType: .government,  name: "Government Loan",  icon: "building.columns.fill", iconColor: Color(hex: "0891B2"),               interestRate: 6.5,  processingFee: 0.25, penaltyRate: 1.0, minAmount: 1_00_000,    maxAmount: 50_00_000,   minTenureMonths: 12, maxTenureMonths: 120, minMonthlySalary: 20_000, minCreditScore: 650, isActive: true),
        ]
    }

    private func seedAuditLogs() {
        func past(_ h: Int) -> Date {
            Calendar.current.date(byAdding: .hour, value: -h, to: Date()) ?? Date()
        }
        auditLogs = [
            AdminAuditEntry(id: UUID(), actorName: "Arjun Mehta",  actorRole: .manager,  action: "Approved application",        entityType: .application, entityRef: "LN-2025-0042",   timestamp: past(2),   details: "Home Loan ₹15L approved for Rahul Sharma"),
            AdminAuditEntry(id: UUID(), actorName: "Neha Sharma",  actorRole: .officer,  action: "Completed KYC verification",  entityType: .kyc,         entityRef: "Rahul Sharma",   timestamp: past(3),   details: "All 4 documents verified successfully"),
            AdminAuditEntry(id: UUID(), actorName: "Raj Kumar",    actorRole: .admin,    action: "Added Loan Officer",          entityType: .user,        entityRef: "Sanya Iyer",     timestamp: past(4),   details: "New officer assigned to Chennai branch"),
            AdminAuditEntry(id: UUID(), actorName: "Arjun Mehta",  actorRole: .manager,  action: "Rejected application",        entityType: .application, entityRef: "LN-2025-0038",   timestamp: past(5),   details: "Business Loan — high debt-to-income ratio"),
            AdminAuditEntry(id: UUID(), actorName: "Neha Sharma",  actorRole: .officer,  action: "Requested missing documents", entityType: .kyc,         entityRef: "LN-2025-0051",   timestamp: past(6),   details: "Salary slip and bank statement missing"),
            AdminAuditEntry(id: UUID(), actorName: "Raj Kumar",    actorRole: .admin,    action: "Updated loan configuration",  entityType: .loanConfig,  entityRef: "Home Loan",      timestamp: past(8),   details: "Interest rate updated from 9.0% → 8.5%"),
            AdminAuditEntry(id: UUID(), actorName: "Priya Singh",  actorRole: .manager,  action: "Approved sanction letter",    entityType: .application, entityRef: "LN-2025-0035",   timestamp: past(24),  details: "Personal Loan ₹4.2L sanctioned for Rohit Verma"),
            AdminAuditEntry(id: UUID(), actorName: "Amit Patel",   actorRole: .officer,  action: "Verified KYC document",       entityType: .kyc,         entityRef: "Ananya Singh",   timestamp: past(26),  details: "Aadhar Card verified successfully"),
            AdminAuditEntry(id: UUID(), actorName: "Raj Kumar",    actorRole: .admin,    action: "Suspended user account",      entityType: .user,        entityRef: "Vikram Nair",    timestamp: past(28),  details: "Account suspended pending HR investigation"),
            AdminAuditEntry(id: UUID(), actorName: "Meera Nair",   actorRole: .borrower, action: "Submitted loan application",  entityType: .application, entityRef: "LN-2025-0029",   timestamp: past(48),  details: "Education Loan ₹12L application submitted"),
            AdminAuditEntry(id: UUID(), actorName: "Arjun Mehta",  actorRole: .manager,  action: "Disbursed loan",              entityType: .application, entityRef: "LN-2025-0035",   timestamp: past(72),  details: "₹4.2L transferred to Rohit Verma's account"),
            AdminAuditEntry(id: UUID(), actorName: "Raj Kumar",    actorRole: .admin,    action: "Updated loan configuration",  entityType: .loanConfig,  entityRef: "Education Loan", timestamp: past(96),  details: "Interest rate updated to 7.5%"),
            AdminAuditEntry(id: UUID(), actorName: "Priya Singh",  actorRole: .manager,  action: "Approved KYC",               entityType: .kyc,         entityRef: "Karan Patel",    timestamp: past(100), details: "KYC fully reviewed and approved"),
            AdminAuditEntry(id: UUID(), actorName: "Amit Patel",   actorRole: .officer,  action: "Sent for re-verification",    entityType: .kyc,         entityRef: "Karan Patel",    timestamp: past(120), details: "PAN Card image blurry — sent for re-upload"),
            AdminAuditEntry(id: UUID(), actorName: "Rahul Sharma", actorRole: .borrower, action: "Updated profile information", entityType: .user,        entityRef: "Rahul Sharma",   timestamp: past(130), details: "Phone number and permanent address updated"),
            AdminAuditEntry(id: UUID(), actorName: "Raj Kumar",    actorRole: .admin,    action: "Added Branch Manager",        entityType: .user,        entityRef: "Kavya Reddy",    timestamp: past(144), details: "New manager assigned to Hyderabad branch"),
            AdminAuditEntry(id: UUID(), actorName: "Arjun Mehta",  actorRole: .manager,  action: "Reviewed risk assessment",    entityType: .application, entityRef: "LN-2025-0047",   timestamp: past(150), details: "Risk score 55 (medium) — forwarded to sanction"),
            AdminAuditEntry(id: UUID(), actorName: "Neha Sharma",  actorRole: .officer,  action: "Created loan application",    entityType: .application, entityRef: "LN-2025-0051",   timestamp: past(168), details: "Home Loan ₹25L initiated for Priya Mehta"),
            AdminAuditEntry(id: UUID(), actorName: "Raj Kumar",    actorRole: .admin,    action: "Deactivated account",         entityType: .user,        entityRef: "Rohan Desai",    timestamp: past(170), details: "Officer account deactivated — resigned"),
            AdminAuditEntry(id: UUID(), actorName: "Raj Kumar",    actorRole: .admin,    action: "Updated loan configuration",  entityType: .loanConfig,  entityRef: "Quick Loan",     timestamp: past(192), details: "Processing fee updated from 2.5% to 3.0%"),
            AdminAuditEntry(id: UUID(), actorName: "Priya Singh",  actorRole: .manager,  action: "Approved application",        entityType: .application, entityRef: "LN-2025-0060",   timestamp: past(200), details: "Gold Loan ₹3.5L approved for Meera Nair"),
            AdminAuditEntry(id: UUID(), actorName: "Sanya Iyer",   actorRole: .officer,  action: "Completed KYC verification",  entityType: .kyc,         entityRef: "Karan Patel",    timestamp: past(210), details: "All documents verified — forwarded to manager"),
            AdminAuditEntry(id: UUID(), actorName: "Ananya Singh", actorRole: .borrower, action: "Submitted loan application",  entityType: .application, entityRef: "LN-2025-0038",   timestamp: past(216), details: "Business Loan ₹8.5L application submitted"),
        ]
    }
}
