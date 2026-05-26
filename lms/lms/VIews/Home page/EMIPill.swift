// EMIPill.swift
// lms

import SwiftUI

struct EMIPill: View {
    let totalEMIsPaid: Int
    let totalEMIs: Int
    
    var body: some View {
        HStack {
            Image(systemName: "indianrupeesign.circle.fill")
                .foregroundColor(AppTheme.Colors.primary)
            Text("\(totalEMIsPaid) of \(totalEMIs) EMIs Paid")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(AppTheme.Colors.textPrimary)
            Spacer()
            Text(String(format: "%.0f%%",
                        Double(totalEMIsPaid) / Double(max(1, totalEMIs)) * 100))
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(AppTheme.Colors.primary)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.Radius.pill)
    }
}
