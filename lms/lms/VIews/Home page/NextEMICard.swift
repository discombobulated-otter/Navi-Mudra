// NextEMICard.swift
// lms

import SwiftUI

struct NextEMICard: View {
    let emi: EMIEntry
    private var formattedDate: String {
        let f = DateFormatter(); f.dateFormat = "MMM d"; return f.string(from: emi.dueDate)
    }
    private var daysLeft: Int {
        max(0, Calendar.current.dateComponents([.day], from: Date(), to: emi.dueDate).day ?? 0)
    }
    private var isOverdue: Bool { emi.dueDate < Date() && emi.status != .paid }

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(isOverdue ? "EMI Overdue!" : "Next EMI due")
                    .font(.caption.bold())
                    .foregroundColor(isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.textPrimary)
                Text("₹ \(Int(emi.amount + emi.lateFee).formatted())")
                    .font(.title.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(isOverdue
                     ? "\(formattedDate) · Penalty: ₹\(Int(emi.lateFee).formatted())"
                     : "\(formattedDate) · \(daysLeft) days left")
                    .font(.caption2)
                    .foregroundColor(isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.textSecondary)
            }
            Spacer()
            Button("Pay Now") {}
                .font(.subheadline.bold())
                .foregroundColor(.white)
                .padding(.horizontal, 20).padding(.vertical, 12)
                .background(isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.primary)
                .cornerRadius(AppTheme.Radius.pill)
        }
        .cardStyle()
    }
}
