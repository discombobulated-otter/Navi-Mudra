//
//  lmsApp.swift
//  lms
//
//  Created by Kartik Kaushik on 19/05/26.
//

import SwiftUI

import UserNotifications

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        
        UNUserNotificationCenter.current().delegate = self
        
        // Request authorization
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
        print("Device Token: \(token)")
        
        // Send to backend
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
                print("Device token registered with backend successfully.")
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
struct lmsApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    @State private var dataStore = BorrowerDataStore()
    @State private var viewModel: BorrowerViewModel
    @State private var showPostSignUpKYC = false

    init() {
        let store = BorrowerDataStore()
        let userId = UUID()
        var profile = store.createBorrowerProfile(userId: userId, firstName: "Arjun", lastName: "Mehta")
        profile.email = "arjun.mehta@email.com"
        profile.phone = "+91 98765 43210"
        profile.gender = "Male"
        profile.dateOfBirth = Calendar.current.date(byAdding: .year, value: -28, to: Date())
        profile.nationality = "Indian"
        profile.educationQualification = "B.Tech"
        try? store.updateBorrowerProfile(profile)
        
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
        
        if UserDefaults.standard.bool(forKey: "isBiometricEnabled") {
            let success = await BiometricAuthManager.shared.authenticateUser(reason: "Unlock Navi Mudra")
            if !success {
                // If biometric fails, clear tokens so they have to manually log in
                TokenManager.shared.clearTokens()
                return
            }
        }
        
        // Mock Session Interceptor
        if TokenManager.shared.accessToken == "demo_access_token" {
            let userUUID = UUID()
            var profile: BorrowerProfile
            if let existing = dataStore.borrowers.first {
                profile = existing
            } else {
                profile = dataStore.createBorrowerProfile(userId: userUUID, firstName: "Demo", lastName: "Borrower")
            }
            
            // Connect with signup details if available
            if let signUpEmail = AuthViewModel.MockSignUpData.email {
                profile.firstName = AuthViewModel.MockSignUpData.firstName ?? profile.firstName
                profile.lastName = AuthViewModel.MockSignUpData.lastName ?? profile.lastName
                profile.email = signUpEmail
                profile.phone = AuthViewModel.MockSignUpData.phone
                profile.gender = AuthViewModel.MockSignUpData.gender
                profile.dateOfBirth = AuthViewModel.MockSignUpData.dateOfBirth
                profile.educationQualification = AuthViewModel.MockSignUpData.educationQualification
                profile.nationality = AuthViewModel.MockSignUpData.nationality
                
                try? dataStore.updateBorrowerProfile(profile)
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
                var profile: BorrowerProfile
                var fetchedKyc: KYCProfile? = nil
                
                do {
                    let dbProfile: BorrowerProfile = try await NetworkService.shared.request(path: "kyc/profile")
                    profile = dbProfile
                    fetchedKyc = dbProfile.kycProfile
                    
                    // Update local dataStore
                    if let index = dataStore.borrowers.firstIndex(where: { $0.userId == userUUID }) {
                        dataStore.borrowers[index] = dbProfile
                    } else {
                        dataStore.borrowers.append(dbProfile)
                    }
                    if let kyc = dbProfile.kycProfile {
                        if let kIndex = dataStore.kycProfiles.firstIndex(where: { $0.id == kyc.id }) {
                            dataStore.kycProfiles[kIndex] = kyc
                        } else {
                            dataStore.kycProfiles.append(kyc)
                        }
                    }
                } catch {
                    print("Failed to fetch full profile from DB: \(error)")
                    if let existing = dataStore.borrowers.first(where: { $0.userId == userUUID }) {
                        profile = existing
                    } else {
                        let nameParts = profileData.name.components(separatedBy: " ")
                        let firstName = nameParts.first ?? profileData.name
                        let lastName = nameParts.dropFirst().joined(separator: " ")
                        let finalLastName = lastName.isEmpty ? "Borrower" : lastName
                        profile = dataStore.createBorrowerProfile(userId: userUUID, firstName: firstName, lastName: finalLastName)
                    }
                }
                
                let vm = BorrowerViewModel(borrower: profile, dataStore: dataStore)
                if let kyc = fetchedKyc {
                    vm.session.kycProfile = kyc
                }
                await vm.fetchLoanProducts()
                await vm.fetchProducts()
                await vm.fetchApplications()
                await vm.fetchActiveLoans()
                await vm.fetchSanctionLetters()
                await vm.fetchNotifications()
                withAnimation(.easeInOut(duration: 0.4)) {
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
