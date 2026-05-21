// HomeView.swift
// lms

import SwiftUI

struct HomeView: View {

    var viewModel: BorrowerViewModel

    @State private var showNotifications = false
    @State private var showProfile       = false
    @State private var showLoanDetail    = false

    private var session:    BorrowerSession    { viewModel.session }
    private var profile:    BorrowerProfile?   { session.profile }
    private var activeLoan: ActiveLoan?        { session.activeLoans.first(where: { $0.loanStatus == .active }) }
    private var kycStatus:  KYCProfileStatus   { session.kycProfile?.overallStatus ?? .pending }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {

                    HomeTopBar(
                        greeting:    greetingText,
                        firstName:   profile?.firstName ?? "",
                        lastName:    profile?.lastName  ?? "",
                        unreadCount: session.unreadNotificationCount,
                        onBell:      { showNotifications = true },
                        onProfile:   { showProfile = true }
                    )

                    // ── Hero card — tappable, opens LoanDetailView
                    Button { showLoanDetail = true } label: {
                        HeroCard(session: session)
                    }
                    .buttonStyle(.plain)

                    if let loan = activeLoan {
                        EMIPill(loan: loan)
                        if let next = loan.nextDueEMI {
                            NextEMICard(emi: next)
                        }
                        let overdueEMIs = loan.emiSchedule.filter { $0.status == .overdue }
                        if !overdueEMIs.isEmpty {
                            OverdueEMIBanner(
                                count:       overdueEMIs.count,
                                totalAmount: overdueEMIs.reduce(0) { $0 + $1.amount + $1.lateFee }
                            )
                        }
                    }

                    if !session.isOnboardingComplete {
                        SetupProgressCard(session: session)
                    }

                    switch kycStatus {
                    case .pending, .submitted:    KYCStatusBanner(status: .pending)
                    case .reuploadRequired:       KYCStatusBanner(status: .reuploadRequired)
                    case .rejected:               KYCStatusBanner(status: .rejected)
                    default:                      EmptyView()
                    }

                    if let app = session.currentApplication {
                        ApplicationStatusCard(application: app)
                    }

                    SectionLabel(text: "Features")
                    FeaturesGrid(session: session)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationBarHidden(true)
            .navigationDestination(isPresented: $showLoanDetail) {
                LoanDetailView(viewModel: viewModel)
            }
            .navigationDestination(isPresented: $showNotifications) {
                NotificationsView(viewModel: viewModel)
            }
            .navigationDestination(isPresented: $showProfile) {
                ProfileView(viewModel: viewModel)
            }
        }
    }

    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:  return "Good Morning,"
        case 12..<17: return "Good Afternoon,"
        default:      return "Good Evening,"
        }
    }
}

// MARK: - Home Top Bar
private struct HomeTopBar: View {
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

// MARK: - Hero Card
private struct HeroCard: View {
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
        VStack(alignment: .leading, spacing: 6) {
            Text("TOTAL OUTSTANDING BALANCE")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white.opacity(0.8))
                .kerning(1)

            if !activeLoans.isEmpty {
                Text("₹\(Int(totalBalance).formatted())")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.white)
                Text("Across \(activeLoans.count) active \(activeLoans.count == 1 ? "loan" : "loans")")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.75))
                HStack {
                    MetaItem(label: "TOTAL DISBURSED",
                             value: "₹\(Int(totalDisbursed).formatted())")
                    Divider().frame(height: 30).background(.white.opacity(0.3))
                    MetaItem(label: "TOTAL REPAID",
                             value: "₹\(Int(totalRepaid).formatted())")
                    Divider().frame(height: 30).background(.white.opacity(0.3))
                    MetaItem(label: "ACTIVE COUNT",
                             value: "\(activeLoans.count)")
                }
                .padding(.top, 8)

                // Tap hint
                HStack(spacing: 4) {
                    Spacer()
                    Text("Tap to view details")
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.55))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.55))
                }
                .padding(.top, 6)

            } else {
                Text("₹0")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundColor(.white)
                Text("No Active Loans")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.75))
                Text("Once your loan is disbursed, it will appear here.")
                    .font(.system(size: 11))
                    .foregroundColor(.white.opacity(0.6))
                    .padding(.top, 2)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.Colors.primary)
        .cornerRadius(AppTheme.Radius.large)
    }
}

private struct MetaItem: View {
    let label: String; let value: String
    var body: some View {
        VStack(spacing: 3) {
            Text(label).font(.system(size: 9, weight: .bold)).foregroundColor(.white.opacity(0.65))
            Text(value).font(.system(size: 14, weight: .bold)).foregroundColor(.white)
        }.frame(maxWidth: .infinity)
    }
}

// MARK: - EMI Progress Pill
private struct EMIPill: View {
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
            Image(systemName: "chevron.right")
                .foregroundColor(AppTheme.Colors.textSecondary)
                .font(.system(size: 13))
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.Radius.pill)
    }
}

// MARK: - Next EMI Card
private struct NextEMICard: View {
    let emi: EMIEntry
    private var formattedDate: String {
        let f = DateFormatter(); f.dateFormat = "MMM d"; return f.string(from: emi.dueDate)
    }
    private var daysLeft: Int {
        max(0, Calendar.current.dateComponents([.day], from: Date(), to: emi.dueDate).day ?? 0)
    }
    private var isOverdue: Bool { emi.dueDate < Date() && emi.status != .paid }

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(isOverdue ? "EMI Overdue!" : "Next EMI due")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.textPrimary)
                Text("₹ \(Int(emi.amount + emi.lateFee).formatted())")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(isOverdue
                     ? "\(formattedDate) · Penalty: ₹\(Int(emi.lateFee).formatted())"
                     : "\(formattedDate) · \(daysLeft) days left")
                    .font(.system(size: 11))
                    .foregroundColor(isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.textSecondary)
            }
            Spacer()
            Button("Pay Now") {}
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 20).padding(.vertical, 12)
                .background(isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.primary)
                .cornerRadius(AppTheme.Radius.pill)
        }
        .cardStyle()
    }
}

// MARK: - Overdue EMI Banner
private struct OverdueEMIBanner: View {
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

// MARK: - Setup Progress Card
private struct SetupProgressCard: View {
    let session: BorrowerSession
    private struct SetupStep { let label: String; let done: Bool }
    private var steps: [SetupStep] {
        let kycDone   = session.kycProfile?.isVerified ?? false
        let applyDone = session.isOnboardingComplete && kycDone && !session.applications.isEmpty
        return [
            SetupStep(label: "Account\nCreated", done: true),
            SetupStep(label: "KYC\nVerified",    done: kycDone),
            SetupStep(label: "Apply\nfor Loan",  done: applyDone)
        ]
    }
    private var doneCount: Int { steps.filter(\.done).count }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Setup progress")
                    .font(.system(size: 14, weight: .bold)).foregroundColor(AppTheme.Colors.textPrimary)
                Spacer()
                Text("\(doneCount) of \(steps.count) done")
                    .font(.system(size: 12, weight: .semibold)).foregroundColor(AppTheme.Colors.primary)
            }
            ProgressView(value: Double(doneCount), total: Double(steps.count))
                .tint(AppTheme.Colors.primary).scaleEffect(x: 1, y: 1.5)
            HStack {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    Spacer(minLength: 0)
                    VStack(spacing: 4) {
                        ZStack {
                            Circle()
                                .fill(step.done ? AppTheme.Colors.primary : AppTheme.Colors.background)
                                .overlay(Circle().strokeBorder(
                                    !step.done && index == doneCount ? AppTheme.Colors.primary : Color.clear,
                                    lineWidth: 2))
                                .frame(width: 24, height: 24)
                            if step.done {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold)).foregroundColor(.white)
                            } else {
                                Text("\(index + 1)")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(index == doneCount
                                                     ? AppTheme.Colors.primary
                                                     : AppTheme.Colors.textSecondary)
                            }
                        }
                        Text(step.label)
                            .font(.system(size: 9)).multilineTextAlignment(.center)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .cardStyle()
    }
}

// MARK: - KYC Status Banner
private struct KYCStatusBanner: View {
    let status: KYCProfileStatus
    private var config: (icon: String, message: String, tint: Color, border: Color) {
        switch status {
        case .pending, .submitted:
            return ("exclamationmark.circle",
                    "KYC pending — upload documents to unlock loans.",
                    AppTheme.Colors.warning, Color(hex: "FFD466"))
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
            Image(systemName: "chevron.right").foregroundColor(c.tint).font(.system(size: 13))
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .background(Color.white)
        .overlay(RoundedRectangle(cornerRadius: AppTheme.Radius.pill).stroke(c.border, lineWidth: 1.5))
        .cornerRadius(AppTheme.Radius.pill)
    }
}

// MARK: - Application Status Card
private struct ApplicationStatusCard: View {
    let application: LoanApplication
    private var statusLabel: String {
        switch application.status {
        case .submitted:   return "Submitted"
        case .underReview: return "Under Review"
        case .approved:    return "Approved"
        case .rejected:    return "Rejected"
        case .draft:       return "Draft"
        default:           return application.status.rawValue.capitalized
        }
    }
    private var statusColor: Color {
        switch application.status {
        case .approved:    return AppTheme.Colors.success
        case .rejected:    return AppTheme.Colors.danger
        case .underReview: return AppTheme.Colors.warning
        default:           return AppTheme.Colors.primary
        }
    }
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(application.loanType.rawValue.capitalized) Loan · \(statusLabel)")
                    .font(.system(size: 13, weight: .semibold)).foregroundColor(AppTheme.Colors.textPrimary)
                Text("₹\(Int(application.requestedAmount).formatted()) · \(application.tenureMonths) months")
                    .font(.system(size: 12)).foregroundColor(AppTheme.Colors.textSecondary)
            }
            Spacer()
            Circle().fill(statusColor).frame(width: 10, height: 10)
        }
        .cardStyle()
    }
}

// MARK: - Features Grid
private struct FeaturesGrid: View {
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

// MARK: - Previews
#Preview("New User — KYC Pending")    { HomeView(viewModel: .previewNewUser) }
#Preview("Active Loan User")          { HomeView(viewModel: .previewActiveLoanUser) }
#Preview("Application Under Review")  { HomeView(viewModel: .previewUnderReview) }
#Preview("KYC Reupload Required")     { HomeView(viewModel: .previewKYCReupload) }
#Preview("Multiple Loans")            { HomeView(viewModel: .previewMultiLoan) }
