//
//  lms_adminApp.swift
//  lms-admin
//
//  Created by Kartik Kaushik on 19/05/26.
//

import SwiftUI

@main
struct lms_adminApp: App {
    @State private var dataStore = BankDataStore()
    
    var body: some Scene {
        WindowGroup {
            Group {
                if dataStore.isSessionValid() {
                    ContentView(dataStore: dataStore)
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                } else {
                    AdminSignInSignUpPage(onSignInSuccess: {
                        Task {
                            await restoreSession()
                        }
                    })
                    .transition(.opacity.combined(with: .scale(scale: 1.05)))
                }
            }
            .animation(.easeInOut(duration: 0.4), value: dataStore.isSessionValid())
            .task {
                await restoreSession()
            }
        }
    }
    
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
            
            let nameParts = profileData.name.components(separatedBy: " ")
            let firstName = nameParts.first ?? profileData.name
            let lastName = nameParts.dropFirst().joined(separator: " ")
            let finalLastName = lastName.isEmpty ? "Employee" : lastName
            
            let employeeRole: EmployeeRole
            switch profileData.role.lowercased() {
            case "manager":
                employeeRole = .manager
            case "admin":
                employeeRole = .admin
            default:
                employeeRole = .officer
            }
            
            let employee = BankEmployee(
                userId: userUUID,
                employeeCode: "EMP-\(profileData.id.prefix(6).uppercased())",
                firstName: firstName,
                lastName: finalLastName,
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
