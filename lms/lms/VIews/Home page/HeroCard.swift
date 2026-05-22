// HeroCard.swift
// lms

import SwiftUI

struct HeroCard: View {
    let session:    BorrowerSession

    private var activeLoans: [ActiveLoan] {
        session.activeLoans.filter { $0.loanStatus == .active }
    }

    private var totalBalance: Double {
        activeLoans.reduce(0) { $0 + $1.totalOutstandingAmount }
    }

    private var totalDisbursed: Double {
        activeLoans.reduce(0) { $0 + $1.disbursedAmount }
    }

    private var totalRepaid: Double {
        activeLoans.reduce(0) { $0 + $1.totalRepaidAmount }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("TOTAL OUTSTANDING BALANCE")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white.opacity(0.85))
                .kerning(1.2)

            if !activeLoans.isEmpty {
                Text("₹\(Int(totalBalance).formatted())")
                    .font(.system(size: 42, weight: .black))
                    .foregroundColor(.white)
                Text("Across \(activeLoans.count) active \(activeLoans.count == 1 ? "loan" : "loans")")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.8))
                    .padding(.bottom, 6)
                HStack {
                    MetaItem(label: "TOTAL DISBURSED",
                             value: "₹\(Int(totalDisbursed).formatted())")
                    Divider().frame(height: 36).background(.white.opacity(0.25))
                    MetaItem(label: "TOTAL REPAID",
                             value: "₹\(Int(totalRepaid).formatted())")
                    Divider().frame(height: 36).background(.white.opacity(0.25))
                    MetaItem(label: "ACTIVE COUNT",
                             value: "\(activeLoans.count)")
                }
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.08))
                .cornerRadius(12)

                // Tap hint
                HStack(spacing: 4) {
                    Spacer()
                    Text("Tap to view details")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.7))
                }
                .padding(.top, 4)

            } else {
                Text("₹0")
                    .font(.system(size: 48, weight: .black))
                    .foregroundColor(.white)
                Text("No Active Loans")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white.opacity(0.85))
                Text("Once your loan is approved and disbursed, all details will appear here.")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.65))
                    .padding(.top, 4)
            }
        }
        .padding(26)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [AppTheme.Colors.primary, Color(hex: "5E37D2")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(AppTheme.Radius.large)
        .shadow(color: AppTheme.Colors.primary.opacity(0.3), radius: 12, x: 0, y: 6)
    }
}

struct MetaItem: View {
    let label: String; let value: String
    var body: some View {
        VStack(spacing: 4) {
            Text(label).font(.system(size: 9, weight: .bold)).foregroundColor(.white.opacity(0.7))
            Text(value).font(.system(size: 16, weight: .bold)).foregroundColor(.white)
        }.frame(maxWidth: .infinity)
    }
}
