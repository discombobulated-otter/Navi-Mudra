//
//  lms_adminApp.swift
//  lms-admin
//
//  Created by Kartik Kaushik on 19/05/26.
//

import SwiftUI

@main
struct lms_adminApp: App {
    @State private var dataStore     = BankDataStore()
    @State private var authViewModel = AdminAuthViewModel()
    
    var body: some Scene {
        WindowGroup {
            Group {
                if dataStore.isSessionValid(), let session = dataStore.currentSession {
                    roleBasedRootView(for: session.employee)
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                } else {
                    AdminSignInSignUpPage(
                        viewModel: authViewModel,
                        onSignInSuccess: {
                            Task { await handleSignInSuccess() }
                        }
                    )
                    .transition(.opacity.combined(with: .scale(scale: 1.05)))
                }
            }
            .animation(.easeInOut(duration: 0.4), value: dataStore.isSessionValid())
            .environment(dataStore)
            .task {
                // On cold launch, try to restore a real token-based session.
                // Skip if we only have a dummy token (those don't survive restarts).
                let token = TokenManager.shared.accessToken ?? ""
                if !token.hasPrefix("dummy-") {
                    await restoreSession()
                }
            }
        }
    }
    
    // MARK: - Sign-In Success Handler
    
    private func handleSignInSuccess() async {
        // If this was a dummy login, create the BankEmployee locally.
        if let role = authViewModel.dummyRole, let user = authViewModel.loggedInUser {
            let nameParts   = user.name.components(separatedBy: " ")
            let firstName   = nameParts.first ?? user.name
            let lastName    = nameParts.dropFirst().joined(separator: " ")
            let finalLast   = lastName.isEmpty ? "Demo" : lastName
            
            let employeeRole: EmployeeRole
            switch role.lowercased() {
            case "manager": employeeRole = .manager
            case "admin":   employeeRole = .admin
            default:        employeeRole = .officer
            }
            
            let employee = BankEmployee(
                userId: UUID(),
                employeeCode: "DEMO-\(role.uppercased())-001",
                firstName: firstName,
                lastName: finalLast,
                email: user.email,
                phoneNumber: "+91 98765 43210",
                branchName: "Mumbai HQ",
                branchId: "BR001",
                region: "West",
                role: employeeRole
            )
            if employeeRole == .manager {
                ManagerViewModel.seedMockData(for: employee, in: dataStore)
            } else if employeeRole == .officer {
                LoanOfficerViewModel.seedMockData(for: employee, in: dataStore)
            }
            withAnimation(.easeInOut(duration: 0.4)) {
                dataStore.createSession(employee: employee)
            }
        } else {
            // Real login — fetch profile from backend as usual.
            await restoreSession()
        }
    }
    
    // MARK: - Role-Based Routing
    
    @ViewBuilder
    private func roleBasedRootView(for employee: BankEmployee) -> some View {
        switch employee.role {
        case .officer:
            LoanOfficerTabView(officer: employee)
        case .manager:
            ManagerTabView(viewModel: ManagerViewModel(manager: employee, dataStore: dataStore))
        case .admin:
            AdminTabView(dataStore: dataStore)
        }
    }
    
    // MARK: - Session Restore (real backend)
    
    private func restoreSession() async {
        guard TokenManager.shared.hasTokens else { return }
        do {
            struct ProfileResponse: Codable {
                let userId: String
                let id: String
                let email: String
                let name: String
                let role: String
            }
            
            let profileData: ProfileResponse = try await NetworkService.shared.request(path: "auth/me")
            
            guard let userUUID = UUID(uuidString: profileData.userId) else { return }
            
            let nameParts  = profileData.name.components(separatedBy: " ")
            let firstName  = nameParts.first ?? profileData.name
            let lastName   = nameParts.dropFirst().joined(separator: " ")
            let finalLast  = lastName.isEmpty ? "Employee" : lastName
            
            let employeeRole: EmployeeRole
            switch profileData.role.lowercased() {
            case "manager": employeeRole = .manager
            case "admin":   employeeRole = .admin
            default:        employeeRole = .officer
            }
            
            let employee = BankEmployee(
                userId: userUUID,
                employeeCode: "EMP-\(profileData.id.prefix(6).uppercased())",
                firstName: firstName,
                lastName: finalLast,
                email: profileData.email,
                phoneNumber: "1234567890",
                branchName: "Head Office",
                branchId: "BR001",
                region: "National",
                role: employeeRole
            )
            
            withAnimation(.easeInOut(duration: 0.4)) {
                dataStore.createSession(employee: employee)
            }
        } catch {
            print("Session restore failed: \(error)")
            TokenManager.shared.clearTokens()
        }
    }
}
