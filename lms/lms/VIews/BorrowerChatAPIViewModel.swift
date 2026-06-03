import SwiftUI

// Uses WebSocket exclusively for sending and receiving messages in real time.

@Observable @MainActor
class BorrowerChatAPIViewModel {
    var messages: [BorrowerChatMessage] = []
    var applicationInfo: BorrowerChatAppInfo? = nil
    var isLoading = false
    var isSending = false
    var errorMessage: String? = nil

    private var chatService: ChatWebSocketService? = nil

    // MARK: - Load history + connect WebSocket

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

        // Start WebSocket connection for real-time delivery (idempotent)
        if chatService == nil {
            let svc = ChatWebSocketService(applicationId: applicationId)
            svc.onMessageReceived = { [weak self] msg in
                guard let self else { return }
                if !self.messages.contains(where: { $0.id == msg.id }) {
                    self.messages.append(msg)
                }
            }
            self.chatService = svc
            svc.connect()
        }
    }

    // MARK: - Send Message

    func sendMessage(applicationId: String, text: String) async -> Bool {
        guard let svc = chatService, svc.isConnected else {
            self.errorMessage = "Connection is currently offline. Please wait or try again."
            return false
        }
        isSending = true
        defer { isSending = false }

        svc.send(text: text)
        return true
    }

    // MARK: - Disconnect

    func disconnectWebSocket() {
        chatService?.disconnect()
        chatService = nil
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
    let officerName: String?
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

// MARK: - ChatWebSocketService
// Low-level WebSocket handler. NOT @MainActor — callbacks are dispatched to main queue manually.

final class ChatWebSocketService: @unchecked Sendable {

    let applicationId: String

    /// Called on the **main queue** whenever a new chat message arrives from the server.
    var onMessageReceived: ((BorrowerChatMessage) -> Void)?

    /// True once `task.resume()` has been called (the task may still be handshaking).
    private(set) var isConnected = false

    private var task: URLSessionWebSocketTask?
    private var reconnectTimer: DispatchWorkItem?
    private var isStopped = false          // set by disconnect() to prevent further reconnects

    init(applicationId: String) {
        self.applicationId = applicationId
    }

    // MARK: - Connect

    func connect() {
        guard !isStopped, task == nil else { return }

        guard let url = buildWebSocketURL() else {
            print("ChatWS [\(applicationId)]: Cannot build URL — missing token or bad base URL")
            return
        }

        print("ChatWS [\(applicationId)]: Connecting → \(url)")

        // URLSession.shared handles the WS handshake internally.
        // Outgoing messages queued before the handshake completes are sent automatically once open.
        task = URLSession.shared.webSocketTask(with: url)
        task?.resume()
        isConnected = true

        // Subscribe to the chat room — URLSession queues this until the handshake is done.
        subscribeToRoom()

        // Start the receive loop immediately — it will fire as soon as messages arrive.
        receiveNext()
    }

    // MARK: - Disconnect

    func disconnect() {
        isStopped = true
        isConnected = false
        cancelReconnect()
        task?.cancel(with: .normalClosure, reason: nil)
        task = nil
        print("ChatWS [\(applicationId)]: Disconnected")
    }

    // MARK: - Send a chat message

    func send(text: String) {
        struct Payload: Encodable {
            let action: String
            let applicationId: String
            let message: String
            let messageType: String
        }
        sendFrame(Payload(action: "send_message", applicationId: applicationId,
                          message: text, messageType: "text"))
    }

    // MARK: - Private

    private func subscribeToRoom() {
        struct Sub: Encodable { let action: String; let applicationId: String }
        sendFrame(Sub(action: "subscribe", applicationId: applicationId))
    }

    /// Recursive receive loop — keeps itself alive by calling itself on success.
    private func receiveNext() {
        task?.receive { [weak self] result in
            guard let self else { return }
            switch result {
            case .failure(let error):
                print("ChatWS [\(self.applicationId)]: Receive error — \(error.localizedDescription)")
                self.isConnected = false
                self.task = nil
                self.scheduleReconnect()

            case .success(let frame):
                switch frame {
                case .string(let text):  self.handle(text: text)
                case .data(let data):
                    if let text = String(data: data, encoding: .utf8) { self.handle(text: text) }
                @unknown default: break
                }
                // Keep the loop alive for the next message
                self.receiveNext()
            }
        }
    }

    /// Decode an incoming frame and fire the callback on the main queue.
    private func handle(text: String) {
        guard let data = text.data(using: .utf8) else { return }

        struct Envelope: Decodable {
            let type: String
            let message: BorrowerChatMessage?
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { container -> Date in
            let str = try container.singleValueContainer().decode(String.self)
            // Try ISO8601 with fractional seconds first, then without, then a legacy format
            let iso = ISO8601DateFormatter()
            iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let d = iso.date(from: str) { return d }
            iso.formatOptions = [.withInternetDateTime]
            if let d = iso.date(from: str) { return d }
            let fmt = DateFormatter()
            fmt.locale   = Locale(identifier: "en_US_POSIX")
            fmt.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
            if let d = fmt.date(from: str) { return d }
            throw DecodingError.dataCorruptedError(
                in: try container.singleValueContainer(),
                debugDescription: "Unrecognised date format: \(str)"
            )
        }

        do {
            let env = try decoder.decode(Envelope.self, from: data)
            if env.type == "new_message", let msg = env.message {
                DispatchQueue.main.async { [weak self] in
                    self?.onMessageReceived?(msg)
                }
            }
        } catch {
            print("ChatWS [\(applicationId)]: Decode error — \(error)")
        }
    }

    private func sendFrame<T: Encodable>(_ value: T) {
        do {
            let json = try JSONEncoder().encode(value)
            guard let str = String(data: json, encoding: .utf8) else { return }
            task?.send(.string(str)) { error in
                if let error {
                    print("ChatWS: Send error — \(error.localizedDescription)")
                }
            }
        } catch {
            print("ChatWS: Encode error — \(error)")
        }
    }

    private func scheduleReconnect() {
        guard !isStopped else { return }
        cancelReconnect()
        let work = DispatchWorkItem { [weak self] in
            guard let self, !self.isStopped else { return }
            print("ChatWS [\(self.applicationId)]: Reconnecting…")
            self.connect()
        }
        reconnectTimer = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: work)
    }

    private func cancelReconnect() {
        reconnectTimer?.cancel()
        reconnectTimer = nil
    }

    /// Builds  ws://host:port/api/v1/chat?token=...
    private func buildWebSocketURL() -> URL? {
        var base = NetworkService.shared.baseURL.absoluteString   // http://localhost:3000/api/v1
        if base.hasSuffix("/") { base.removeLast() }
        base = base
            .replacingOccurrences(of: "https://", with: "wss://")
            .replacingOccurrences(of: "http://",  with: "ws://")
        // base is now  ws://localhost:3000/api/v1
        // backend WS path is /api/v1/chat  → append /chat
        let token = TokenManager.shared.accessToken ?? ""
        let encoded = token.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return URL(string: "\(base)/chat?token=\(encoded)")
    }
}
