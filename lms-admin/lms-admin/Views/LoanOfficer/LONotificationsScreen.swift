import SwiftUI

// MARK: - LO Notifications Screen
// Displays notifications fetched from the API.
// When this screen appears, all notifications are marked as read
// so the red badge dot on the dashboard bell disappears.

struct LONotificationsScreen: View {
    @Environment(\.dismiss) private var dismiss
    var notificationViewModel: LONotificationAPIViewModel

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                if notificationViewModel.isLoading && notificationViewModel.notifications.isEmpty {
                    VStack(spacing: 16) {
                        ProgressView()
                            .padding(.top, 60)
                        Text("Loading notifications…")
                            .font(AppTheme.Font.subhead)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                } else if notificationViewModel.notifications.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "bell.slash")
                            .font(.system(size: 48))
                            .foregroundColor(AppTheme.Colors.textSecondary.opacity(0.5))
                        Text("No Notifications")
                            .font(AppTheme.Font.title3)
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Text("You're all caught up!")
                            .font(AppTheme.Font.body)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 60)
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(notificationViewModel.notifications) { item in
                            notificationRow(item)
                        }
                    }
                    .padding()
                }
            }
            .background(AppTheme.Colors.background)
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                // Load full notification list
                await notificationViewModel.loadNotifications()
                // Mark all as read — red dot disappears
                await notificationViewModel.markAllAsRead()
            }
        }
    }

    @ViewBuilder
    func notificationRow(_ item: LOServerNotification) -> some View {
        let (icon, statusColor) = iconAndColor(for: item.type)

        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.1))
                    .frame(width: 44, height: 44)
                Image(systemName: icon)
                    .foregroundColor(statusColor)
                    .font(.subheadline)
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(item.title)
                        .font(AppTheme.Font.body.bold())
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Spacer()
                    if let date = item.createdAt {
                        Text(relativeTime(date))
                            .font(AppTheme.Font.caption)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                }
                Text(item.message)
                    .font(AppTheme.Font.subhead)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    .lineLimit(2)
            }
        }
        .padding()
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
    }

    // Map notification type string to icon and color
    func iconAndColor(for type: String) -> (String, Color) {
        switch type.lowercased() {
        case "emi_reminder":
            return ("exclamationmark.triangle.fill", AppTheme.Colors.warning)
        case "loan_update":
            return ("arrow.triangle.2.circlepath", AppTheme.Colors.primary)
        case "approval":
            return ("checkmark.circle.fill", AppTheme.Colors.success)
        case "rejection":
            return ("xmark.circle.fill", AppTheme.Colors.danger)
        case "disbursement":
            return ("banknote.fill", AppTheme.Colors.primary)
        default:
            return ("bell.fill", AppTheme.Colors.primary)
        }
    }

    func relativeTime(_ date: Date) -> String {
        let s = Date().timeIntervalSince(date)
        if s < 60     { return "Just now" }
        if s < 3600   { return "\(Int(s / 60))m ago" }
        if s < 86400  { return "\(Int(s / 3600))h ago" }
        let days = Int(s / 86400)
        if days == 1  { return "Yesterday" }
        return "\(days) days ago"
    }
}
