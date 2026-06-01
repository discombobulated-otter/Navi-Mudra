//
//  AdminAuthRoute.swift
//  lms-admin
//

import Foundation

public enum AdminAuthRoute: Hashable, Codable {
    case signIn
    case forgotPassword
    case otpVerification(email: String)
}
