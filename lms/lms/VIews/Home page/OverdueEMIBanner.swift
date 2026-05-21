// OverdueEMIBanner.swift
// lms

import SwiftUI

struct OverdueEMIBanner: View {
    let count: Int; let totalAmount: Double
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(AppTheme.Colors.danger).font(.system(size: 18))
            VStack(alignment: .leading, spacing: 2) {
                Text("\(count) EMI\(count > 1 ? "s" : "") Overdue")
                    .font(.system(size: 12, weight: .bold)).foregroundColor(AppTheme.Colors.danger)
                Text("Total due: ₹\(Int(totalAmount).formatted()) (incl. penalties)")
                    .font(.system(size: 11)).foregroundColor(AppTheme.Colors.danger.opacity(0.8))
            }
            Spacer()
            Image(systemName: "chevron.right")
                .foregroundColor(AppTheme.Colors.danger).font(.system(size: 13))
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(Color.white)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.Radius.pill)
            .stroke(AppTheme.Colors.danger.opacity(0.5), lineWidth: 1.5))
        .cornerRadius(AppTheme.Radius.pill)
    }
}
