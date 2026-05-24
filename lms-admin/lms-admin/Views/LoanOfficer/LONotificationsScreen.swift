import SwiftUI

// MARK: - LO Notifications Screen
// Ported from the loan officer team's NotificationsScreen.swift.

struct LONotificationItem: Identifiable {
    let id          = UUID()
    let title: String
    let message: String
    let timestamp: String
    let icon: String
    let statusColor: Color
}

struct LONotificationsScreen: View {
    @Environment(\.dismiss) private var dismiss

    let notifications: [LONotificationItem] = [
        LONotificationItem(title: "EMI Overdue",
                           message: "EMI of ₹8,500 due in 3 days. Pay before June 5 to avoid penalty.",
                           timestamp: "Today - 8:00 AM",
                           icon: "exclamationmark.triangle.fill",
                           statusColor: AppTheme.Colors.warning),
        LONotificationItem(title: "EMI Payment Received",
                           message: "EMI of ₹8,500 received for May 2026. Receipt #8 generated.",
                           timestamp: "May 4 - 11:30 AM",
                           icon: "checkmark.circle.fill",
                           statusColor: AppTheme.Colors.success),
        LONotificationItem(title: "EMI Payment Received",
                           message: "EMI of ₹8,500 received for Apr 2026. Receipt #7 generated.",
                           timestamp: "Apr 5 - 10:15 AM",
                           icon: "checkmark.circle.fill",
                           statusColor: AppTheme.Colors.success),
        LONotificationItem(title: "Loan Disbursed",
                           message: "Loan disbursed. ₹3,00,000 credited to borrower account LN-2025-0029.",
                           timestamp: "Nov 15, 2025",
                           icon: "banknote.fill",
                           statusColor: AppTheme.Colors.primary),
    ]

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 10) {
                    ForEach(notifications) { item in
                        HStack(alignment: .top, spacing: 14) {
                            ZStack {
                                Circle()
                                    .fill(item.statusColor.opacity(0.1))
                                    .frame(width: 44, height: 44)
                                Image(systemName: item.icon)
                                    .foregroundColor(item.statusColor)
                                    .font(.subheadline)
                            }
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(item.title)
                                        .font(AppTheme.Font.body.bold())
                                        .foregroundColor(AppTheme.Colors.textPrimary)
                                    Spacer()
                                    Text(item.timestamp)
                                        .font(AppTheme.Font.caption)
                                        .foregroundColor(AppTheme.Colors.textSecondary)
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
                }
                .padding()
            }
            .background(AppTheme.Colors.background)
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

#Preview { LONotificationsScreen() }
