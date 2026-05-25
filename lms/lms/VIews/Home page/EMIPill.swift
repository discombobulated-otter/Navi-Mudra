// EMIPill.swift
// lms

import SwiftUI

struct EMIPill: View {
    let loan: ActiveLoan
    var body: some View {
        HStack {
            Image(systemName: "indianrupeesign.circle.fill")
                .foregroundColor(AppTheme.Colors.primary)
            Text("\(loan.totalEMIsPaid) of \(loan.emiSchedule.count) EMIs Paid")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(AppTheme.Colors.textPrimary)
            Spacer()
            Text(String(format: "%.0f%%",
                        Double(loan.totalEMIsPaid) / Double(max(1, loan.emiSchedule.count)) * 100))
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(AppTheme.Colors.primary)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.Radius.pill)
    }
}
