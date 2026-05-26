// LoanSlidingCards.swift
// lms
//
// Horizontal scrolling cards shown below the Hero card on HomeView.
// Each card shows one active loan with its key details.
// Tapping a card navigates to IndividualLoanDetailedView.

import SwiftUI

struct LoanSlidingCards: View {

    let session:     BorrowerSession
    var onTapLoan:   (ActiveLoan) -> Void = { _ in }

    private var activeLoans: [ActiveLoan] {
        session.activeLoans.filter { $0.loanStatus == .active }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {

            // Section header
            HStack {
                SectionLabel(text: "My Loans")
                Spacer()
                if activeLoans.count > 1 {
                    NavigationLink {
                        LoanDetailView(viewModel: placeholderVM)
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(AppTheme.Colors.primary)
                    }
                }
            }

            if activeLoans.isEmpty {
                NoLoanPlaceholder()
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(activeLoans) { loan in
                            NavigationLink(value: loan.id) {
                                LoanSlideCard(
                                    loan:        loan,
                                    application: session.applications.first { $0.id == loan.applicationId }
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 1)   // prevent shadow clip
                    .padding(.vertical, 4)
                }
            }
        }
    }

    // Placeholder ViewModel only used for the NavigationLink destination —
    // replace with the real injected viewModel in production.
    private var placeholderVM: BorrowerViewModel {
        .previewActiveLoanUser
    }
}

// MARK: - Individual Loan Slide Card
private struct LoanSlideCard: View {
    let loan:        ActiveLoan
    let application: LoanApplication?

    private var loanTypeName: String {
        (application?.loanType.rawValue.capitalized ?? "Loan") + " Loan"
    }

    private var loanTypeIcon: String {
        switch application?.loanType {
        case .home:      return "house.fill"
        case .vehicle:   return "car.fill"
        case .education: return "graduationcap.fill"
        case .business:  return "briefcase.fill"
        case .gold:      return "crown.fill"
        default:         return "person.fill"
        }
    }

    private var loanIconBg: Color {
        switch application?.loanType {
        case .home:      return Color(hex: "EDE8FD")
        case .vehicle:   return Color(hex: "E3F9ED")
        case .education: return Color(hex: "FFE8D6")
        case .business:  return Color(hex: "E8F2FF")
        default:         return Color(hex: "EDE8FD")
        }
    }

    private var loanIconFg: Color {
        switch application?.loanType {
        case .home:      return Color(hex: "7E58F4")
        case .vehicle:   return Color(hex: "1A9A52")
        case .education: return Color(hex: "C05010")
        case .business:  return Color(hex: "185FA5")
        default:         return Color(hex: "7E58F4")
        }
    }

    private var disbursedAmountStr: String {
        "₹\(Int(loan.disbursedAmount).formatted())"
    }

    private var outstandingStr: String {
        "₹\(Int(loan.totalOutstandingAmount).formatted())"
    }

    private var interestRateStr: String {
        guard let rate = application?.interestRate else { return "—" }
        return String(format: "%.1f%%", rate)
    }

    private var tenureStr: String {
        guard let t = application?.tenureMonths else { return "—" }
        return "\(t) mo"
    }

    private var progressFraction: Double {
        guard loan.emiSchedule.count > 0 else { return 0 }
        return Double(loan.totalEMIsPaid) / Double(loan.emiSchedule.count)
    }

    private var nextEMIStr: String {
        guard let next = loan.nextDueEMI else { return "No due EMI" }
        let f = DateFormatter(); f.dateFormat = "MMM d"
        return "₹\(Int(next.amount).formatted()) due \(f.string(from: next.dueDate))"
    }

    private var isOverdue: Bool { loan.hasOverdueEMIs }

    private var loanIdShort: String {
        "REQ-\(loan.id.uuidString.prefix(4).uppercased())"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // ── Header row: REQ ID + risk badge
            HStack(alignment: .center) {
                Text(loanIdShort)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(AppTheme.Colors.textSecondary)

                Spacer()

                if isOverdue {
                    Text("OVERDUE")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(Color(hex: "C0392B"))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color(hex: "FFE8E8"))
                        .cornerRadius(20)
                } else {
                    Text("ACTIVE")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(Color(hex: "0D7A3E"))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color(hex: "E3F9ED"))
                        .cornerRadius(20)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 10)

            // ── Loan type + outstanding amount
            HStack(alignment: .center, spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(loanIconBg)
                        .frame(width: 36, height: 36)
                    Image(systemName: loanTypeIcon)
                        .font(.system(size: 16))
                        .foregroundColor(loanIconFg)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(loanTypeName)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    Text(outstandingStr)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(AppTheme.Colors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 14)

            // ── Divider
            Rectangle()
                .fill(AppTheme.Colors.background)
                .frame(height: 1)

            // ── Key metrics row
            HStack(spacing: 0) {
                MiniMetric(label: "DISBURSED",  value: disbursedAmountStr)
                Rectangle().fill(AppTheme.Colors.background).frame(width: 1, height: 28)
                MiniMetric(label: "RATE",       value: interestRateStr)
                Rectangle().fill(AppTheme.Colors.background).frame(width: 1, height: 28)
                MiniMetric(label: "TENURE",     value: tenureStr)
            }
            .padding(.vertical, 12)

            // ── Divider
            Rectangle()
                .fill(AppTheme.Colors.background)
                .frame(height: 1)

            // ── EMI progress bar
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("\(loan.totalEMIsPaid) of \(loan.emiSchedule.count) EMIs paid")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    Spacer()
                    Text(String(format: "%.0f%%", progressFraction * 100))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(AppTheme.Colors.primary)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(AppTheme.Colors.background)
                            .frame(height: 6)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.primary)
                            .frame(width: geo.size.width * CGFloat(progressFraction), height: 6)
                    }
                }
                .frame(height: 6)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            // ── Divider
            Rectangle()
                .fill(AppTheme.Colors.background)
                .frame(height: 1)

            // ── Next EMI + CTA row
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(isOverdue ? "Overdue EMI" : "Next EMI")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.textSecondary)
                    Text(nextEMIStr)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(AppTheme.Colors.textPrimary)
                }
                Spacer()
                Button("Pay Now") {}
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.primary)
                    .cornerRadius(AppTheme.Radius.pill)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.Radius.card)
        .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 3)
        .frame(width: 280)  // fixed width so cards peek on scroll
    }
}

// MARK: - Mini metric cell inside card
private struct MiniMetric: View {
    let label: String; let value: String
    var body: some View {
        VStack(spacing: 3) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(AppTheme.Colors.textSecondary)
                .kerning(0.4)
            Text(value)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(AppTheme.Colors.textPrimary)
                .minimumScaleFactor(0.8)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - No loan placeholder card
private struct NoLoanPlaceholder: View {
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "indianrupeesign.circle")
                .font(.system(size: 28))
                .foregroundColor(AppTheme.Colors.primary.opacity(0.4))
            VStack(alignment: .leading, spacing: 3) {
                Text("No active loans")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text("Apply for a loan to see it here.")
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
            Spacer()
        }
        .padding(16)
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.Radius.card)
    }
}

// MARK: - Preview
#Preview("Active Loan") {
    ScrollView {
        LoanSlidingCards(session: MockData.activeLoanSession)
            .padding()
    }
    .background(AppTheme.Colors.background)
}

#Preview("Multiple Loans") {
    ScrollView {
        LoanSlidingCards(session: MockData.multiLoanSession)
            .padding()
    }
    .background(AppTheme.Colors.background)
}
