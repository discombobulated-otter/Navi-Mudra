// NotificationsView.swift
// lms
//
// Pushed from HomeView when the bell icon is tapped.
// Reads from BorrowerSession.notifications — no local data or hardcoding.
// Handles all BorrowerNotification.NotificationType cases.

import SwiftUI

struct NotificationsView: View {

    var viewModel: BorrowerViewModel

    private var notifications: [BorrowerNotification] {
        viewModel.session.notifications.sorted { $0.createdAt > $1.createdAt }
    }

    private var unreadCount: Int {
        viewModel.session.unreadNotificationCount
    }

    var body: some View {
        ScrollView {
            if notifications.isEmpty {
                VStack(spacing: 12) {
                    Spacer(minLength: 100)
                    Image(systemName: "bell.slash")
                        .font(.system(size: 40))
                        .foregroundColor(AppTheme.Colors.textSecondary.opacity(0.4))
                        .accessibilityHidden(true)
                    Text("No notifications yet")
                        .font(.subheadline.bold())
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Text("We'll notify you about EMI dues,\napplication updates, and more.")
                        .font(.footnote)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .multilineTextAlignment(.center)
                    Spacer(minLength: 100)
                }
                .frame(maxWidth: .infinity)
            } else {
                VStack(alignment: .leading, spacing: 12) {

                    // Unread count header
                    if unreadCount > 0 {
                        HStack {
                            Text("\(unreadCount) unread")
                                .font(.caption.bold())
                                .foregroundColor(AppTheme.Colors.primary)
                                .accessibilityLabel("\(unreadCount) unread notifications")
                            Spacer()
                            Button("Mark all read") {
                                Task {
                                    for notif in notifications where !notif.isRead {
                                        try? await viewModel.markNotificationAsRead(notif.id)
                                    }
                                }
                            }
                            .font(.caption.bold())
                            .foregroundColor(AppTheme.Colors.primary)
                        }
                        .padding(.horizontal, 16)
                    }

                    // Notification list grouped by card
                    VStack(spacing: 0) {
                        ForEach(notifications) { notif in
                            NotificationRow(notification: notif) {
                                Task { try? await viewModel.markNotificationAsRead(notif.id) }
                            }
                            if notif.id != notifications.last?.id {
                                Divider().padding(.horizontal, 16)
                            }
                        }
                    }
                    .background(AppTheme.Colors.surface)
                    .cornerRadius(AppTheme.Radius.large)
                    .padding(.horizontal, 16)
                }
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            // Fetch fresh notifications from server
            await viewModel.fetchNotifications()
            
            // Auto mark-all-read on view appear
            for notif in notifications where !notif.isRead {
                try? await viewModel.markNotificationAsRead(notif.id)
            }
        }
    }
}

// MARK: - Notification Row
private struct NotificationRow: View {
    let notification: BorrowerNotification
    let onTap: () -> Void

    // Icon + colors derived from NotificationType — covers all enum cases
    private var iconName: String {
        switch notification.type {
        case .general:      return "info.circle.fill"
        case .emiReminder:  return "bell.fill"
        case .loanUpdate:   return "magnifyingglass.circle.fill"
        case .approval:     return "checkmark.circle.fill"
        case .rejection:    return "xmark.circle.fill"
        case .disbursement: return "banknote.fill"
        }
    }

    private var iconBg: Color {
        switch notification.type {
        case .rejection:
            return AppTheme.Colors.warningLight
        case .approval, .disbursement, .emiReminder:
            return AppTheme.Colors.successLight
        default:
            return AppTheme.Colors.primaryLight
        }
    }

    private var iconFg: Color {
        switch notification.type {
        case .rejection:
            return AppTheme.Colors.danger
        case .approval, .disbursement, .emiReminder:
            return AppTheme.Colors.success
        default:
            return AppTheme.Colors.primary
        }
    }

    private var timeLabel: String {
        let diff = Calendar.current.dateComponents([.minute, .hour, .day], from: notification.createdAt, to: Date())
        if let day = diff.day, day > 1 {
            let f = DateFormatter(); f.dateFormat = "MMM d"
            return f.string(from: notification.createdAt)
        } else if let day = diff.day, day == 1 {
            return "Yesterday"
        } else if let hour = diff.hour, hour > 0 {
            let f = DateFormatter(); f.dateFormat = "h:mm a"
            return "Today · \(f.string(from: notification.createdAt))"
        } else if let min = diff.minute, min > 0 {
            return "\(min)m ago"
        } else {
            return "Just now"
        }
    }

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(iconBg)
                        .frame(width: 40, height: 40)
                    Image(systemName: iconName)
                        .font(.system(size: 16))
                        .foregroundColor(iconFg)
                }
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(notification.title)
                        .font(.footnote.weight(notification.isRead ? .semibold : .bold))
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Text(notification.message)
                        .font(.caption.weight(notification.isRead ? .regular : .medium))
                        .foregroundColor(notification.isRead ? AppTheme.Colors.textSecondary : AppTheme.Colors.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(timeLabel)
                        .font(.caption2)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .padding(.top, 2)
                }

                Spacer(minLength: 0)

                // Unread indicator dot
                if !notification.isRead {
                    Circle()
                        .fill(AppTheme.Colors.primary)
                        .frame(width: 8, height: 8)
                        .padding(.top, 4)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(notification.isRead ? AppTheme.Colors.surface : AppTheme.Colors.primaryLight.opacity(0.25))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(notification.title), \(notification.message)")
        .accessibilityValue("\(timeLabel), \(notification.isRead ? "Read" : "Unread")")
        .accessibilityHint("Marks notification as read")
    }
}

// MARK: - Previews
#Preview("With Notifications") {
    NavigationStack {
        NotificationsView(viewModel: .previewActiveLoanUser)
    }
}

#Preview("Empty") {
    NavigationStack {
        NotificationsView(viewModel: .previewNewUser)
    }
}

#Preview("KYC Reupload Alerts") {
    NavigationStack {
        NotificationsView(viewModel: .previewKYCReupload)
    }
}
