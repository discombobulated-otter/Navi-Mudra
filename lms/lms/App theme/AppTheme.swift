// AppTheme.swift
// lms
//
// Design tokens for the LMS Borrower App.
// Add this file to: lms/lms/AppTheme.swift

import SwiftUI

// MARK: - Hex Color Extension
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - App Theme Namespace
enum AppTheme {

    // MARK: Colors
    enum Colors {
        /// Primary brand color (from Asset Catalog)
        static let primary       = Color("BrandPrimary")
        /// Page background color (from Asset Catalog)
        static let background    = Color("Background")
        /// Card / surface background color (from Asset Catalog)
        static let surface       = Color("Surface")
        /// Primary text color (from Asset Catalog)
        static let textPrimary   = Color("TextPrimary")
        /// Secondary text color (from Asset Catalog)
        static let textSecondary = Color("TextSecondary")
        /// Success semantic color (from Asset Catalog)
        static let success       = Color("Success")
        /// Warning semantic color (from Asset Catalog)
        static let warning       = Color("Warning")
        /// Danger semantic color (from Asset Catalog)
        static let danger        = Color("Danger")
        /// Light purple tint for card / icon backgrounds (from Asset Catalog)
        static let primaryLight  = Color("PrimaryLight")
        /// Light green tint (from Asset Catalog)
        static let successLight  = Color("SuccessLight")
        /// Light amber tint (from Asset Catalog)
        static let warningLight  = Color("WarningLight")
    }

    // MARK: Corner Radius
    enum Radius {
        static let small:  CGFloat = 10
        static let medium: CGFloat = 14
        static let large:  CGFloat = 20
        static let card:   CGFloat = 18
        static let pill:   CGFloat = 28
    }
}

// MARK: - Reusable Card Modifier
struct CardStyle: ViewModifier {
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(AppTheme.Colors.surface)
            .cornerRadius(AppTheme.Radius.card)
    }
}

extension View {
    func cardStyle(padding: CGFloat = 16) -> some View {
        modifier(CardStyle(padding: padding))
    }
}

// MARK: - Section Label
struct SectionLabel: View {
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(.caption2.bold())
            .foregroundColor(AppTheme.Colors.primary)
            .kerning(1.2)
    }
}
