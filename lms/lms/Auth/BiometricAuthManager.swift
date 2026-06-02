//
//  BiometricAuthManager.swift
//  lms
//

import Foundation
import LocalAuthentication

public final class BiometricAuthManager {
    public static let shared = BiometricAuthManager()
    
    private init() {}
    
    /// Checks if the device supports biometric authentication
    public var canEvaluatePolicy: Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }
    
    /// Authenticates the user using Face ID or Touch ID
    public func authenticateUser(reason: String) async -> Bool {
        let context = LAContext()
        var error: NSError?
        
        // Check if authentication is possible
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            do {
                return try await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason)
            } catch {
                print("Biometric auth error: \(error.localizedDescription)")
                return false
            }
        } else {
            print("Biometric auth not available: \(error?.localizedDescription ?? "Unknown error")")
            return false
        }
    }
}
