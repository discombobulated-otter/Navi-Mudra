import SwiftUI

// MARK: - Loan Officer Chat API ViewModel
// Manages chat conversations and messages between the loan officer and borrowers.
// Connects to GET/POST /officer/messages endpoints.

@Observable
class LOChatAPIViewModel {
    var conversations: [LOChatConversation] = []
    var currentMessages: [LOChatServerMessage] = []
    var currentApplicationInfo: LOChatApplicationInfo? = nil
    var isLoading = false
    var isSending = false
    var errorMessage: String? = nil
    
    // MARK: - Fetch Conversations
    
    func loadConversations() async {
        isLoading = true
        errorMessage = nil
        do {
            let response: [LOChatConversation] = try await NetworkService.shared.request(
                path: "officer/messages"
            )
            self.conversations = response
        } catch {
            self.errorMessage = "Failed to load conversations: \(error.localizedDescription)"
        }
        isLoading = false
    }
    
    // MARK: - Fetch Messages for Application
    
    func loadMessages(applicationId: String) async {
        isLoading = true
        errorMessage = nil
        do {
            let response: LOChatMessagesResponse = try await NetworkService.shared.request(
                path: "officer/messages/\(applicationId)"
            )
            self.currentMessages = response.messages
            self.currentApplicationInfo = response.application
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
            let newMsg: LOChatServerMessage = try await NetworkService.shared.request(
                path: "officer/messages/\(applicationId)",
                method: "POST",
                body: body
            )
            self.currentMessages.append(newMsg)
            // Update the conversation list with latest message
            if let idx = conversations.firstIndex(where: { $0.id == applicationId }) {
                conversations[idx].messages = [newMsg]
            }
            return true
        } catch {
            self.errorMessage = "Failed to send message: \(error.localizedDescription)"
            return false
        }
    }
}

// MARK: - Server Response Models

struct LOChatConversation: Codable, Identifiable {
    let id: String
    let loanType: String?
    let status: String?
    let requestedAmount: Double?
    let borrower: LOChatBorrower?
    let loanProduct: LOChatLoanProduct?
    var messages: [LOChatServerMessage]
}

struct LOChatBorrower: Codable {
    let id: String?
    let firstName: String
    let lastName: String
    let phone: String?
    let user: LOChatUser?
}

struct LOChatUser: Codable {
    let email: String?
}

struct LOChatLoanProduct: Codable {
    let name: String?
    let loanType: String?
}

struct LOChatServerMessage: Codable, Identifiable {
    let id: String
    let applicationId: String
    let senderId: String
    let senderRole: String
    let messageType: String?
    let message: String
    let attachmentUrls: [String]?
    let createdAt: Date?
    let sender: LOChatSender?
}

struct LOChatSender: Codable {
    let name: String?
    let email: String?
}

struct LOChatMessagesResponse: Codable {
    let messages: [LOChatServerMessage]
    let application: LOChatApplicationInfo
}

struct LOChatApplicationInfo: Codable {
    let id: String
    let loanType: String
    let status: String
    let borrowerName: String
}
