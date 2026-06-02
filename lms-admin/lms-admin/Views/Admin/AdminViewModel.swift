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
    public var serverId: String          // real DB UUID string for PATCH
    public var loanType: LoanType
    public var name: String
    public var icon: String
    public var iconColor: Color
    public var interestRate: Double      // annual %
    public var processingFee: Double     // ₹ flat fee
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
    public var totalDisbursedAmount: Double = 0.0
    public var activeLoans: Int          = 0
    public var npaRatio: Double          = 0.0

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

    // MARK: - Loading states
    public var isLoadingLoanProducts = false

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
        self.loanTypeCounts = [
            ("Home",     0, "house.fill"),
            ("Personal", 0, "person.fill"),
            ("Business", 0, "briefcase.fill"),
            ("Vehicle",  0, "car.fill"),
            ("Education",0, "graduationcap.fill"),
            ("Gold",      0, "star.fill"),
            ("Quick",     0, "bolt.fill"),
            ("Govt",      0, "building.columns.fill"),
        ]
    }

    public var isLoadingUsers = false
    
    // MARK: - Actions

    /// Loads bank-wide aggregate stats from /admin/stats
    public func loadStats() async {
        struct StatsLoanType: Codable {
            let loanType: String
            let count: Int
        }
        struct StatsResponse: Codable {
            let totalApplications: Int
            let totalBorrowers: Int
            let totalEmployees: Int
            let totalBranches: Int
            let totalDisbursedAmount: Double
            let activeLoans: Int
            let npaRatio: Double
            let pendingCount: Int
            let approvedCount: Int
            let rejectedCount: Int
            let disbursedCount: Int
            let loanTypeCounts: [StatsLoanType]
        }

        do {
            let stats: StatsResponse = try await NetworkService.shared.request(path: "admin/stats")
            DispatchQueue.main.async {
                self.totalApplications    = stats.totalApplications
                self.totalBorrowers       = stats.totalBorrowers
                self.totalEmployees       = stats.totalEmployees
                self.totalBranches        = stats.totalBranches
                self.totalDisbursedAmount = stats.totalDisbursedAmount
                self.activeLoans          = stats.activeLoans
                self.npaRatio             = stats.npaRatio
                self.pendingCount         = stats.pendingCount
                self.approvedCount        = stats.approvedCount
                self.rejectedCount        = stats.rejectedCount
                self.disbursedCount       = stats.disbursedCount

                // Rebuild loanTypeCounts preserving icons
                let iconMap: [String: (name: String, icon: String)] = [
                    "home":       ("Home",      "house.fill"),
                    "personal":   ("Personal",  "person.fill"),
                    "business":   ("Business",  "briefcase.fill"),
                    "vehicle":    ("Vehicle",   "car.fill"),
                    "education":  ("Education", "graduationcap.fill"),
                    "gold":       ("Gold",       "star.fill"),
                    "quick":      ("Quick",      "bolt.fill"),
                    "government": ("Govt",       "building.columns.fill"),
                    "insurance":  ("Insurance",  "shield.fill"),
                    "taxation":   ("Tax",        "doc.plaintext.fill"),
                ]
                self.loanTypeCounts = stats.loanTypeCounts.compactMap { item in
                    guard let meta = iconMap[item.loanType] else { return nil }
                    return (name: meta.name, count: item.count, icon: meta.icon)
                }
            }
        } catch {
            print("Failed to load stats: \(error)")
        }
    }

    /// Loads all loan products from /admin/loan-products and maps them to AdminLoanConfig
    public func loadLoanProducts() async {
        isLoadingLoanProducts = true
        defer { isLoadingLoanProducts = false }

        struct ProductResponse: Codable {
            let id: String
            let name: String
            let loanType: String
            let interestRate: Double
            let processingFee: Double
            let penaltyRate: Double
            let minimumAmount: Double
            let maximumAmount: Double
            let minimumTenure: Int
            let maximumTenure: Int
            let minimumSalary: Double
            let minimumCreditScore: Int
            let isActive: Bool
        }

        do {
            let products: [ProductResponse] = try await NetworkService.shared.request(path: "admin/loan-products")
            let iconMap: [String: (icon: String, color: Color)] = [
                "home":       ("house.fill",              Color(hex: "0891B2")),
                "personal":   ("person.fill",             AppTheme.Colors.primary),
                "business":   ("briefcase.fill",          Color(hex: "7C3AED")),
                "vehicle":    ("car.fill",                AppTheme.Colors.warning),
                "education":  ("graduationcap.fill",      AppTheme.Colors.success),
                "gold":       ("star.fill",               Color(hex: "D97706")),
                "insurance":  ("shield.fill",             Color(hex: "059669")),
                "taxation":   ("doc.plaintext.fill",      Color(hex: "6B7280")),
                "quick":      ("bolt.fill",               Color(hex: "DC2626")),
                "government": ("building.columns.fill",   Color(hex: "1D4ED8")),
            ]
            DispatchQueue.main.async {
                self.loanConfigs = products.map { p in
                    let meta = iconMap[p.loanType] ?? ("creditcard.fill", AppTheme.Colors.primary)
                    // Map loanType string to LoanType enum
                    let loanTypeEnum = LoanType(rawValue: p.loanType) ?? .personal
                    return AdminLoanConfig(
                        id: UUID(),
                        serverId: p.id,
                        loanType: loanTypeEnum,
                        name: p.name,
                        icon: meta.icon,
                        iconColor: meta.color,
                        interestRate: p.interestRate,
                        processingFee: p.processingFee,
                        penaltyRate: p.penaltyRate,
                        minAmount: p.minimumAmount,
                        maxAmount: p.maximumAmount,
                        minTenureMonths: p.minimumTenure,
                        maxTenureMonths: p.maximumTenure,
                        minMonthlySalary: p.minimumSalary,
                        minCreditScore: p.minimumCreditScore,
                        isActive: p.isActive
                    )
                }
            }
        } catch {
            print("Failed to load loan products: \(error)")
        }
    }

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
                self.totalBorrowers = borrowerUsers.count
                self.totalEmployees = employeeUsers.count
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
        // Optimistic local update
        if let idx = loanConfigs.firstIndex(where: { $0.id == config.id }) {
            loanConfigs[idx] = config
        }
        // Persist to server
        Task {
            do {
                struct UpdateBody: Codable {
                    let interestRate: Double
                    let processingFee: Double
                    let penaltyRate: Double
                    let minimumAmount: Double
                    let maximumAmount: Double
                    let minimumTenure: Int
                    let maximumTenure: Int
                    let minimumSalary: Double
                    let minimumCreditScore: Int
                    let isActive: Bool
                }
                let body = UpdateBody(
                    interestRate: config.interestRate,
                    processingFee: config.processingFee,
                    penaltyRate: config.penaltyRate,
                    minimumAmount: config.minAmount,
                    maximumAmount: config.maxAmount,
                    minimumTenure: config.minTenureMonths,
                    maximumTenure: config.maxTenureMonths,
                    minimumSalary: config.minMonthlySalary,
                    minimumCreditScore: config.minCreditScore,
                    isActive: config.isActive
                )
                let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                    path: "admin/loan-products/\(config.serverId)",
                    method: "PATCH",
                    body: body
                )
                DispatchQueue.main.async {
                    self.showToastMessage("✅ \(config.name) configuration saved")
                }
            } catch {
                print("Failed to update loan product: \(error)")
                // Reload to restore server truth on failure
                await self.loadLoanProducts()
                DispatchQueue.main.async {
                    self.showToastMessage("❌ Failed to save — changes reverted")
                }
            }
        }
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


}
