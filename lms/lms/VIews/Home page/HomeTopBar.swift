// HomeTopBar.swift
// lms

import SwiftUI

struct HomeTopBar: View {
    let greeting:    String
    let firstName:   String
    let lastName:    String
    let unreadCount: Int
    let onBell:      () -> Void
    let onProfile:   () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 0) {

            VStack(alignment: .leading, spacing: 1) {
                Text(greeting)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundColor(AppTheme.Colors.textSecondary)
                Text("\(firstName) \(lastName)")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(AppTheme.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 0) {
                Button(action: onBell) {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: "bell")
                            .font(.system(size: 18, weight: .regular))
                            .foregroundColor(AppTheme.Colors.textPrimary)
                            .frame(width: 44, height: 44)
                        if unreadCount > 0 {
                            ZStack {
                                Circle()
                                    .fill(Color.red)
                                    .frame(width: 17, height: 17)
                                Text("\(min(unreadCount, 9))")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white)
                            }
                            .offset(x: -3, y: 8)
                        }
                    }
                }
                .buttonStyle(.plain)

                Rectangle()
                    .fill(Color.gray.opacity(0.15))
                    .frame(width: 1, height: 22)

                Button(action: onProfile) {
                    Image(systemName: "person.circle")
                        .font(.system(size: 21, weight: .regular))
                        .foregroundColor(AppTheme.Colors.textPrimary)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
            }
            .background(AppTheme.Colors.surface)
            .clipShape(Capsule())
            .shadow(color: Color.black.opacity(0.07), radius: 8, x: 0, y: 2)
        }
        .padding(.top, 16)
        .padding(.bottom, 4)
    }
}
