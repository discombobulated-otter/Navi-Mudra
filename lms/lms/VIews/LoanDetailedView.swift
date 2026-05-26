//
//  LoanDetailedView.swift
//  lms
//
//  Created by Sumit Kumar on 21/05/26.
//

import SwiftUI

struct LoanDetailView: View {

    var viewModel: BorrowerViewModel
    @Environment(\.dismiss) private var dismiss

    private var session: BorrowerSession { viewModel.session }

    private var activeLoans: [ActiveLoan] {
        session.activeLoans.filter { $0.loanStatus == .active }
    }

    private var totalOutstanding: Double {
        activeLoans.reduce(0) { $0 + $1.totalOutstandingAmount }
    }

    private var totalDisbursed: Double {
        activeLoans.reduce(0) { loan, acc in
            loan + (session.applications.first { $0.id == acc.applicationId }?.requestedAmount ?? 0)
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {

                // ── Summary hero
                SummaryHeroCard(
                    loanCount:        activeLoans.count,
                    totalOutstanding: totalOutstanding,
                    totalDisbursed:   totalDisbursed
                )

                // ── Per-loan cards
                if activeLoans.isEmpty {
                    EmptyLoansView()
                } else {
                    ForEach(activeLoans) { loan in
                        NavigationLink {
                            IndividualLoanDetailedView(loanId: loan.id, viewModel: viewModel)
                        } label: {
                            LoanCard(
                                loan:        loan,
                                application: session.applications.first { $0.id == loan.applicationId }
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .navigationTitle("My Loans")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Summary Hero Card
private struct SummaryHeroCard: View {
    let loanCount:        Int
    let totalOutstanding: Double
    let totalDisbursed:   Double

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // Top: outstanding + loan count badge
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("TOTAL OUTSTANDING")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.75))
                        .kerning(1)
                    Text("₹\(Int(totalOutstanding).formatted())")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(.white)
                }
                Spacer()
                // Loan count badge
                VStack(spacing: 2) {
                    Text("\(loanCount)")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)
                    Text(loanCount == 1 ? "Active Loan" : "Active Loans")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white.opacity(0.75))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.15))
                .cornerRadius(14)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 16)

            // Divider
            Rectangle().fill(Color.white.opacity(0.15)).frame(height: 1)

            // Bottom: total disbursed
            HStack(spacing: 6) {
                Image(systemName: "arrow.down.circle.fill")
                    .font(.system(size: 14))
                    .foregroundColor(.white.opacity(0.75))
                Text("Total Disbursed:")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.75))
                Text("₹\(Int(totalDisbursed).formatted())")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .background(AppTheme.Colors.primary)
        .cornerRadius(AppTheme.Radius.large)
    }
}

// MARK: - Individual Loan Card
private struct LoanCard: View {
    let loan:        ActiveLoan
    let application: LoanApplication?

    private var loanTypeName: String {
        (application?.loanType.rawValue.capitalized ?? "Loan") + " Loan"
    }

    private var disbursedAmount: Double { loan.disbursedAmount }

    private var interestRate: Double { application?.interestRate ?? 0 }

    private var tenureMonths: Int { application?.tenureMonths ?? loan.emiSchedule.count }

    private var progressFraction: Double {
        guard loan.emiSchedule.count > 0 else { return 0 }
        return Double(loan.totalEMIsPaid) / Double(loan.emiSchedule.count)
    }

    private var disbursedDateStr: String {
        let f = DateFormatter(); f.dateFormat = "MMM yyyy"
        return f.string(from: loan.disbursedDate)
    }

    private var closureDateStr: String {
        guard let d = loan.expectedClosureDate else { return "—" }
        let f = DateFormatter(); f.dateFormat = "MMM yyyy"
        return f.string(from: d)
    }

    private var totalRepaid: Double { loan.totalRepaidAmount }

    // Next due EMI
    private var nextEMI: EMIEntry? { loan.nextDueEMI }

    private var nextEMIDateStr: String {
        guard let e = nextEMI else { return "—" }
        let f = DateFormatter(); f.dateFormat = "MMM d"
        return f.string(from: e.dueDate)
    }

    private var daysLeft: Int {
        guard let e = nextEMI else { return 0 }
        return max(0, Calendar.current.dateComponents([.day], from: Date(), to: e.dueDate).day ?? 0)
    }

    var body: some View {
        VStack(spacing: 0) {

            // ── Header row: loan type + status badge
            HStack(alignment: .center) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(AppTheme.Colors.primaryLight)
                            .frame(width: 38, height: 38)
                        Image(systemName: iconForType(application?.loanType))
                            .font(.system(size: 17))
                            .foregroundColor(AppTheme.Colors.primary)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(loanTypeName)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Text("Since \(disbursedDateStr)")
                            .font(.system(size: 11))
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                }
                Spacer()
                StatusBadge(status: loan.loanStatus)
            }
            .padding(.horizontal, 18)
            .padding(.top, 18)
            .padding(.bottom, 14)

            // ── Key metrics row
            HStack(spacing: 0) {
                MetricCell(label: "OUTSTANDING",  value: "₹\(Int(loan.totalOutstandingAmount).formatted())")
                divider
                MetricCell(label: "DISBURSED",    value: "₹\(Int(disbursedAmount).formatted())")
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 16)


            // ── Next EMI chip
            if let emi = nextEMI {
                Rectangle().fill(AppTheme.Colors.background).frame(height: 1)

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(emi.isOverdue ? "EMI Overdue" : "Next EMI")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(emi.isOverdue
                                             ? AppTheme.Colors.danger
                                             : AppTheme.Colors.textSecondary)
                        Text("₹\(Int(emi.totalAmountDue).formatted())")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Text(emi.isOverdue
                             ? "Was due \(nextEMIDateStr)"
                             : "\(nextEMIDateStr) · \(daysLeft) days left")
                            .font(.system(size: 11))
                            .foregroundColor(emi.isOverdue
                                             ? AppTheme.Colors.danger
                                             : AppTheme.Colors.textSecondary)
                    }
                    Spacer()
                    Button("Pay Now") {}
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(emi.isOverdue
                                    ? AppTheme.Colors.danger
                                    : AppTheme.Colors.primary)
                        .cornerRadius(AppTheme.Radius.pill)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
            }

            // ── Overdue warning
            if loan.hasOverdueEMIs {
                Rectangle().fill(AppTheme.Colors.background).frame(height: 1)
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(AppTheme.Colors.danger)
                    Text("\(loan.totalEMIsOverdue) overdue EMI\(loan.totalEMIsOverdue > 1 ? "s" : "") — pay immediately to avoid penalties.")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(AppTheme.Colors.danger)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.Colors.danger.opacity(0.06))
            }
        }
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.Radius.card)
        .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 4)
    }

    private var divider: some View {
        Rectangle()
            .fill(AppTheme.Colors.background)
            .frame(width: 1, height: 36)
    }

    private func iconForType(_ type: LoanType?) -> String {
        switch type {
        case .home:      return "house.fill"
        case .vehicle:   return "car.fill"
        case .education: return "graduationcap.fill"
        case .business:  return "briefcase.fill"
        case .gold:      return "crown.fill"
        default:         return "person.fill"
        }
    }
}

// MARK: - Status Badge
private struct StatusBadge: View {
    let status: ActiveLoanStatus
    private var label: String {
        switch status {
        case .active:  return "Active"
        case .closed:  return "Closed"
        case .prepaid: return "Prepaid"
        case .npa:     return "NPA"
        }
    }
    private var color: Color {
        switch status {
        case .active:  return AppTheme.Colors.success
        case .closed:  return AppTheme.Colors.textSecondary
        case .prepaid: return AppTheme.Colors.primary
        case .npa:     return AppTheme.Colors.danger
        }
    }
    var body: some View {
        Text(label)
            .font(.system(size: 11, weight: .bold))
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.12))
            .cornerRadius(20)
    }
}

// MARK: - Metric Cell
private struct MetricCell: View {
    let label: String; let value: String
    var body: some View {
        VStack(spacing: 3) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(AppTheme.Colors.textSecondary)
                .kerning(0.5)
            Text(value)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(AppTheme.Colors.textPrimary)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Empty state
private struct EmptyLoansView: View {
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "indianrupeesign.circle")
                .font(.system(size: 48))
                .foregroundColor(AppTheme.Colors.textSecondary.opacity(0.3))
            Text("No active loans")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(AppTheme.Colors.textPrimary)
            Text("Your active loans will appear here once a loan is disbursed.")
                .font(.system(size: 13))
                .foregroundColor(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(40)
        .frame(maxWidth: .infinity)
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.Radius.card)
    }
}

// MARK: - Previews
#Preview("Active Loan User") {
    NavigationStack {
        LoanDetailView(viewModel: .previewActiveLoanUser)
    }
}

#Preview("New User — No Loans") {
    NavigationStack {
        LoanDetailView(viewModel: .previewNewUser)
    }
}

#Preview("Multiple Loans") {
    NavigationStack {
        LoanDetailView(viewModel: .previewMultiLoan)
    }
}
