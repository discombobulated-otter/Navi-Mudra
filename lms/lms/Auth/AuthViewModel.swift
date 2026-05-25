//
//  AuthViewModel.swift
//  lms
//
//  Created by AI Agent.
//  Demo Mock Version.
//

import Foundation
import Observation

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
    
    /// Demo sign in action
    public func signIn(email: String, password: String) async -> Bool {
        isLoading = true
        errorMessage = nil
        
        // Simulate network delay
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        
        defer {
            isLoading = false
        }
        
        // Bypass everything with demo credentials
        let mockUser = UserResponse(
            id: UUID().uuidString,
            email: email.isEmpty ? "demo.borrower@example.com" : email,
            name: "Demo Borrower",
            role: "borrower",
            image: "https://ui-avatars.com/api/?name=Demo+Borrower&background=6366f1&color=fff&bold=true"
        )
        
        self.loggedInUser = mockUser
        shouldShowKYCAfterSignUp = false
        
        // Mock token
        TokenManager.shared.accessToken = "demo_access_token"
        TokenManager.shared.refreshToken = "demo_refresh_token"
        
        isAuthenticated = true
        return true
    }
    
    /// Demo sign up action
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
        
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        
        defer {
            isLoading = false
        }
        
        self.pendingEmail = email
        self.pendingFirstName = firstName
        self.pendingMiddleName = middleName
        self.pendingLastName = lastName
        self.pendingDateOfBirth = dateOfBirth
        self.pendingGender = gender
        self.pendingEducationQualification = educationQualification
        self.pendingNationality = nationality
        self.pendingPhone = phone
        self.pendingPasswordHash = password
        
        // Cache in MockSignUpData
        MockSignUpData.firstName = firstName
        MockSignUpData.lastName = lastName
        MockSignUpData.email = email
        MockSignUpData.phone = phone
        MockSignUpData.dateOfBirth = dateOfBirth
        MockSignUpData.gender = gender
        MockSignUpData.educationQualification = educationQualification
        MockSignUpData.nationality = nationality
        
        shouldShowKYCAfterSignUp = false
        
        signUpSuccess = true
        return true
    }
    
    /// Demo OTP dispatch & Resend code handling
    public func sendOTP(emailOrPhone: String) async -> Bool {
        isLoading = true
        errorMessage = nil
        
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        
        defer {
            isLoading = false
        }
        
        self.pendingEmail = emailOrPhone
        self.resetToken = "demo_reset_token"
        otpSent = true
        return true
    }
    
    /// Demo OTP verification
    public func verifyOTP(otp: String) async -> Bool {
        isLoading = true
        errorMessage = nil
        
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        
        defer {
            isLoading = false
        }
        
        let emailToUse = pendingEmail ?? "demo.borrower@example.com"
        
        if resetToken == nil {
            // Registration/Login flow
            let mockUser = UserResponse(
                id: UUID().uuidString,
                email: emailToUse,
                name: pendingFirstName != nil ? "\(pendingFirstName!) \(pendingLastName ?? "")" : "Demo Borrower",
                role: "borrower",
                image: "https://ui-avatars.com/api/?name=Demo+Borrower&background=6366f1&color=fff&bold=true"
            )
            
            TokenManager.shared.accessToken = "demo_access_token"
            TokenManager.shared.refreshToken = "demo_refresh_token"
            self.loggedInUser = mockUser
            
            otpVerified = true
            shouldShowKYCAfterSignUp = true
            isAuthenticated = true
            return true
        } else {
            // Forgot password flow
            otpVerified = true
            return true
        }
    }
    
    /// Demo Reset Password
    public func resetPassword(password: String, confirmPassword: String) async -> Bool {
        guard password == confirmPassword else {
            errorMessage = "Passwords do not match."
            return false
        }
        
        isLoading = true
        errorMessage = nil
        
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        
        defer {
            isLoading = false
        }
        
        resetPasswordSuccess = true
        return true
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
