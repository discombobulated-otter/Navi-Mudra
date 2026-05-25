//
//  lmsApp.swift
//  lms
//
//  Created by Kartik Kaushik on 19/05/26.
//

import SwiftUI

@main
struct lmsApp: App {

    @State private var dataStore = BorrowerDataStore()
    @State private var viewModel: BorrowerViewModel
    @State private var showPostSignUpKYC = false

    init() {
        let store = BorrowerDataStore()
        let userId = UUID()
        let profile = store.createBorrowerProfile(userId: userId, firstName: "Arjun", lastName: "Mehta")
        self._dataStore = State(wrappedValue: store)
        let vm = BorrowerViewModel(borrower: profile, dataStore: store)
        vm.session.isLoggedIn = false
        self._viewModel = State(wrappedValue: vm)
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if viewModel.session.isLoggedIn {
                    ContentView(viewModel: viewModel)
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                } else {
                    SignInSignUpPage(onSignInSuccess: { shouldShowKYC in
                        Task {
                            await restoreSession()
                            if shouldShowKYC {
                                showPostSignUpKYC = true
                            }
                        }
                    })
                    .transition(.opacity.combined(with: .scale(scale: 1.05)))
                }
            }
            .animation(.easeInOut(duration: 0.4), value: viewModel.session.isLoggedIn)
            .task {
                await restoreSession()
            }
            .fullScreenCover(isPresented: $showPostSignUpKYC) {
                NavigationStack {
                    KYCFormView(
                        viewModel: viewModel,
                        showsSkipButton: true,
                        onSkip: {
                            showPostSignUpKYC = false
                        },
                        onFinish: {
                            showPostSignUpKYC = false
                        }
                    )
                }
            }
        }
    }
    
    private func restoreSession() async {
        guard TokenManager.shared.hasTokens else { return }
        
        // Mock Session Interceptor
        if TokenManager.shared.accessToken == "demo_access_token" {
            let userUUID = UUID()
            let profile: BorrowerProfile
            if let existing = dataStore.borrowers.first {
                profile = existing
            } else {
                profile = dataStore.createBorrowerProfile(userId: userUUID, firstName: "Demo", lastName: "Borrower")
            }
            
            withAnimation(.easeInOut(duration: 0.4)) {
                let vm = BorrowerViewModel(borrower: profile, dataStore: dataStore)
                vm.session.isLoggedIn = true
                viewModel = vm
            }
            return
        }
        
        do {
            struct ProfileResponse: Codable {
                let userId: String
                let id: String
                let email: String
                let name: String
                let role: String
            }
            
            let profileData: ProfileResponse = try await NetworkService.shared.request(path: "auth/me")
            
            if let userUUID = UUID(uuidString: profileData.userId) {
                let profile: BorrowerProfile
                if let existing = dataStore.borrowers.first(where: { $0.userId == userUUID }) {
                    profile = existing
                } else {
                    let nameParts = profileData.name.components(separatedBy: " ")
                    let firstName = nameParts.first ?? profileData.name
                    let lastName = nameParts.dropFirst().joined(separator: " ")
                    let finalLastName = lastName.isEmpty ? "Borrower" : lastName
                    profile = dataStore.createBorrowerProfile(userId: userUUID, firstName: firstName, lastName: finalLastName)
                }
                
                withAnimation(.easeInOut(duration: 0.4)) {
                    let vm = BorrowerViewModel(borrower: profile, dataStore: dataStore)
                    vm.session.isLoggedIn = true
                    viewModel = vm
                }
            }
        } catch {
            print("Session restore failed: \(error)")
            TokenManager.shared.clearTokens()
        }
    }
}
