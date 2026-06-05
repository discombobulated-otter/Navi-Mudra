import SwiftUI

// MARK: - Loan Officer Dashboard View
// Main dashboard for the Loan Officer.
// Ported from the loan officer team's DashboardView.swift and adapted
// to receive the logged-in BankEmployee instead of using a hardcoded name.
//
// User Stories 1, 2, 10: Dashboard, Search/Filter, EMI Alerts.

struct LoanOfficerDashboardView: View {
    var viewModel: LoanOfficerViewModel
    var notificationViewModel: LONotificationAPIViewModel
    var officer: BankEmployee { viewModel.officer }

    @State private var apiViewModel = LOApplicationAPIViewModel()

    var applications: [LOLoanApplication] {
        apiViewModel.applications.map { $0.toDisplayModel() }
    }

    var overdueAlerts: [(LOLoanApplication, LOEMIRecord)] {
        viewModel.overdueAlerts
    }
    
    @State private var showingNotifications = false
    @State private var showingProfile = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {

                    // Greeting
                    VStack(alignment: .leading, spacing: 2) {
                        Text(greetingText)
                            .font(.system(size: 13, weight: .regular))
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                        Text(officer.firstName)
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, -12)
                    .accessibilityElement(children: .combine)

                    pipelineSection
                    recentActivitySection

                    Spacer(minLength: 40)
                }
                .padding()
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle("Dashboard")
            .toolbarTitleDisplayMode(.inlineLarge)
            .task {
                guard !apiViewModel.hasLoadedOnce else { return }
                await apiViewModel.loadApplications()
                await notificationViewModel.refreshUnreadCount()
            }
            .refreshable {
                await apiViewModel.loadApplications()
                await notificationViewModel.refreshUnreadCount()
            }
            .withTopBarActions(officer: officer, notificationViewModel: notificationViewModel)
            
//            .toolbar {
//                ToolbarItemGroup(placement: .topBarTrailing) {
//                    // Notification bell with badge
//                    Button(action: {
//                        showingNotifications = true
//                    }) {
//                        ZStack(alignment: .topTrailing) {
//                            Image(systemName: "bell.fill")
//                                .font(.body)
//                                .foregroundStyle(.primary)
//                            
//                            if viewModel.unreadNotificationCount > 0 {
//                                Circle()
//                                    .fill(.red)
//                                    .frame(width: 8, height: 8)
//                                    .offset(x: 2, y: -2)
//                            }
//                        }
//                    }
//                    
//                    // Profile avatar circle
//                    Button(action: {
//                        showingProfile = true
//                    }) {
//                        ZStack {
//                            Circle()
//                                .stroke(.primary, lineWidth: 1.5)
//                                .frame(width: 32, height: 32)
//                            
//                            Image(systemName: "person.fill")
//                                .font(.caption)
//                                .foregroundStyle(.primary)
//                        }
//                    }
//                }
//            }
        }
    }
}

// MARK: - Greeting

extension LoanOfficerDashboardView {
    var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good Morning" }
        else if hour < 17 { return "Good Afternoon" }
        else { return "Good Evening" }
    }
}

// MARK: - Pipeline (Daily Progress Card)

extension LoanOfficerDashboardView {

    var dailyCompletedCount: Int {
        applications.filter {
            $0.stage == .approved || $0.stage == .sanctioned || $0.stage == .disbursed
        }.count
    }

    var pipelineSection: some View {
        HStack(spacing: 24) {

            // LEFT: Circular progress ring
            let done       = dailyCompletedCount
            let total      = applications.count
            let percent    = Double(done) / Double(max(total, 1))
            let percentInt = Int(percent * 100)

            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.12), lineWidth: 8)
                        .frame(width: 80, height: 80)

                    Circle()
                        .trim(from: 0.0, to: CGFloat(percent))
                        .stroke(
                            LinearGradient(
                                colors: [.white, .white.opacity(0.85)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .frame(width: 80, height: 80)
                        .rotationEffect(Angle(degrees: -90))

                    VStack(spacing: 1) {
                        Text("\(percentInt)%")
                            .font(.system(size: 19, weight: .bold))
                            .foregroundStyle(.white)
                        Text("Processed")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                Text("Tasks")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white.opacity(0.9))
            }
            .frame(width: 90)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(percentInt)% Processed Tasks")

            // Divider
            RoundedRectangle(cornerRadius: 1)
                .fill(Color.white.opacity(0.15))
                .frame(width: 1.5, height: 90)

            // RIGHT: Pipeline rows
            VStack(alignment: .leading, spacing: 14) {
                let kycPending = applications.filter { $0.stage == .kycPending }.count
                let riskReview = applications.filter { $0.stage == .riskReview }.count

                Text("Today's Pipeline")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.bottom, 2)

                VStack(spacing: 10) {
                    metricRow(icon: "briefcase.fill",          value: "\(total)",      label: "Total Active")
                    metricRow(icon: "doc.text.viewfinder",     value: "\(kycPending)", label: "KYC Pending")
                    metricRow(icon: "exclamationmark.shield.fill", value: "\(riskReview)", label: "Risk Reviews")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 22)
        .padding(.horizontal, 20)
        .background(
            ZStack {
                AppTheme.Colors.primary
                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.12)],
                    startPoint: .top, endPoint: .bottom
                )
//                Circle()
//                    .fill(Color.white.opacity(0.08))
//                    .frame(width: 120, height: 120)
//                    .offset(x: 130, y: -50)
//                Circle()
//                    .fill(Color.white.opacity(0.06))
//                    .frame(width: 90, height: 90)
//                    .offset(x: -120, y: 55)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
        .shadow(color: AppTheme.Colors.primary.opacity(0.3), radius: 14, x: 0, y: 8)
    }

    func metricRow(icon: String, value: String, label: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Color.white.opacity(0.15))
                .clipShape(Circle())

            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.85))

            Spacer()

            Text(value)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label), \(value)")
    }
}

// MARK: - Performance Analytics Overview

extension LoanOfficerDashboardView {

    var analyticsOverviewSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            SectionLabel(text: "Performance & Insights")

            VStack(spacing: 16) {

                // Monthly disbursement target card
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Monthly Disbursement Target")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            Text("₹8.4 Cr / ₹10.0 Cr Reached")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(AppTheme.Colors.textPrimary)
                        }
                        Spacer()
                        Text("84%")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(AppTheme.Colors.primary)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(AppTheme.Colors.primaryLight)
                                .frame(height: 10)
                            Capsule()
                                .fill(LinearGradient(
                                    colors: [AppTheme.Colors.primary, Color.indigoTwilight],
                                    startPoint: .leading, endPoint: .trailing
                                ))
                                .frame(width: geo.size.width * 0.84, height: 10)
                        }
                    }
                    .frame(height: 10)
                }
                .cardStyle()
                .accessibilityElement(children: .combine)

                // KPI grid
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                    statCard(icon: "checkmark.shield.fill", iconBg: AppTheme.Colors.successLight,
                             iconColor: AppTheme.Colors.success,
                             value: "92.5%", label: "KYC Approval Rate")

                    statCard(icon: "hourglass.badge.plus", iconBg: .orange.opacity(0.12),
                             iconColor: .orange,
                             value: "2.4 Days", label: "Avg. Underwrite Time")
                }

                // Repayment health card
                VStack(alignment: .leading, spacing: 14) {
                    Text("Repayment & Portfolio Health")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    HStack(spacing: 20) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text("98.2%")
                                    .font(.system(size: 26, weight: .bold))
                                    .foregroundStyle(AppTheme.Colors.success)
                                Image(systemName: "arrow.up.forward.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(AppTheme.Colors.success)
                            }
                            Text("Collection Efficiency")
                                .font(.system(size: 11))
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Rectangle()
                            .fill(Color.gray.opacity(0.15))
                            .frame(width: 1, height: 50)

                        VStack(alignment: .leading, spacing: 8) {
                            miniProgressRow(label: "Overdue Recovery", value: "86.4%",
                                            fraction: 0.864, color: AppTheme.Colors.primary)
                            miniProgressRow(label: "NPL Ratio", value: "1.1%",
                                            fraction: 0.11, color: AppTheme.Colors.danger)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .cardStyle()
            }
        }
    }

    func statCard(icon: String, iconBg: Color, iconColor: Color, value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                ZStack {
                    Circle()
                        .fill(iconBg)
                        .frame(width: 32, height: 32)
                    Image(systemName: icon)
                        .font(.system(size: 13))
                        .foregroundStyle(iconColor)
                }
                Spacer()
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                Text(label)
                    .font(.system(size: 12))
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }
        }
        .padding(14)
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
        .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 3)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label), \(value)")
    }

    func miniProgressRow(label: String, value: String, fraction: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label)
                    .font(.system(size: 12))
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                Spacer()
                Text(value)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(AppTheme.Colors.textPrimary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppTheme.Colors.primaryLight).frame(height: 4)
                    Capsule().fill(color).frame(width: geo.size.width * fraction, height: 4)
                }
            }
            .frame(height: 4)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label), \(value)")
    }
}

// MARK: - Recent Activity

extension LoanOfficerDashboardView {

    var recentActivities: [LOLoanApplication] {
        Array(applications.sorted(by: { $0.submissionDate > $1.submissionDate }).prefix(5))
    }

    func activityTitle(for app: LOLoanApplication) -> String {
        switch app.stage {
        case .kycPending: return "KYC Pending"
        case .riskReview: return "Risk Review"
        case .approved: return "Application Approved"
        case .rejected: return "Application Rejected"
        case .missingDocs: return "Missing Documents"
        case .reVerification: return "Re-Verification"
        case .sanctioned: return "Loan Sanctioned"
        case .disbursed: return "Loan Disbursed"
        }
    }

    func relativeTime(_ date: Date) -> String {
        let s = Date().timeIntervalSince(date)
        if s < 60     { return "Just now" }
        if s < 3600   { return "\(Int(s / 60))m ago" }
        if s < 86400  { return "\(Int(s / 3600))h ago" }
        let days = Int(s / 86400)
        if days == 1  { return "Yesterday" }
        return "\(days) days ago"
    }

    var recentActivitySection: some View {
        VStack(alignment: .leading, spacing: 18) {
            SectionLabel(text: "Recent Activity")

            VStack(spacing: 22) {
                if recentActivities.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "clock.badge.exclamationmark")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                        Text("No recent activity")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                } else {
                    ForEach(recentActivities) { app in
                        ActivityRow(title: activityTitle(for: app),
                                    subtitle: "\(app.borrower.name) — \(relativeTime(app.submissionDate))",
                                    icon: app.stage.icon,
                                    color: app.stage.color)
                    }
                }
            }
            .padding()
            .background(AppTheme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
        }
    }
}

//#Preview {
//    LoanOfficerDashboardView(viewModel: LoanOfficerViewModel(officer: BankEmployee(
//        userId: UUID(),
//        employeeCode: "LO-001",
//        firstName: "Neha",
//        lastName: "Sharma",
//        email: "neha.sharma@bank.com",
//        phoneNumber: "+91 98765 43210",
//        branchName: "Mumbai HQ",
//        branchId: "BR001",
//        region: "West",
//        role: .officer
//    ), dataStore: BankDataStore()))
//}
