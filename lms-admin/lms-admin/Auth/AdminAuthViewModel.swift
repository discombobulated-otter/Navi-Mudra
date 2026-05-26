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
        public let mustChangePassword: Bool?
    }
    
    public struct ForgotPasswordResponseData: Codable {
        public let message: String
    }

    // MARK: - State Properties
    public var isLoading: Bool = false
    public var errorMessage: String? = nil
    public var isAuthenticated: Bool = false
    public var mustChangePassword: Bool = false
    public var otpSent: Bool = false
    public var otpVerified: Bool = false
    
    public var loggedInUser: UserResponse? = nil
    
    // MARK: - Initializer
    public init() {}
    
    // MARK: - State properties for Forgot Password flow
    public var pendingEmail: String? = nil
    public var resetToken: String? = nil
    public var resetPasswordSuccess: Bool = false
    
    // MARK: - Auth Actions
    
    public func sendOTP(email: String) async -> Bool {
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        do {
            struct ForgotPasswordRequest: Codable {
                let email: String
            }
            let body = ForgotPasswordRequest(email: email)
            let _: ForgotPasswordResponseData = try await NetworkService.shared.request(
                path: "employee/forget-password",
                method: "POST",
                body: body,
                requiresAuth: false
            )
            self.pendingEmail = email
            self.resetToken = "pending_reset_token"
            otpSent = true
            return true
        } catch {
            self.errorMessage = error.localizedDescription
            return false
        }
    }
    
    public func verifyOTP(otp: String) async -> Bool {
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        guard let email = pendingEmail else {
            self.errorMessage = "Email not found for verification."
            return false
        }
        
        do {
            struct VerifyForgotRequest: Codable {
                let email: String
                let otp: String
            }
            let body = VerifyForgotRequest(email: email, otp: otp)
            
            struct ResetTokenResponse: Codable {
                let message: String
                let token: String
            }
            
            let response: ResetTokenResponse = try await NetworkService.shared.request(
                path: "employee/verify-forgot-password-otp",
                method: "POST",
                body: body,
                requiresAuth: false
            )
            
            self.resetToken = response.token
            otpVerified = true
            return true
        } catch {
            self.errorMessage = error.localizedDescription
            return false
        }
    }
    
    public func resetPassword(password: String, confirmPassword: String) async -> Bool {
        guard password == confirmPassword else {
            errorMessage = "Passwords do not match."
            return false
        }
        
        guard let token = resetToken else {
            errorMessage = "Reset token missing."
            return false
        }
        
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        do {
            struct ResetPasswordRequest: Codable {
                let newPassword: String
            }
            let body = ResetPasswordRequest(newPassword: password)
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "employee/reset-password",
                method: "POST",
                body: body,
                headers: ["Authorization": "Bearer \(token)"],
                requiresAuth: false
            )
            
            resetPasswordSuccess = true
            self.resetToken = nil
            return true
        } catch {
            self.errorMessage = error.localizedDescription
            return false
        }
    }
    
    /// Sign in with backend.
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
            self.mustChangePassword = loginData.mustChangePassword ?? false
            
            isAuthenticated = true
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
    
    /// Change Password for newly invited employees
    public func changePassword(current: String, new: String) async -> Bool {
        guard new.count >= 8 else {
            errorMessage = "New password must be at least 8 characters long."
            return false
        }
        
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        
        do {
            struct ChangePasswordBody: Codable {
                let currentPassword: String
                let newPassword: String
            }
            let body = ChangePasswordBody(currentPassword: current, newPassword: new)
            
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "employee/change-password-auth",
                method: "POST",
                body: body,
                requiresAuth: true
            )
            
            self.mustChangePassword = false
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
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
        mustChangePassword = false
        otpSent      = false
        otpVerified  = false
        loggedInUser = nil
    }
}
