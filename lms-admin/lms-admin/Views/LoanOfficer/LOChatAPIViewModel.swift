import SwiftUI

// MARK: - Loan Officer Chat API ViewModel
// Manages chat conversations and messages between the loan officer and borrowers.
// Connects to GET/POST /officer/messages endpoints.

@Observable @MainActor
class LOChatAPIViewModel {
    var conversations: [LOChatConversation] = []
    var currentMessages: [LOChatServerMessage] = []
    var currentApplicationInfo: LOChatApplicationInfo? = nil
    var isLoading = false
    var isSending = false
    var errorMessage: String? = nil
    
    private var webSocketService: LOChatWebSocketService? = nil
    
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
            
            // Connect to WebSocket for real-time incoming messages
            if self.webSocketService == nil {
                let ws = LOChatWebSocketService(applicationId: applicationId)
                ws.onMessageReceived = { [weak self] newMsg in
                    guard let self = self else { return }
                    if !self.currentMessages.contains(where: { $0.id == newMsg.id }) {
                        self.currentMessages.append(newMsg)
                        // Also update the conversation list with latest message
                        if let idx = self.conversations.firstIndex(where: { $0.id == applicationId }) {
                            self.conversations[idx].messages = [newMsg]
                        }
                    }
                }
                self.webSocketService = ws
                ws.connect()
            }
        } catch {
            self.errorMessage = "Failed to load messages: \(error.localizedDescription)"
        }
        isLoading = false
    }
    
    // MARK: - Send Message
    
    func sendMessage(applicationId: String, text: String) async -> Bool {
        isSending = true
        defer { isSending = false }
        
        // Attempt WebSocket send first
        if let ws = webSocketService, ws.sendMessage(text: text) {
            return true
        }
        
        // Fallback to HTTP POST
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
            if !self.currentMessages.contains(where: { $0.id == newMsg.id }) {
                self.currentMessages.append(newMsg)
            }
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
    
    func disconnectWebSocket() {
        webSocketService?.disconnect()
        webSocketService = nil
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

// MARK: - WebSocket Service Client (Native URLSession implementation)

@MainActor
class LOChatWebSocketService {
    private var webSocketTask: URLSessionWebSocketTask?
    private var isConnected = false
    private let applicationId: String
    
    // Callback to notify the view model when a new message is received
    var onMessageReceived: ((LOChatServerMessage) -> Void)?
    
    init(applicationId: String) {
        self.applicationId = applicationId
    }
    
    func connect() {
        guard !isConnected else { return }
        
        let baseString = NetworkService.shared.baseURL.absoluteString
        var wsString = baseString
        if wsString.hasSuffix("/") {
            wsString.removeLast()
        }
        if wsString.hasPrefix("https") {
            wsString = wsString.replacingOccurrences(of: "https", with: "wss")
        } else {
            wsString = wsString.replacingOccurrences(of: "http", with: "ws")
        }
        
        let token = TokenManager.shared.accessToken ?? ""
        let encodedToken = token.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        
        guard let url = URL(string: "\(wsString)/chat?token=\(encodedToken)") else {
            print("DEBUG WebSocket: Invalid URL")
            return
        }
        
        print("DEBUG WebSocket: Connecting to \(url.absoluteString)")
        
        let session = URLSession(configuration: .default)
        webSocketTask = session.webSocketTask(with: url)
        webSocketTask?.resume()
        
        isConnected = true
        subscribeToRoom()
        listenForMessages()
    }
    
    func disconnect() {
        webSocketTask?.cancel(with: .normalClosure, reason: nil)
        webSocketTask = nil
        isConnected = false
        print("DEBUG WebSocket: Disconnected")
    }
    
    func sendMessage(text: String) -> Bool {
        guard isConnected, let task = webSocketTask else { return false }
        
        struct WSSendMessage: Codable {
            let action: String
            let applicationId: String
            let message: String
            let messageType: String
        }
        
        let msg = WSSendMessage(action: "send_message", applicationId: applicationId, message: text, messageType: "text")
        do {
            let data = try JSONEncoder().encode(msg)
            if let jsonString = String(data: data, encoding: .utf8) {
                let socketMessage = URLSessionWebSocketTask.Message.string(jsonString)
                task.send(socketMessage) { error in
                    if let error = error {
                        print("DEBUG WebSocket: Failed to send message over socket: \(error.localizedDescription)")
                    } else {
                        print("DEBUG WebSocket: Message sent over socket")
                    }
                }
                return true
            }
        } catch {
            print("DEBUG WebSocket: Message encoding failed: \(error.localizedDescription)")
        }
        return false
    }
    
    private func subscribeToRoom() {
        struct SubscribeMessage: Codable {
            let action: String
            let applicationId: String
        }
        
        let msg = SubscribeMessage(action: "subscribe", applicationId: applicationId)
        do {
            let data = try JSONEncoder().encode(msg)
            if let jsonString = String(data: data, encoding: .utf8) {
                let socketMessage = URLSessionWebSocketTask.Message.string(jsonString)
                webSocketTask?.send(socketMessage) { error in
                    if let error = error {
                        print("DEBUG WebSocket: Failed to send subscription: \(error.localizedDescription)")
                    } else {
                        print("DEBUG WebSocket: Subscribed to room \(self.applicationId)")
                    }
                }
            }
        } catch {
            print("DEBUG WebSocket: Subscription encoding failed: \(error.localizedDescription)")
        }
    }
    
    private func listenForMessages() {
        guard let task = webSocketTask else { return }
        
        task.receive { [weak self] result in
            guard let self = self else { return }
            
            switch result {
            case .failure(let error):
                print("DEBUG WebSocket: Error receiving: \(error.localizedDescription)")
                self.isConnected = false
                // Auto-reconnect after 3 seconds
                Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .seconds(3))
                    self?.connect()
                }
                
            case .success(let message):
                switch message {
                case .string(let text):
                    self.handleIncomingText(text)
                case .data(let data):
                    if let text = String(data: data, encoding: .utf8) {
                        self.handleIncomingText(text)
                    }
                @unknown default:
                    break
                }
                
                // Keep listening for next message
                self.listenForMessages()
            }
        }
    }
    
    private func handleIncomingText(_ text: String) {
        guard let data = text.data(using: .utf8) else { return }
        
        struct WSMessageEnvelope: Codable {
            let type: String
            let message: LOChatServerMessage?
        }
        
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .custom { decoder in
                let container = try decoder.singleValueContainer()
                let dateStr = try container.decode(String.self)
                
                let isoFormatter = ISO8601DateFormatter()
                isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
                if let date = isoFormatter.date(from: dateStr) {
                    return date
                }
                
                let standardIsoFormatter = ISO8601DateFormatter()
                if let date = standardIsoFormatter.date(from: dateStr) {
                    return date
                }
                
                let fallbackFormatter = DateFormatter()
                fallbackFormatter.locale = Locale(identifier: "en_US_POSIX")
                fallbackFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
                if let date = fallbackFormatter.date(from: dateStr) {
                    return date
                }
                
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "Cannot decode date string \(dateStr)")
            }
            
            let envelope = try decoder.decode(WSMessageEnvelope.self, from: data)
            if envelope.type == "new_message", let chatMsg = envelope.message {
                Task { @MainActor in
                    self.onMessageReceived?(chatMsg)
                }
            }
        } catch {
            print("DEBUG WebSocket: Failed to decode incoming message: \(error.localizedDescription)")
        }
    }
}
