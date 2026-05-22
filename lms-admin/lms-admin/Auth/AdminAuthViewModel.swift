//
//  AdminAuthViewModel.swift
//  lms-admin
//

import Foundation
import Observation

@Observable
public final class AdminAuthViewModel {
    // MARK: - State Properties
    public var isLoading: Bool = false
    public var errorMessage: String? = nil
    public var isAuthenticated: Bool = false
    public var otpSent: Bool = false
    public var otpVerified: Bool = false
    
    // MARK: - Initializer
    public init() {}
    
    // MARK: - Auth Actions
    
    /// Validates credentials and prepares to send OTP.
    /// Does NOT set isAuthenticated to true (MFA is required).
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
        
        defer {
            isLoading = false
        }
        
        do {
            // Simulate network latency
            try await Task.sleep(nanoseconds: 1_200_000_000)
            
            // Simulating successful credentials check
            // Send OTP immediately
            return await sendOTP(email: trimmedEmail)
        } catch {
            errorMessage = "Authentication failed. Please try again."
            return false
        }
    }
    
    /// Simulated OTP dispatch
    public func sendOTP(email: String) async -> Bool {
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
    /// If OTP is successful, this sets isAuthenticated to true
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
            // Mock: Let "000000" be invalid, and anything else succeed
            if otp == "000000" {
                errorMessage = "Invalid verification code."
                return false
            }
            otpVerified = true
            isAuthenticated = true
            return true
        } catch {
            errorMessage = "Verification failed. Try again."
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
        isLoading = false
        errorMessage = nil
        isAuthenticated = false
        otpSent = false
        otpVerified = false
    }
}
