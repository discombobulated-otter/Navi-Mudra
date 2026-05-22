// ApplicationStatusCard.swift
// lms

import SwiftUI

struct ApplicationStatusCard: View {
    let application: LoanApplication
    private var statusLabel: String {
        switch application.status {
        case .submitted:   return "Submitted"
        case .underReview: return "Under Review"
        case .approved:    return "Approved"
        case .rejected:    return "Rejected"
        case .draft:       return "Draft"
        default:           return application.status.rawValue.capitalized
        }
    }
    private var statusColor: Color {
        switch application.status {
        case .approved:    return AppTheme.Colors.success
        case .rejected:    return AppTheme.Colors.danger
        case .underReview: return AppTheme.Colors.warning
        default:           return AppTheme.Colors.primary
        }
    }
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(application.loanType.rawValue.capitalized) Loan · \(statusLabel)")
                    .font(.system(size: 13, weight: .semibold)).foregroundColor(AppTheme.Colors.textPrimary)
                Text("₹\(Int(application.requestedAmount).formatted()) · \(application.tenureMonths) months")
                    .font(.system(size: 12)).foregroundColor(AppTheme.Colors.textSecondary)
            }
            Spacer()
            Circle().fill(statusColor).frame(width: 10, height: 10)
        }
        .cardStyle()
    }
}
