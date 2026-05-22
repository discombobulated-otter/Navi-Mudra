//
//  TokenManager.swift
//  lms-admin
//

import Foundation

public final class TokenManager {
    public static let shared = TokenManager()
    private init() {}
    
    private let service = "com.team06.lms-admin.auth"
    private let accessTokenKey = "accessToken"
    private let refreshTokenKey = "refreshToken"
    
    public var accessToken: String? {
        get {
            guard let data = KeychainHelper.shared.read(service: service, account: accessTokenKey) else { return nil }
            return String(data: data, encoding: .utf8)
        }
        set {
            if let newValue = newValue {
                if let data = newValue.data(using: .utf8) {
                    KeychainHelper.shared.save(data, service: service, account: accessTokenKey)
                }
            } else {
                KeychainHelper.shared.delete(service: service, account: accessTokenKey)
            }
        }
    }
    
    public var refreshToken: String? {
        get {
            guard let data = KeychainHelper.shared.read(service: service, account: refreshTokenKey) else { return nil }
            return String(data: data, encoding: .utf8)
        }
        set {
            if let newValue = newValue {
                if let data = newValue.data(using: .utf8) {
                    KeychainHelper.shared.save(data, service: service, account: refreshTokenKey)
                }
            } else {
                KeychainHelper.shared.delete(service: service, account: refreshTokenKey)
            }
        }
    }
    
    public var hasTokens: Bool {
        return accessToken != nil
    }
    
    public func clearTokens() {
        accessToken = nil
        refreshToken = nil
    }
}
