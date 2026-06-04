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
    /// True when this record represents a BorrowerProfile (not an employee)
    public var isBorrower: Bool
    /// The BorrowerProfile.id string — used for borrower-specific status endpoints
    public var borrowerProfileId: String?
    /// The User.id string — used for the delete endpoint
    public var userId: String?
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

/// A single document requirement entry for a loan product.
public struct AdminProductDocument: Identifiable, Codable, Equatable {
    public let id: String       // DB UUID
    public var documentType: String
    public var isMandatory: Bool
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
    public var maxDtiRatio: Double       // %
    public var isActive: Bool
    public var requiredDocuments: [AdminProductDocument] = []
}

public enum AuditEntityType: String, CaseIterable {
    case application = "application"
    case kyc         = "kyc"
    case user        = "user"
    case loanConfig  = "loan_config"
    case branch      = "branch"
    case loan        = "loan"

    var displayName: String {
        switch self {
        case .application: return "Application"
        case .kyc:         return "KYC"
        case .user:        return "User"
        case .loanConfig:  return "Loan Config"
        case .branch:      return "Branch"
        case .loan:        return "Loan"
        }
    }

    var icon: String {
        switch self {
        case .application: return "doc.text.fill"
        case .kyc:         return "checkmark.shield.fill"
        case .user:        return "person.fill"
        case .loanConfig:  return "slider.horizontal.3"
        case .branch:      return "building.2.fill"
        case .loan:        return "banknote.fill"
        }
    }

    var color: Color {
        switch self {
        case .application: return AppTheme.Colors.primary
        case .kyc:         return AppTheme.Colors.success
        case .user:        return AppTheme.Colors.warning
        case .loanConfig:  return Color(hex: "E05050")
        case .branch:      return Color(hex: "0891B2")
        case .loan:        return Color(hex: "7C3AED")
        }
    }
}

public enum AuditActorRole: String, CaseIterable {
    case admin    = "admin"
    case manager  = "manager"
    case officer  = "officer"
    case borrower = "borrower"
    case system   = "system"

    var displayName: String {
        switch self {
        case .admin:    return "Admin"
        case .manager:  return "Manager"
        case .officer:  return "Officer"
        case .borrower: return "Borrower"
        case .system:   return "System"
        }
    }

    var color: Color {
        switch self {
        case .admin:    return AppTheme.Colors.primary
        case .manager:  return Color(hex: "0891B2")
        case .officer:  return AppTheme.Colors.success
        case .borrower: return AppTheme.Colors.textSecondary
        case .system:   return Color(hex: "6B7280")
        }
    }
}

/// Matches the action enum values from the backend AuditLog model
public enum AuditActionFilter: String, CaseIterable {
    case all                     = "all"
    case userRegistered          = "user_registered"
    case kycSubmitted            = "kyc_submitted"
    case kycDocumentVerified     = "kyc_document_verified"
    case kycDocumentRejected     = "kyc_document_rejected"
    case kycApproved             = "kyc_approved"
    case kycRejected             = "kyc_rejected"
    case loanApplicationCreated  = "loan_application_created"
    case loanDocumentUploaded    = "loan_document_uploaded"
    case loanEscalated           = "loan_escalated_to_manager"
    case loanSentBackToBorrower  = "loan_sent_back_to_borrower"
    case loanSentBackToOfficer   = "loan_sent_back_to_officer"
    case loanApproved            = "loan_approved"
    case loanRejected            = "loan_rejected"
    case emiPaid                 = "emi_paid"
    case employeeInvited         = "employee_invited"
    case employeeStatusChanged   = "employee_status_changed"
    case branchCreated           = "branch_created"
    case branchUpdated           = "branch_updated"
    case branchDeleted           = "branch_deleted"
    case userSuspended          = "user_suspended"
    case userReactivated        = "user_reactivated"
    case userDeactivationRequested = "user_deactivation_requested"
    case userDeleted            = "user_deleted"
    case loanConfigUpdated      = "loan_config_updated"

    var displayName: String {
        switch self {
        case .all:                          return "All Actions"
        case .userRegistered:              return "User Registered"
        case .kycSubmitted:               return "KYC Submitted"
        case .kycDocumentVerified:        return "KYC Doc Verified"
        case .kycDocumentRejected:        return "KYC Doc Rejected"
        case .kycApproved:                return "KYC Approved"
        case .kycRejected:                return "KYC Rejected"
        case .loanApplicationCreated:     return "Loan Created"
        case .loanDocumentUploaded:       return "Document Uploaded"
        case .loanEscalated:              return "Escalated to Manager"
        case .loanSentBackToBorrower:     return "Returned to Borrower"
        case .loanSentBackToOfficer:      return "Returned to Officer"
        case .loanApproved:               return "Loan Approved"
        case .loanRejected:               return "Loan Rejected"
        case .emiPaid:                    return "EMI Paid"
        case .employeeInvited:            return "Employee Invited"
        case .employeeStatusChanged:      return "Status Changed"
        case .branchCreated:              return "Branch Created"
        case .branchUpdated:              return "Branch Updated"
        case .branchDeleted:              return "Branch Deleted"
        case .userSuspended:              return "User Suspended"
        case .userReactivated:            return "User Reactivated"
        case .userDeactivationRequested:  return "Deactivation Requested"
        case .userDeleted:                return "User Deleted"
        case .loanConfigUpdated:          return "Config Updated"
        }
    }
}

public struct AdminAuditEntry: Identifiable, Codable {
    public let id: String
    public let actorName: String
    public let actorRole: String          // raw string from server
    public let action: String             // raw string from server
    public let entityType: String         // raw string from server
    public let entityId: String?
    public let entityRef: String?
    public let details: String?
    public let ipAddress: String?
    public let createdAt: Date

    // Computed helpers for the UI
    public var actorRoleEnum: AuditActorRole { AuditActorRole(rawValue: actorRole) ?? .system }
    public var entityTypeEnum: AuditEntityType { AuditEntityType(rawValue: entityType) ?? .application }
    public var actionEnum: AuditActionFilter { AuditActionFilter(rawValue: action) ?? .all }

    /// Used by the filter sheet / chips
    public var actionDisplayName: String { actionEnum.displayName }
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
    public var isLoadingAuditLogs: Bool = false
    public var auditLogsTotal: Int = 0
    private var auditLogsOffset: Int = 0
    private let auditPageSize: Int = 50
    public var hasMoreAuditLogs: Bool = false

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

    public init(adminName: String = "Raj Kumar") {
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

    // MARK: - Load Once Flag
    /// Set to true after the first successful dashboard load.
    /// Used by the dashboard view to skip re-fetching on tab switches.
    public var hasLoadedDashboard = false
    /// True after the User Management tab's first load.
    public var hasLoadedUserManagement = false
    /// True after the Loan Config tab's first load.
    public var hasLoadedLoanConfig = false

    /// Convenience wrapper called by pull-to-refresh and the initial .task.
    public func refreshDashboard() async {
        await loadStats()
        await loadEmployees()
        await loadBranches()
        hasLoadedDashboard = true
    }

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
            let maxDtiRatio: Double
            let isActive: Bool
            let requiredDocuments: [AdminProductDocument]?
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
            // Use MainActor.run so loanConfigs is assigned before the defer block
            // sets isLoadingLoanProducts = false — preventing an empty-list flash.
            await MainActor.run {
                self.loanConfigs = products.map { p in
                    let meta = iconMap[p.loanType] ?? ("creditcard.fill", AppTheme.Colors.primary)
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
                        maxDtiRatio: p.maxDtiRatio,
                        isActive: p.isActive,
                        requiredDocuments: p.requiredDocuments ?? []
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
                let status: String?
                let createdAt: Date
                let user: BorrowerUserInfo
                
                struct BorrowerUserInfo: Codable {
                    let id: String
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
                        employeeCode: emp.employeeCode,
                        isBorrower: false,
                        borrowerProfileId: nil,
                        userId: nil
                    )
                }
                
                // Map borrowers
                let borrowerUsers = borrowers.compactMap { b -> AdminUser? in
                    // Skip fully-anonymized/deleted accounts
                    guard !b.user.email.hasSuffix("@deleted.lms") else { return nil }
                    
                    let mappedStatus: AdminUserStatus
                    switch b.status ?? "active" {
                    case "suspended":           mappedStatus = .suspended
                    case "deactivated",
                         "deactivation_pending": mappedStatus = .deactivated
                    default:                    mappedStatus = .active
                    }
                    
                    return AdminUser(
                        id: UUID(uuidString: b.id) ?? UUID(),
                        name: "\(b.firstName) \(b.lastName)",
                        email: b.user.email,
                        role: .borrower,
                        status: mappedStatus,
                        joinedDate: b.createdAt,
                        branch: "Self-Registered",
                        employeeCode: nil,
                        isBorrower: true,
                        borrowerProfileId: b.id,
                        userId: b.user.id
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
        guard let user = users.first(where: { $0.id == id }) else { return }
        do {
            struct StatusBody: Codable {
                let status: String
            }
            let apiStatus = status == .active ? "active" : (status == .suspended ? "suspended" : "deactivated")
            let body = StatusBody(status: apiStatus)
            
            // Route to the correct endpoint based on whether the user is a borrower or employee
            let path: String
            if user.isBorrower, let profileId = user.borrowerProfileId {
                path = "admin/borrowers/\(profileId)/status"
            } else {
                path = "admin/employees/\(id.uuidString.lowercased())/status"
            }

            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: path,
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
            DispatchQueue.main.async {
                self.showToastMessage("❌ Failed to update status: \(error.localizedDescription)")
            }
        }
    }

    /// Permanently anonymizes a user account (removes PII, retains loan records).
    public func deleteUser(id: UUID) async {
        guard let user = users.first(where: { $0.id == id }) else { return }
        // Prefer userId (for borrowers with a separate userId). For employees, use the employee id mapped to user
        let userIdString = user.userId ?? id.uuidString.lowercased()
        do {
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "admin/users/\(userIdString)",
                method: "DELETE"
            )
            DispatchQueue.main.async {
                self.users.removeAll { $0.id == id }
                self.showToastMessage("✅ Account permanently deleted")
            }
        } catch {
            print("Failed to delete user: \(error)")
            DispatchQueue.main.async {
                self.showToastMessage("❌ Delete failed: \(error.localizedDescription)")
            }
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
                    let maxDtiRatio: Double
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
                    maxDtiRatio: config.maxDtiRatio,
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

    // MARK: - Document Checklist

    /// Adds a new required document to a loan product. Updates the local list
    /// optimistically so the UI is instant, then persists to the server.
    public func addProductDocument(to config: AdminLoanConfig, documentType: String, isMandatory: Bool) {
        struct AddBody: Codable {
            let documentType: String
            let isMandatory: Bool
        }
        Task {
            do {
                let doc: AdminProductDocument = try await NetworkService.shared.request(
                    path: "admin/loan-products/\(config.serverId)/documents",
                    method: "POST",
                    body: AddBody(documentType: documentType, isMandatory: isMandatory)
                )
                await MainActor.run {
                    if let idx = loanConfigs.firstIndex(where: { $0.id == config.id }) {
                        loanConfigs[idx].requiredDocuments.append(doc)
                    }
                    showToastMessage("✅ '\(documentType)' added")
                }
            } catch {
                await MainActor.run {
                    showToastMessage("❌ Failed to add document: \(error.localizedDescription)")
                }
            }
        }
    }

    /// Removes a required document from a loan product. Updates local state
    /// optimistically and then calls the server to persist.
    public func deleteProductDocument(docId: String, from config: AdminLoanConfig) {
        // Optimistic removal
        if let configIdx = loanConfigs.firstIndex(where: { $0.id == config.id }) {
            loanConfigs[configIdx].requiredDocuments.removeAll { $0.id == docId }
        }
        Task {
            do {
                let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                    path: "admin/loan-products/\(config.serverId)/documents/\(docId)",
                    method: "DELETE"
                )
                await MainActor.run {
                    showToastMessage("✅ Document removed")
                }
            } catch {
                // Reload to restore server truth
                await loadLoanProducts()
                await MainActor.run {
                    showToastMessage("❌ Remove failed — reverted")
                }
            }
        }
    }

    // MARK: - Audit Log Loading

    /// Struct of active filter state — passed in from the view
    public struct AuditFilters {
        public var entityType: AuditEntityType? = nil
        public var actorRole: AuditActorRole?   = nil
        public var action: AuditActionFilter?   = nil
        public var dateFilter: AuditDateFilter  = .allTime
        public var search: String               = ""

        public init() {}

        /// Build query-string path component
        func queryString(limit: Int, offset: Int) -> String {
            var parts = ["limit=\(limit)", "offset=\(offset)"]
            if let et = entityType { parts.append("entityType=\(et.rawValue)") }
            if let r  = actorRole  { parts.append("actorRole=\(r.rawValue)") }
            if let a  = action, a != .all { parts.append("action=\(a.rawValue)") }
            if let startDate = dateFilter.startDate() {
                let iso = ISO8601DateFormatter()
                parts.append("from=\(iso.string(from: startDate))")
            }
            if !search.isEmpty, let encoded = search.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
                parts.append("search=\(encoded)")
            }
            return parts.joined(separator: "&")
        }
    }

    struct AuditLogsResponse: Codable {
        let logs: [AdminAuditEntry]
        let total: Int
        let hasMore: Bool
    }

    /// Resets and loads first page. Call when filters change or on initial load.
    public func loadAuditLogs(filters: AuditFilters) async {
        isLoadingAuditLogs = true
        auditLogsOffset = 0
        defer { isLoadingAuditLogs = false }

        let path = "admin/audit-logs?\(filters.queryString(limit: auditPageSize, offset: 0))"
        do {
            let response: AuditLogsResponse = try await NetworkService.shared.request(path: path)
            DispatchQueue.main.async {
                self.auditLogs = response.logs
                self.auditLogsTotal = response.total
                self.hasMoreAuditLogs = response.hasMore
                self.auditLogsOffset = self.auditPageSize
            }
        } catch {
            print("Failed to load audit logs: \(error)")
        }
    }

    /// Appends the next page. Call from the Load More button.
    public func loadMoreAuditLogs(filters: AuditFilters) async {
        guard !isLoadingAuditLogs, hasMoreAuditLogs else { return }
        isLoadingAuditLogs = true
        defer { isLoadingAuditLogs = false }

        let path = "admin/audit-logs?\(filters.queryString(limit: auditPageSize, offset: auditLogsOffset))"
        do {
            let response: AuditLogsResponse = try await NetworkService.shared.request(path: path)
            DispatchQueue.main.async {
                self.auditLogs.append(contentsOf: response.logs)
                self.auditLogsTotal = response.total
                self.hasMoreAuditLogs = response.hasMore
                self.auditLogsOffset += self.auditPageSize
            }
        } catch {
            print("Failed to load more audit logs: \(error)")
        }
    }

    /// Fetches CSV data from the export endpoint using current filters and a specific limit.
    /// Returns the local URL where the CSV is temporarily saved.
    public func exportAuditLogsCSV(filters: AuditFilters, limit: Int) async throws -> URL {
        let path = "admin/audit-logs/export?\(filters.queryString(limit: limit, offset: 0))"
        let urlString = NetworkService.shared.baseURL.absoluteString.hasSuffix("/") ? 
            NetworkService.shared.baseURL.absoluteString + path : 
            NetworkService.shared.baseURL.absoluteString + "/" + path
            
        guard let url = URL(string: urlString) else {
            throw NetworkService.NetworkError.invalidURL
        }
        
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "GET"
        if let token = TokenManager.shared.accessToken {
            urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        let (data, response) = try await URLSession.shared.data(for: urlRequest)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw NetworkService.NetworkError.invalidURL
        }
        
        let tempDir = FileManager.default.temporaryDirectory
        let fileURL = tempDir.appendingPathComponent("audit_logs_export_\(Date().timeIntervalSince1970).csv")
        try data.write(to: fileURL)
        
        return fileURL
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
        AdminViewModel(adminName: "Raj Kumar")
    }


}
