import SwiftUI

// MARK: - Loan Officer Notification API ViewModel
// Manages notification fetching, unread count tracking, and mark-as-read behavior.
// The red dot on the bell icon is driven by `unreadCount > 0`.
// When the user views the notifications sheet, all are marked as read (dot disappears).
// When new notifications arrive from the server, the dot reappears.

@Observable
class LONotificationAPIViewModel {
    var notifications: [LOServerNotification] = []
    var unreadCount: Int = 0
    var isLoading = false
    var errorMessage: String? = nil
    
    /// Whether the notification badge (red dot) should be shown
    var hasUnread: Bool { unreadCount > 0 }
    
    // MARK: - Fetch Notifications
    
    func loadNotifications() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let response: [LOServerNotification] = try await NetworkService.shared.request(
                path: "notifications"
            )
            self.notifications = response
            self.unreadCount = response.filter { !$0.isRead }.count
            
            setupWebSocket()
        } catch {
            self.errorMessage = "Failed to load notifications: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    private func setupWebSocket() {
        WebSocketManager.shared.onNewNotification = { [weak self] payload in
            if let data = try? JSONSerialization.data(withJSONObject: payload),
               let newNotif = try? JSONDecoder().decode(LOServerNotification.self, from: data) {
                
                if !(self?.notifications.contains(where: { $0.id == newNotif.id }) ?? false) {
                    self?.notifications.insert(newNotif, at: 0)
                    self?.unreadCount += 1
                }
            }
        }
        WebSocketManager.shared.connect()
    }
    
    // MARK: - Fetch Unread Count Only (lightweight polling)
    
    func refreshUnreadCount() async {
        do {
            let response: LOUnreadCountResponse = try await NetworkService.shared.request(
                path: "notifications/unread-count"
            )
            self.unreadCount = response.count
        } catch {
            // Silently fail for polling — don't overwrite existing state
        }
    }
    
    // MARK: - Mark All As Read
    
    func markAllAsRead() async {
        guard unreadCount > 0 else { return }
        
        do {
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "notifications/read-all",
                method: "PUT"
            )
            // Update local state immediately
            self.unreadCount = 0
            for i in notifications.indices {
                notifications[i].isRead = true
            }
        } catch {
            self.errorMessage = "Failed to mark notifications as read: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Mark Single As Read
    
    func markAsRead(id: String) async {
        do {
            let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                path: "notifications/\(id)/read",
                method: "PUT"
            )
            // Update local state
            if let idx = notifications.firstIndex(where: { $0.id == id && !$0.isRead }) {
                notifications[idx].isRead = true
                self.unreadCount = max(0, self.unreadCount - 1)
            }
        } catch {
            // Silently fail for individual mark
        }
    }
}

// MARK: - Server Response Models

struct LOServerNotification: Codable, Identifiable {
    let id: String
    let recipientId: String
    let type: String
    let title: String
    let message: String
    var isRead: Bool
    let readAt: Date?
    let actionUrl: String?
    let createdAt: Date?
}

struct LOUnreadCountResponse: Codable {
    let count: Int
}
