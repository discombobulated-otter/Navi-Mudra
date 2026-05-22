// FeaturesGrid.swift
// lms

import SwiftUI

struct FeaturesGrid: View {
    let session: BorrowerSession
    private struct FeatureItem: Identifiable {
        let id = UUID()
        let icon: String; let label: String
        let iconBg: String; let iconFg: String
        let requiresKYC: Bool
    }
    private let items: [FeatureItem] = [
        FeatureItem(icon: "doc.badge.plus",  label: "Apply a Loan", iconBg: "EDE8FD", iconFg: "7E58F4", requiresKYC: true),
        FeatureItem(icon: "creditcard.fill", label: "Pay EMI",       iconBg: "E3F9ED", iconFg: "1A9A52", requiresKYC: true),
        FeatureItem(icon: "chart.bar.fill",  label: "EMI Schedule",  iconBg: "FFF8DC", iconFg: "B8860B", requiresKYC: false),
        FeatureItem(icon: "bell.fill",       label: "Alerts",        iconBg: "FFE8D6", iconFg: "C05010", requiresKYC: false)
    ]
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(items) { item in
                VStack(alignment: .leading, spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color(hex: item.iconBg))
                            .frame(width: 44, height: 44)
                        Image(systemName: item.icon)
                            .font(.system(size: 20)).foregroundColor(Color(hex: item.iconFg))
                    }
                    Text(item.label)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(AppTheme.Colors.textPrimary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()
                .opacity(item.requiresKYC && !session.canApplyForLoan ? 0.45 : 1.0)
            }
        }
    }
}
