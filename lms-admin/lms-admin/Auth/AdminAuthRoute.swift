//
//  AdminAuthRoute.swift
//  lms-admin
//

import Foundation

public enum AdminAuthRoute: Hashable, Codable {
    case signIn
    case otpVerification(email: String)
}
