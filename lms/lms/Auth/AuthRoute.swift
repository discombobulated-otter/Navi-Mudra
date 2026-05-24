//
//  AuthRoute.swift
//  lms
//
//  Created by AI Agent on 21/05/26.
//

import Foundation

public enum AuthRoute: Hashable, Codable {
    case signIn
    case signUp
    case forgotPassword
    case otpVerification(emailOrPhone: String, isSignUpFlow: Bool)
}
