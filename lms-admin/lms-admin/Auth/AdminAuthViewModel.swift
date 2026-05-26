//
//  AdminAuthViewModel.swift
//  lms-admin
//

import Foundation
import Observation

@Observable
public final class AdminAuthViewModel {
    // MARK: - API Response Structures
    public struct UserResponse: Codable {
        public let id: String
        public let email: String
        public let name: String
        public let role: String
        public let image: String?
    }
    
    public struct TokensResponse: Codable {
        public let accessToken: String
        public let refreshToken: String
    }
    
    public struct LoginData: Codable {
        public let user: UserResponse
        public let tokens: TokensResponse
    }

    // MARK: - State Properties
    public var isLoading: Bool = false
    public var errorMessage: String? = nil
    public var isAuthenticated: Bool = false
    public var otpSent: Bool = false
    public var otpVerified: Bool = false
    
    public var loggedInUser: UserResponse? = nil
    
    /// Set when a dummy login bypasses the real network call.
    /// The app uses this to skip `auth/me` and create the session directly.
    public var dummyRole: String? = nil
    
    // MARK: - Dummy Credentials
    // These accounts always work offline — no backend needed.
    public static let dummyOfficerEmail    = "officer@lms.demo"
    public static let dummyOfficerPassword = "officer123"
    public static let dummyManagerEmail    = "manager@lms.demo"
    public static let dummyManagerPassword = "manager123"
    public static let dummyAdminEmail      = "admin@lms.demo"
    public static let dummyAdminPassword   = "admin123"
    
    // MARK: - Initializer
    public init() {}
    
    // MARK: - Auth Actions
    
    /// Sign in. If dummy credentials are provided, skips the backend entirely.
    public func signIn(email: String, password: String) async -> Bool {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard validateEmail(trimmedEmail) else {
            errorMessage = "Please enter a valid email address."
            return false
        }
        
        guard password.count >= 6 else {
            errorMessage = "Password must be at least 6 characters long."
            return false
        }
        
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        // --- DUMMY CREDENTIAL FAST PATH ---
        let lowercasedEmail = trimmedEmail.lowercased()
        let normalizedPassword = password.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        
        if lowercasedEmail == Self.dummyOfficerEmail.lowercased() && normalizedPassword == Self.dummyOfficerPassword.lowercased() {
            dummyRole = "officer"
            loggedInUser = UserResponse(
                id: "DUMMY-OFFICER-001",
                email: trimmedEmail,
                name: "Neha Sharma",
                role: "officer",
                image: nil
            )
            TokenManager.shared.accessToken  = "dummy-officer-token"
            TokenManager.shared.refreshToken = "dummy-officer-refresh"
            isAuthenticated = true
            return true
        }
        
        if lowercasedEmail == Self.dummyManagerEmail.lowercased() && normalizedPassword == Self.dummyManagerPassword.lowercased() {
            dummyRole = "manager"
            loggedInUser = UserResponse(
                id: "DUMMY-MANAGER-001",
                email: trimmedEmail,
                name: "Arjun Mehta",
                role: "manager",
                image: nil
            )
            TokenManager.shared.accessToken  = "dummy-manager-token"
            TokenManager.shared.refreshToken = "dummy-manager-refresh"
            isAuthenticated = true
            return true
        }
        
        if lowercasedEmail == Self.dummyAdminEmail.lowercased() && normalizedPassword == Self.dummyAdminPassword.lowercased() {
            dummyRole = "admin"
            loggedInUser = UserResponse(
                id: "DUMMY-ADMIN-001",
                email: trimmedEmail,
                name: "Raj Kumar",
                role: "admin",
                image: nil
            )
            TokenManager.shared.accessToken  = "dummy-admin-token"
            TokenManager.shared.refreshToken = "dummy-admin-refresh"
            isAuthenticated = true
            return true
        }
        // --- END DUMMY FAST PATH ---
        
        do {
            struct LoginBody: Codable {
                let email: String
                let password: String
            }
            
            let body = LoginBody(email: trimmedEmail, password: password)
            let loginData: LoginData = try await NetworkService.shared.request(
                path: "employee/login",
                method: "POST",
                body: body,
                requiresAuth: false
            )
            
            TokenManager.shared.accessToken = loginData.tokens.accessToken
            TokenManager.shared.refreshToken = loginData.tokens.refreshToken
            self.loggedInUser = loginData.user
            dummyRole = nil   // real login — let restoreSession handle role
            
            isAuthenticated = true
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
    
    public func sendOTP(email: String) async -> Bool {
        otpSent = true
        return true
    }
    
    public func verifyOTP(otp: String) async -> Bool {
        otpVerified = true
        isAuthenticated = true
        return true
    }
    
    // MARK: - Validation Helpers
    private func validateEmail(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPred = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
        return emailPred.evaluate(with: email)
    }
    
    public func clearError() {
        errorMessage = nil
    }
    
    public func resetStates() {
        isLoading    = false
        errorMessage = nil
        isAuthenticated = false
        otpSent      = false
        otpVerified  = false
        dummyRole    = nil
    }
}
