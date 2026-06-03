import Foundation

public final class WebSocketManager: NSObject, URLSessionWebSocketDelegate {
    public static let shared = WebSocketManager()
    
    private var webSocketTask: URLSessionWebSocketTask?
    private var urlSession: URLSession!
    
    // Replace http with ws for the WebSocket URL
    private var baseURLString: String {
        let httpURL = NetworkService.shared.baseURL.absoluteString
        return httpURL.replacingOccurrences(of: "http", with: "ws").replacingOccurrences(of: "/api/v1", with: "/ws")
    }
    
    // Add closure or notification center for new notifications
    public var onNewNotification: (([String: Any]) -> Void)?
    
    private override init() {
        super.init()
        let configuration = URLSessionConfiguration.default
        urlSession = URLSession(configuration: configuration, delegate: self, delegateQueue: OperationQueue())
    }
    
    public func connect() {
        guard let token = TokenManager.shared.accessToken,
              let url = URL(string: "\(baseURLString)?token=\(token)") else {
            print("WebSocketManager: Failed to construct URL or missing token")
            return
        }
        
        webSocketTask = urlSession.webSocketTask(with: url)
        webSocketTask?.resume()
        receiveMessage()
    }
    
    public func disconnect() {
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        webSocketTask = nil
    }
    
    private func receiveMessage() {
        webSocketTask?.receive { [weak self] result in
            switch result {
            case .failure(let error):
                print("WebSocketManager: Error receiving message: \(error)")
                // Reconnect logic could go here if needed
                
            case .success(let message):
                switch message {
                case .string(let text):
                    self?.handleIncomingText(text)
                case .data(let data):
                    print("WebSocketManager: Received binary data: \(data)")
                @unknown default:
                    break
                }
                
                // Continue listening
                self?.receiveMessage()
            }
        }
    }
    
    private func handleIncomingText(_ text: String) {
        guard let data = text.data(using: .utf8) else { return }
        
        do {
            if let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
               let event = json["event"] as? String,
               let payload = json["data"] as? [String: Any] {
                
                if event == "new_notification" {
                    print("WebSocketManager: Received new notification event")
                    DispatchQueue.main.async {
                        self.onNewNotification?(payload)
                    }
                }
            }
        } catch {
            print("WebSocketManager: Failed to parse WebSocket message: \(error)")
        }
    }
    
    // MARK: - URLSessionWebSocketDelegate
    public func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) {
        print("WebSocketManager: Connected")
    }
    
    public func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        print("WebSocketManager: Disconnected")
    }
}
