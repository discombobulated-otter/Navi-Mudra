//
//  lms_adminApp.swift
//  lms-admin
//
//  Created by Kartik Kaushik on 19/05/26.
//

import SwiftUI

import UserNotifications

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        
        UNUserNotificationCenter.current().delegate = self
        
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            print("Push notification authorization granted: \(granted)")
            if granted {
                DispatchQueue.main.async {
                    application.registerForRemoteNotifications()
                }
            }
        }
        
        return true
    }
    
    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        print("Admin Device Token: \(token)")
        
        Task {
            do {
                struct TokenBody: Codable { let token: String }
                let body = TokenBody(token: token)
                let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                    path: "notifications/device-token",
                    method: "POST",
                    body: body,
                    requiresAuth: true
                )
            } catch {
                print("Failed to register device token: \(error)")
            }
        }
    }
    
    func application(_ application: UIApplication,
                     didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("Failed to register for remote notifications: \(error)")
    }
}

@main
struct lms_adminApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @State private var dataStore     = BankDataStore()
    @State private var authViewModel = AdminAuthViewModel()
    
    var body: some Scene {
        WindowGroup {
            Group {
                if dataStore.isSessionValid(), let session = dataStore.currentSession {
                    roleBasedRootView(for: session.employee)
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                } else if authViewModel.isAuthenticated && authViewModel.mustChangePassword {
                    ChangePasswordView(authViewModel: authViewModel, onSuccess: {
                        Task { await handleSignInSuccess() }
                    })
                    .transition(.opacity.combined(with: .scale(scale: 1.05)))
                } else {
                    AdminSignInSignUpPage(
                        viewModel: authViewModel,
                        onSignInSuccess: {
                            Task {
                                if !authViewModel.mustChangePassword {
                                    await handleSignInSuccess()
                                }
                            }
                        }
                    )
                    .transition(.opacity.combined(with: .scale(scale: 1.05)))
                }
            }
            .animation(.easeInOut(duration: 0.4), value: dataStore.isSessionValid())
            .environment(dataStore)
            .task {
                await restoreSession()
            }
        }
    }
    
    // MARK: - Sign-In Success Handler
    
    private func handleSignInSuccess() async {
        // Real login — fetch profile from backend as usual.
        await restoreSession()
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
                let id: String
                let userId: String
                let email: String
                let name: String
                let role: String
                let employeeCode: String?
                let branchName: String?
                let branchId: String?
                let region: String?
                let phone: String?
            }
            
            let profileData: ProfileResponse = try await NetworkService.shared.request(path: "auth/me")
            
            guard let userUUID = UUID(uuidString: profileData.userId) else { return }
            
            let nameParts  = profileData.name.components(separatedBy: " ")
            let firstName  = nameParts.first ?? profileData.name
            let finalLast  = nameParts.dropFirst().joined(separator: " ")
            
            let employeeRole: EmployeeRole
            switch profileData.role.lowercased() {
            case "manager": employeeRole = .manager
            case "admin":   employeeRole = .admin
            default:        employeeRole = .officer
            }
            
            let employee = BankEmployee(
                userId: userUUID,
                employeeCode: profileData.employeeCode ?? "EMP-\(profileData.id.prefix(6).uppercased())",
                firstName: firstName,
                lastName: finalLast,
                email: profileData.email,
                phoneNumber: profileData.phone ?? "N/A",
                branchName: profileData.branchName ?? "Head Office",
                branchId: profileData.branchId ?? "BR001",
                region: profileData.region ?? "National",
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
