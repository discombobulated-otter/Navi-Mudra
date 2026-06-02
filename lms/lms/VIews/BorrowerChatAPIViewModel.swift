import SwiftUI

// MARK: - Borrower Chat API ViewModel
// Manages chat messages between the borrower and loan officer.
// Connects to GET/POST /borrower/messages/:applicationId endpoints.

@Observable @MainActor
class BorrowerChatAPIViewModel {
    var messages: [BorrowerChatMessage] = []
    var applicationInfo: BorrowerChatAppInfo? = nil
    var isLoading = false
    var isSending = false
    var errorMessage: String? = nil
    
    // MARK: - Fetch Messages
    
    func loadMessages(applicationId: String) async {
        isLoading = true
        errorMessage = nil
        do {
            let response: BorrowerChatResponse = try await NetworkService.shared.request(
                path: "borrower/messages/\(applicationId)"
            )
            self.messages = response.messages
            self.applicationInfo = response.application
        } catch {
            self.errorMessage = "Failed to load messages: \(error.localizedDescription)"
        }
        isLoading = false
    }
    
    // MARK: - Send Message
    
    func sendMessage(applicationId: String, text: String) async -> Bool {
        isSending = true
        defer { isSending = false }
        do {
            struct SendBody: Codable {
                let message: String
                let messageType: String
            }
            let body = SendBody(message: text, messageType: "text")
            let newMsg: BorrowerChatMessage = try await NetworkService.shared.request(
                path: "borrower/messages/\(applicationId)",
                method: "POST",
                body: body
            )
            self.messages.append(newMsg)
            return true
        } catch {
            self.errorMessage = "Failed to send message: \(error.localizedDescription)"
            return false
        }
    }
}

// MARK: - Response Models

struct BorrowerChatResponse: Codable {
    let messages: [BorrowerChatMessage]
    let application: BorrowerChatAppInfo
}

struct BorrowerChatAppInfo: Codable {
    let id: String
    let loanType: String?
    let status: String?
    let borrowerName: String?
}

struct BorrowerChatMessage: Codable, Identifiable {
    let id: String
    let applicationId: String
    let senderId: String
    let senderRole: String
    let messageType: String?
    let message: String
    let attachmentUrls: [String]?
    let createdAt: Date?
    let sender: BorrowerChatSender?
}

struct BorrowerChatSender: Codable {
    let name: String?
    let email: String?
}
