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
                        withAnimation(.easeInOut(duration: 0.4)) {
                            // Populate a mock admin employee session in dataStore
                            let mockEmployee = BankEmployee(
                                userId: UUID(),
                                employeeCode: "EMP001",
                                firstName: "System",
                                lastName: "Admin",
                                email: "admin@bank.com",
                                phoneNumber: "1234567890",
                                branchName: "Head Office",
                                branchId: "BR001",
                                region: "National",
                                role: .admin
                            )
                            dataStore.createSession(employee: mockEmployee)
                        }
                    })
                    .transition(.opacity.combined(with: .scale(scale: 1.05)))
                }
            }
            .animation(.easeInOut(duration: 0.4), value: dataStore.isSessionValid())
        }
    }
}
