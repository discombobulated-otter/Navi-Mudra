//
//  AdminDashboardView.swift
//  lms-admin
//
//  Bank-wide overview dashboard for the System Administrator.
//  Mirrors ManagerHomeScreen's layout and design language.
//

import SwiftUI

// MARK: - Admin Dashboard View

struct AdminDashboardView: View {
    @State var viewModel: AdminViewModel
    var dataStore: BankDataStore

    @State private var showProfile = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Header — greeting + admin badge
                    headerSection

                    // Purple gradient hero card
                    BankOverviewHeroCard(viewModel: viewModel)

                    // 2×2 quick stats
                    AdminStatsGrid(viewModel: viewModel)

                    // Application status horizontal bars
                    AdminApplicationStatusCard(viewModel: viewModel)

                    // Loan type distribution chips
                    AdminLoanTypeBreakdownCard(viewModel: viewModel)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 30)
            }
            .navigationTitle("Dashboard")
            .toolbarTitleDisplayMode(.inlineLarge)
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .task {
                await viewModel.loadEmployees()
                await viewModel.loadBranches()
            }
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    // Profile navigation button
                    NavigationLink(destination: AdminProfileView(dataStore: dataStore)) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.title)
                    }
                }
                //.sharedBackgroundVisibility(.hidden)
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.greetingText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(viewModel.adminName)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(AppTheme.Colors.textPrimary)
            }
            Spacer()
            Text("SYSTEM ADMIN")
                .font(.system(size: 9, weight: .black))
                .kerning(1.2)
                .foregroundStyle(AppTheme.Colors.primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(AppTheme.Colors.primaryLight)
                .clipShape(Capsule())
        }
        .padding(.top, 8)
    }

}

// MARK: - Admin Profile View (Navigation Page)

struct AdminProfileView: View {
    @Environment(\.dismiss) private var dismiss
    var dataStore: BankDataStore

    var body: some View {
        List {
            // MARK: Avatar + Title
            Section {
                HStack(spacing: 18) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [AppTheme.Colors.primary, AppTheme.Colors.primary.opacity(0.8)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 70, height: 70)
                        Image(systemName: "person.badge.shield.checkmark.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(.white)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("System Admin")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                        Text("SYSTEM ADMINISTRATOR")
                            .font(.system(size: 9, weight: .black))
                            .kerning(1.2)
                            .foregroundStyle(AppTheme.Colors.primary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(AppTheme.Colors.primaryLight)
                            .clipShape(Capsule())
                    }
                }
                .padding(.vertical, 10)
            }

            // MARK: Credentials
            Section(header: Label("Credentials", systemImage: "key.fill")) {
                LabeledContent("Email") {
                    Text(dataStore.currentSession?.employee.email ?? "admin@lms.demo")
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .font(.subheadline)
                }
                LabeledContent("Password") {
                    Text(String(repeating: "•", count: 8))
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .font(.subheadline)
                }
                LabeledContent("Role") {
                    Text("Administrator")
                        .foregroundStyle(AppTheme.Colors.primary)
                        .fontWeight(.semibold)
                        .font(.subheadline)
                }
            }

            // MARK: Logout
            Section {
                Button(role: .destructive, action: {
                    withAnimation(.easeInOut(duration: 0.4)) {
                        dataStore.endSession()
                    }
                    TokenManager.shared.clearTokens()
                }) {
                    HStack {
                        Spacer()
                        Label("Log Out", systemImage: "rectangle.portrait.and.arrow.right")
                            .fontWeight(.semibold)
                            .foregroundStyle(.red)
                        Spacer()
                    }
                }
            }
        }
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.large)
        .background(AppTheme.Colors.background.ignoresSafeArea())
    }
}

// MARK: - Bank Overview Hero Card

struct BankOverviewHeroCard: View {
    let viewModel: AdminViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("BANK OVERVIEW")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                Image(systemName: "building.2.fill")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.6))
            }

            Text("National Portfolio Summary")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))

            HStack(spacing: 0) {
                heroStat(value: viewModel.totalDisbursedText, label: "Disbursed")
                Spacer()
                heroStat(value: "\(viewModel.activeLoans)", label: "Active Loans")
                Spacer()
                heroStat(value: "\(String(format: "%.1f", viewModel.npaRatio))%", label: "NPA Ratio")
            }
        }
        .padding(20)
        .background(
            LinearGradient(
                colors: [AppTheme.Colors.primary, AppTheme.Colors.primary.opacity(0.8)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: AppTheme.Colors.primary.opacity(0.35), radius: 12, y: 6)
    }

    private func heroStat(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(.white)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.7))
        }
    }
}

// MARK: - Stats Grid

struct AdminStatsGrid: View {
    let viewModel: AdminViewModel

    private var stats: [(icon: String, value: String, label: String, color: Color)] {
        [
            ("doc.text.fill",         "\(viewModel.totalApplications)", "Applications", AppTheme.Colors.primary),
            ("person.2.fill",         "\(viewModel.totalBorrowers)",    "Borrowers",    AppTheme.Colors.success),
            ("person.badge.key.fill", "\(viewModel.totalEmployees)",    "Employees",    AppTheme.Colors.warning),
            ("building.2.fill",       "\(viewModel.totalBranches)",     "Branches",     Color(hex: "0891B2")),
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: "Quick Stats")
                .padding(.horizontal, 2)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(stats, id: \.label) { stat in
                    if stat.label == "Branches" {
                        NavigationLink(destination: AdminBranchManagementView(viewModel: viewModel)) {
                            statCard(stat: stat)
                        }
                        .buttonStyle(.plain)
                    } else {
                        statCard(stat: stat)
                    }
                }
            }
        }
    }

    private func statCard(stat: (icon: String, value: String, label: String, color: Color)) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(stat.color.opacity(0.12))
                    .frame(width: 42, height: 42)
                Image(systemName: stat.icon)
                    .font(.system(size: 18))
                    .foregroundStyle(stat.color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(stat.value)
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                Text(stat.label)
                    .font(.caption)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
    }
}

// MARK: - Application Status Card (horizontal bar chart)

struct AdminApplicationStatusCard: View {
    let viewModel: AdminViewModel

    private var total: Int {
        viewModel.pendingCount + viewModel.approvedCount +
        viewModel.rejectedCount + viewModel.disbursedCount
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionLabel(text: "Application Status Breakdown")
                .padding(.horizontal, 2)

            VStack(alignment: .leading, spacing: 14) {
                statusBar(label: "Approved",  count: viewModel.approvedCount,  color: AppTheme.Colors.success)
                statusBar(label: "Pending",   count: viewModel.pendingCount,   color: AppTheme.Colors.warning)
                statusBar(label: "Rejected",  count: viewModel.rejectedCount,  color: AppTheme.Colors.danger)
                statusBar(label: "Disbursed", count: viewModel.disbursedCount, color: AppTheme.Colors.primary)
            }
            .padding(16)
            .background(AppTheme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
            .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
        }
    }

    private func statusBar(label: String, count: Int, color: Color) -> some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                Text(label)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }
            .frame(width: 82, alignment: .leading)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(color.opacity(0.12))
                        .frame(height: 10)
                    Capsule()
                        .fill(color)
                        .frame(
                            width: total > 0
                                ? max(4, geo.size.width * CGFloat(count) / CGFloat(total))
                                : 0,
                            height: 10
                        )
                        .animation(.spring(duration: 0.9, bounce: 0.2), value: count)
                }
            }
            .frame(height: 10)

            Text("\(count)")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(AppTheme.Colors.textPrimary)
                .frame(width: 38, alignment: .trailing)
        }
    }
}

// MARK: - Loan Type Breakdown

struct AdminLoanTypeBreakdownCard: View {
    let viewModel: AdminViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: "Loan Type Distribution")
                .padding(.horizontal, 2)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(viewModel.loanTypeCounts, id: \.name) { item in
                        loanChip(item: item)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private func loanChip(item: (name: String, count: Int, icon: String)) -> some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(AppTheme.Colors.primaryLight)
                    .frame(width: 50, height: 50)
                Image(systemName: item.icon)
                    .font(.title3)
                    .foregroundStyle(AppTheme.Colors.primary)
            }
            Text(item.name)
                .font(.caption2)
                .foregroundStyle(AppTheme.Colors.textSecondary)
            Text("\(item.count)")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundStyle(AppTheme.Colors.textPrimary)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
    }
}

// MARK: - Preview

#Preview {
    AdminDashboardView(viewModel: AdminViewModel.preview(), dataStore: BankDataStore())
}
