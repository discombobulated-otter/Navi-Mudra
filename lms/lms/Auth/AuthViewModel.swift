//
//  AuthViewModel.swift
//  lms
//
//  Created by AI Agent.
//  Demo Mock Version.
//

import Foundation
import Observation
import SwiftUI

@Observable
public final class AuthViewModel {
    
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
    
    public struct RegisterResponseData: Codable {
        public let message: String
        public let devOtp: String?
    }
    
    public struct ForgotPasswordResponseData: Codable {
        public let message: String
        public let devToken: String?
    }
    

    // MARK: - State Properties
    public var isLoading: Bool = false
    public var errorMessage: String? = nil
    public var isAuthenticated: Bool = false
    public var signUpSuccess: Bool = false
    public var otpSent: Bool = false
    public var otpVerified: Bool = false
    public var resetPasswordSuccess: Bool = false
    public var shouldShowKYCAfterSignUp: Bool = false
    
    // MARK: - Biometric Settings
    public var isBiometricEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: "isBiometricEnabled") }
        set { UserDefaults.standard.set(newValue, forKey: "isBiometricEnabled") }
    }
    
    public var hasPromptedForBiometrics: Bool {
        get { UserDefaults.standard.bool(forKey: "hasPromptedForBiometrics") }
        set { UserDefaults.standard.set(newValue, forKey: "hasPromptedForBiometrics") }
    }
    
    // MARK: - Mock SignUp Cache for restoreSession mapping
    public struct MockSignUpData {
        public static var firstName: String? = nil
        public static var lastName: String? = nil
        public static var email: String? = nil
        public static var phone: String? = nil
        public static var dateOfBirth: Date? = nil
        public static var gender: String? = nil
        public static var educationQualification: String? = nil
        public static var nationality: String? = nil
    }
    
    // MARK: - Flow Context Properties
    public var loggedInUser: UserResponse? = nil
    public var pendingEmail: String? = nil
    public var pendingPasswordHash: String? = nil
    public var pendingFirstName: String? = nil
    public var pendingMiddleName: String? = nil
    public var pendingLastName: String? = nil
    public var pendingDateOfBirth: Date? = nil
    public var pendingGender: String? = nil
    public var pendingEducationQualification: String? = nil
    public var pendingNationality: String? = nil
    public var pendingPhone: String? = nil
    public var resetToken: String? = nil
    
    // MARK: - Initializer
    public init() {}
    
    // MARK: - Auth Actions
    
    /// Real sign in action
    public func signIn(email: String, password: String) async -> Bool {
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        do {
            struct LoginRequest: Codable {
                let email: String
                let password: String
            }
            let body = LoginRequest(email: email, password: password)
            let response: LoginData = try await NetworkService.shared.request(
                path: "borrower/login",
                method: "POST",
                body: body,
                requiresAuth: false
            )
            
            self.loggedInUser = response.user
            shouldShowKYCAfterSignUp = false
            
            TokenManager.shared.accessToken = response.tokens.accessToken
            TokenManager.shared.refreshToken = response.tokens.refreshToken
            
            isAuthenticated = true
            return true
        } catch {
            self.errorMessage = error.localizedDescription
            return false
        }
    }
    
    /// Biometric sign in action
    public func performBiometricLogin() async -> Bool {
        let success = await BiometricAuthManager.shared.authenticateUser(reason: "Log in with your biometrics")
        guard success else {
            return false
        }
        
        guard let emailData = KeychainHelper.shared.read(service: "com.lms.app", account: "biometricEmail"),
              let passwordData = KeychainHelper.shared.read(service: "com.lms.app", account: "biometricPassword"),
              let email = String(data: emailData, encoding: .utf8),
              let password = String(data: passwordData, encoding: .utf8) else {
            DispatchQueue.main.async {
                self.errorMessage = "Saved credentials not found. Please log in manually."
            }
            return false
        }
        
        return await signIn(email: email, password: password)
    }
    
    public func saveBiometricCredentials(email: String, password: String) {
        if let emailData = email.data(using: .utf8), let passwordData = password.data(using: .utf8) {
            KeychainHelper.shared.save(emailData, service: "com.lms.app", account: "biometricEmail")
            KeychainHelper.shared.save(passwordData, service: "com.lms.app", account: "biometricPassword")
            isBiometricEnabled = true
            hasPromptedForBiometrics = true
        }
    }
    
    public func removeBiometricCredentials() {
        KeychainHelper.shared.delete(service: "com.lms.app", account: "biometricEmail")
        KeychainHelper.shared.delete(service: "com.lms.app", account: "biometricPassword")
        isBiometricEnabled = false
    }
    
    /// Real sign up action
    public func signUp(
        firstName: String,
        middleName: String,
        lastName: String,
        dateOfBirth: Date,
        gender: String,
        educationQualification: String,
        nationality: String,
        email: String,
        phone: String,
        password: String
    ) async -> Bool {
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        do {
            struct SignUpRequest: Codable {
                let firstName: String
                let middleName: String
                let lastName: String
                let dateOfBirth: Date
                let gender: String
                let educationQualification: String
                let nationality: String
                let email: String
                let phone: String
                let password: String
            }
            
            let requestBody = SignUpRequest(
                firstName: firstName,
                middleName: middleName,
                lastName: lastName,
                dateOfBirth: dateOfBirth,
                gender: gender,
                educationQualification: educationQualification,
                nationality: nationality,
                email: email,
                phone: phone,
                password: password
            )
            
            let _: RegisterResponseData = try await NetworkService.shared.request(
                path: "borrower/register",
                method: "POST",
                body: requestBody,
                requiresAuth: false
            )
            
            self.pendingEmail = email
            shouldShowKYCAfterSignUp = false
            signUpSuccess = true
            return true
        } catch {
            self.errorMessage = error.localizedDescription
            return false
        }
    }
    
    /// Real OTP dispatch (Forgot password)
    public func sendOTP(emailOrPhone: String) async -> Bool {
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        do {
            struct ForgotPasswordRequest: Codable {
                let email: String
            }
            let body = ForgotPasswordRequest(email: emailOrPhone)
            let _: ForgotPasswordResponseData = try await NetworkService.shared.request(
                path: "borrower/forget-password",
                method: "POST",
                body: body,
                requiresAuth: false
            )
            self.pendingEmail = emailOrPhone
            self.resetToken = "pending_reset_token" // Flag to indicate forgot password flow
            otpSent = true
            return true
        } catch {
            self.errorMessage = error.localizedDescription
            return false
        }
    }
    
    /// Real OTP verification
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
            if resetToken == nil {
                // Registration flow
                struct VerifyRegisterRequest: Codable {
                    let email: String
                    let otp: String
                }
                let body = VerifyRegisterRequest(email: email, otp: otp)
                let response: LoginData = try await NetworkService.shared.request(
                    path: "borrower/verify-otp",
                    method: "POST",
                    body: body,
                    requiresAuth: false
                )
                
                TokenManager.shared.accessToken = response.tokens.accessToken
                TokenManager.shared.refreshToken = response.tokens.refreshToken
                self.loggedInUser = response.user
                
                otpVerified = true
                shouldShowKYCAfterSignUp = true
                isAuthenticated = true
                return true
            } else {
                // Forgot password flow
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
                    path: "borrower/verify-forgot-password-otp",
                    method: "POST",
                    body: body,
                    requiresAuth: false
                )
                
                self.resetToken = response.token
                otpVerified = true
                return true
            }
        } catch {
            self.errorMessage = error.localizedDescription
            return false
        }
    }
    
    /// Real Reset Password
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
                path: "borrower/change-password",
                method: "POST",
                body: body,
                headers: ["Authorization": "Bearer \(token)"],
                requiresAuth: false
            )
            
            resetPasswordSuccess = true
            self.resetToken = nil // Clear token after success
            return true
        } catch {
            self.errorMessage = error.localizedDescription
            return false
        }
    }
    
    // MARK: - Validation Helpers
    public func clearError() {
        errorMessage = nil
    }
    
    public func resetStates() {
        isLoading = false
        errorMessage = nil
        signUpSuccess = false
        otpSent = false
        otpVerified = false
        resetPasswordSuccess = false
        shouldShowKYCAfterSignUp = false
    }
}
