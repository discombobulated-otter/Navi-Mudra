//
//  NetworkService.swift
//  lms-admin
//

import Foundation

public final class NetworkService {
    public static let shared = NetworkService()
    private init() {}
    
    // Updated to point to the local backend running on port 3000, 
    // since the Cloudflare tunnel was pointing to an older environment.
    public let baseURL = URL(string: "http://localhost:3000/api/v1")!
    //http://localhost:3000/api/v1
    //https://beautiful-increasing-evaluated-gotten.trycloudflare.com/api/v1


    // Custom Error Types
    public enum NetworkError: Error, LocalizedError {
        case invalidURL
        case noData
        case decodingError(Error)
        case apiError(String)
        case unauthorized
        case refreshFailed
        case unknown(Error)
        
        public var errorDescription: String? {
            switch self {
            case .invalidURL: return "Invalid URL"
            case .noData: return "No data received from the server"
            case .decodingError(let error): return "Failed to decode response: \(error.localizedDescription)"
            case .apiError(let message): return message
            case .unauthorized: return "Unauthorized access. Please login again."
            case .refreshFailed: return "Session expired. Please sign in again."
            case .unknown(let error): return error.localizedDescription
            }
        }
    }
    
    // Standard API Envelope
    public struct ApiResponseEnvelope<T: Codable>: Codable {
        public let success: Bool
        public let message: String
        public let data: T?
    }
    
    // Empty data type for endpoints returning empty data or no data
    public struct EmptyData: Codable {}
    
    private var refreshTask: Task<(String, String), Error>?
    
    /// Generic request method that handles authorization, decoding, and token refresh
    public func request<T: Codable>(
        path: String,
        method: String = "GET",
        body: Codable? = nil,
        headers: [String: String]? = nil,
        requiresAuth: Bool = true
    ) async throws -> T {
        let urlString = baseURL.absoluteString.hasSuffix("/") ? 
            baseURL.absoluteString + path : 
            baseURL.absoluteString + "/" + path
            
        guard let url = URL(string: urlString) else {
            throw NetworkError.invalidURL
        }
        var urlRequest = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30.0)
        urlRequest.httpMethod = method
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")
        
        if let headers = headers {
            for (key, value) in headers {
                urlRequest.setValue(value, forHTTPHeaderField: key)
            }
        }
        
        if requiresAuth {
            if let token = TokenManager.shared.accessToken {
                print("YOUR ADMIN TOKEN: \(token)")
                urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            }
        }
        
        if let body = body {
            do {
                let encoder = JSONEncoder()
                // Format dates as ISO8601
                encoder.dateEncodingStrategy = .custom { date, encoder in
                    let formatter = ISO8601DateFormatter()
                    var container = encoder.singleValueContainer()
                    try container.encode(formatter.string(from: date))
                }
                urlRequest.httpBody = try encoder.encode(body)
            } catch {
                throw NetworkError.unknown(error)
            }
        }
        
        let (data, response) = try await URLSession.shared.data(for: urlRequest)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.noData
        }
        
        if httpResponse.statusCode == 401 && requiresAuth {
            // Attempt to refresh token and retry
            do {
                let (newAccess, _) = try await refreshAccessTokenFlow()
                // Retry request with new access token
                var retryRequest = urlRequest
                retryRequest.setValue("Bearer \(newAccess)", forHTTPHeaderField: "Authorization")
                
                let (retryData, retryResponse) = try await URLSession.shared.data(for: retryRequest)
                guard let retryHttpResponse = retryResponse as? HTTPURLResponse else {
                    throw NetworkError.noData
                }
                
                if retryHttpResponse.statusCode == 401 {
                    // Token refresh failed or new token invalid
                    TokenManager.shared.clearTokens()
                    throw NetworkError.unauthorized
                }
                
                return try decodeResponse(data: retryData, statusCode: retryHttpResponse.statusCode)
            } catch {
                TokenManager.shared.clearTokens()
                throw NetworkError.refreshFailed
            }
        }
        
        return try decodeResponse(data: data, statusCode: httpResponse.statusCode)
    }
    
    private func decodeResponse<T: Codable>(data: Data, statusCode: Int) throws -> T {
        let decoder = JSONDecoder()
        // Handle custom date decoding
        decoder.dateDecodingStrategy = .custom { decoder in
            let formatter = ISO8601DateFormatter()
            let container = try decoder.singleValueContainer()
            let dateStr = try container.decode(String.self)
            if let date = formatter.date(from: dateStr) {
                return date
            }
            // fallback formats
            let fallbackFormatter = DateFormatter()
            fallbackFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
            if let date = fallbackFormatter.date(from: dateStr) {
                return date
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Cannot decode date string \(dateStr)")
        }
        
        if statusCode >= 200 && statusCode < 300 {
            do {
                // If expecting EmptyData, return it directly if response is empty or envelope data is null
                if T.self == EmptyData.self {
                    return EmptyData() as! T
                }
                
                let envelope = try decoder.decode(ApiResponseEnvelope<T>.self, from: data)
                if let decodedData = envelope.data {
                    return decodedData
                } else if T.self == EmptyData.self {
                    return EmptyData() as! T
                } else {
                    // Attempt to decode as T directly in case backend did not wrap it
                    return try decoder.decode(T.self, from: data)
                }
            } catch {
                // Check if it's formatted as standard envelope with success = true but data is null/missing
                if let rawEnvelope = try? decoder.decode(ApiResponseEnvelope<EmptyData>.self, from: data),
                   rawEnvelope.success {
                    if T.self == EmptyData.self {
                        return EmptyData() as! T
                    }
                }
                throw NetworkError.decodingError(error)
            }
        } else {
            // Error response
            if let envelope = try? decoder.decode(ApiResponseEnvelope<EmptyData>.self, from: data) {
                throw NetworkError.apiError(envelope.message)
            } else if let errorString = String(data: data, encoding: .utf8) {
                throw NetworkError.apiError(errorString)
            } else {
                throw NetworkError.apiError("HTTP status code \(statusCode)")
            }
        }
    }
    
    private func refreshAccessTokenFlow() async throws -> (String, String) {
        if let existingTask = refreshTask {
            return try await existingTask.value
        }
        
        let task = Task<(String, String), Error> {
            guard let refreshToken = TokenManager.shared.refreshToken else {
                throw NetworkError.unauthorized
            }
            
            struct RefreshBody: Codable {
                let refreshToken: String
            }
            
            struct RefreshResponse: Codable {
                let accessToken: String
                let refreshToken: String
            }
            
            let body = RefreshBody(refreshToken: refreshToken)
            let responseEnvelope: RefreshResponse = try await self.request(
                path: "auth/refresh",
                method: "POST",
                body: body,
                requiresAuth: false
            )
            
            TokenManager.shared.accessToken = responseEnvelope.accessToken
            TokenManager.shared.refreshToken = responseEnvelope.refreshToken
            
            return (responseEnvelope.accessToken, responseEnvelope.refreshToken)
        }
        
        self.refreshTask = task
        
        defer {
            self.refreshTask = nil
        }
        
        return try await task.value
    }
}
