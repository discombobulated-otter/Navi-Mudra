// ApplicationStatusCard.swift
// lms

import SwiftUI

struct ApplicationStatusCard: View {
    let application: LoanApplication
    private var isReturned: Bool {
        application.status == .draft && (application.officerRemarks != nil || application.managerRemarks != nil)
    }

    private var statusLabel: String {
        if isReturned { return "Returned for Changes" }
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
        if isReturned { return AppTheme.Colors.danger }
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
                    .font(.footnote.bold()).foregroundColor(isReturned ? AppTheme.Colors.danger : AppTheme.Colors.textPrimary)
                Text("₹\(Int(application.requestedAmount).formatted()) · \(application.tenureMonths) months")
                    .font(.caption).foregroundColor(AppTheme.Colors.textSecondary)
                
                if isReturned, let remarks = application.officerRemarks ?? application.managerRemarks {
                    Text("Remarks: \(remarks)")
                        .font(.caption2)
                        .foregroundColor(AppTheme.Colors.danger)
                        .padding(.top, 2)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    Text("Tap to review and resubmit →")
                        .font(.caption2.bold())
                        .foregroundColor(AppTheme.Colors.primary)
                        .padding(.top, 4)
                }
            }
            Spacer()
            Circle().fill(statusColor).frame(width: 10, height: 10)
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }
}
