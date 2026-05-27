// KYCStatusBanner.swift
// lms

import SwiftUI

struct KYCStatusBanner: View {
    let status: KYCProfileStatus
    private var config: (icon: String, message: String, tint: Color, border: Color) {
        switch status {
        case .pending:
            return ("exclamationmark.circle",
                    "KYC pending — upload documents to unlock loans.",
                    AppTheme.Colors.warning, Color(hex: "FFD466"))
        case .submitted:
            return ("clock.fill",
                    "KYC submitted — under review.",
                    AppTheme.Colors.primary, AppTheme.Colors.primary.opacity(0.4))
        case .reuploadRequired:
            return ("arrow.up.doc",
                    "Some documents need re-upload. Tap to view.",
                    AppTheme.Colors.danger, AppTheme.Colors.danger.opacity(0.4))
        case .rejected:
            return ("xmark.shield",
                    "KYC rejected. Please contact support.",
                    AppTheme.Colors.danger, AppTheme.Colors.danger.opacity(0.4))
        default:
            return ("checkmark.circle", "", .clear, .clear)
        }
    }
    var body: some View {
        let c = config
        HStack(spacing: 10) {
            Image(systemName: c.icon).foregroundColor(c.tint).font(.system(size: 18))
            Text(c.message).font(.system(size: 12, weight: .semibold)).foregroundColor(c.tint)
            Spacer()
            if status != .submitted {
                Image(systemName: "chevron.right").foregroundColor(c.tint).font(.system(size: 13))
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
//        .background(Color.white)
		.glassEffect(.clear.interactive(), in: RoundedRectangle(cornerRadius: 34))

        .overlay(RoundedRectangle(cornerRadius: AppTheme.Radius.pill).stroke(c.border, lineWidth: 1.5))
        .cornerRadius(AppTheme.Radius.pill)
    }
}
