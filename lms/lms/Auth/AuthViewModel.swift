//
//  AuthViewModel.swift
//  lms
//
//  Created by AI Agent on 21/05/26.
//

import Foundation
import Observation

@Observable
public final class AuthViewModel {
    // MARK: - State Properties
    public var isLoading: Bool = false
    public var errorMessage: String? = nil
    public var isAuthenticated: Bool = false
    public var signUpSuccess: Bool = false
    public var otpSent: Bool = false
    public var otpVerified: Bool = false
    public var resetPasswordSuccess: Bool = false
    
    // MARK: - Initializer
    public init() {}
    
    // MARK: - Auth Actions
    
    /// Simulated sign in action
    public func signIn(email: String, password: String) async -> Bool {
        guard validateEmail(email) else {
            errorMessage = "Please enter a valid email address."
            return false
        }
        
        guard password.count >= 6 else {
            errorMessage = "Password must be at least 6 characters long."
            return false
        }
        
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        do {
            // Simulate network latency
            try await Task.sleep(nanoseconds: 1_200_000_000)
            
            // Simulating successful login
            isAuthenticated = true
            return true
        } catch {
            errorMessage = "Authentication failed. Please try again."
            return false
        }
    }
    
    /// Simulated sign up action
    public func signUp(fullName: String, email: String, phone: String, password: String) async -> Bool {
        guard !fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Please enter your full name."
            return false
        }
        
        guard validateEmail(email) else {
            errorMessage = "Please enter a valid email address."
            return false
        }
        
        guard validatePhone(phone) else {
            errorMessage = "Please enter a valid 10-digit phone number."
            return false
        }
        
        guard password.count >= 6 else {
            errorMessage = "Password must be at least 6 characters long."
            return false
        }
        
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        do {
            // Simulate network latency
            try await Task.sleep(nanoseconds: 1_200_000_000)
            
            signUpSuccess = true
            return true
        } catch {
            errorMessage = "Sign up failed. Please try again."
            return false
        }
    }
    
    /// Simulated OTP dispatch
    public func sendOTP(emailOrPhone: String) async -> Bool {
        let trimmed = emailOrPhone.trimmingCharacters(in: .whitespacesAndNewlines)
        guard validateEmail(trimmed) || validatePhone(trimmed) else {
            errorMessage = "Please enter a valid email or 10-digit phone number."
            return false
        }
        
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        do {
            try await Task.sleep(nanoseconds: 1_000_000_000)
            otpSent = true
            return true
        } catch {
            errorMessage = "Failed to send verification code. Try again."
            return false
        }
    }
    
    /// Simulated OTP verification
    public func verifyOTP(otp: String) async -> Bool {
        guard otp.count == 6, otp.allSatisfy({ $0.isNumber }) else {
            errorMessage = "Verification code must be exactly 6 digits."
            return false
        }
        
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        do {
            try await Task.sleep(nanoseconds: 1_000_000_000)
            // Mock: Let 123456 be success, or any valid 6 digit for simulation
            if otp == "000000" {
                errorMessage = "Invalid verification code."
                return false
            }
            otpVerified = true
            return true
        } catch {
            errorMessage = "Verification failed. Try again."
            return false
        }
    }
    
    /// Simulated Reset Password
    public func resetPassword(password: String, confirmPassword: String) async -> Bool {
        guard password.count >= 6 else {
            errorMessage = "Password must be at least 6 characters long."
            return false
        }
        
        guard password == confirmPassword else {
            errorMessage = "Passwords do not match."
            return false
        }
        
        isLoading = true
        errorMessage = nil
        
        defer {
            isLoading = false
        }
        
        do {
            try await Task.sleep(nanoseconds: 1_200_000_000)
            resetPasswordSuccess = true
            return true
        } catch {
            errorMessage = "Failed to reset password. Please try again."
            return false
        }
    }
    
    // MARK: - Validation Helpers
    private func validateEmail(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPred = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
        return emailPred.evaluate(with: email)
    }
    
    private func validatePhone(_ phone: String) -> Bool {
        let phoneRegEx = "^[0-9]{10}$"
        let phonePred = NSPredicate(format:"SELF MATCHES %@", phoneRegEx)
        return phonePred.evaluate(with: phone)
    }
    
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
    }
}
