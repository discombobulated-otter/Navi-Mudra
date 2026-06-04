//
//  AdminLoanConfigView.swift
//  lms-admin
//
//  Admin loan configuration: view and edit all 10 loan product
//  parameters — interest rate, fees, limits, eligibility, and more.
//

import SwiftUI

// MARK: - Loan Config List View

struct AdminLoanConfigView: View {
    @State var viewModel: AdminViewModel
    @State private var selectedConfig: AdminLoanConfig?

    var body: some View {
        ZStack {
            AppTheme.Colors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    // Summary pill row
                    HStack(spacing: 16) {
                        summaryPill(
                            label: "Active",
                            count: viewModel.loanConfigs.filter { $0.isActive }.count,
                            color: AppTheme.Colors.success
                        )
                        summaryPill(
                            label: "Inactive",
                            count: viewModel.loanConfigs.filter { !$0.isActive }.count,
                            color: AppTheme.Colors.textSecondary
                        )
                        Spacer()
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 12)

                    // Config rows
                    if viewModel.isLoadingLoanProducts {
                        ProgressView("Loading loan products…")
                            .frame(maxWidth: .infinity)
                            .padding(.top, 60)
                    } else {
                        VStack(spacing: 10) {
                            ForEach(viewModel.loanConfigs) { config in
                                AdminLoanConfigRow(config: config) {
                                    selectedConfig = config
                                }
                            }
                        }
                        .padding(.bottom, 30)
                    }
                }
            }
        }
        .navigationTitle("Loan Configuration")
        .toolbarTitleDisplayMode(.inlineLarge)
        .task {
            // Skip only when products are already loaded; retry if the previous attempt
            // returned nothing (e.g. a silent network failure on first launch).
            guard !viewModel.hasLoadedLoanConfig || viewModel.loanConfigs.isEmpty else { return }
            await viewModel.loadLoanProducts()
            viewModel.hasLoadedLoanConfig = true
        }
        .refreshable {
            await viewModel.loadLoanProducts()
        }
        .sheet(item: $selectedConfig) { config in
            AdminLoanConfigEditView(config: config) { updated in
                viewModel.updateLoanConfig(updated)
            }
        }
        .overlay(alignment: .bottom) {
            if viewModel.showToast {
                AdminToastView(message: viewModel.toastMessage)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .padding(.bottom, 24)
                    .animation(.spring(duration: 0.3), value: viewModel.showToast)
            }
        }
    }

    private func summaryPill(label: String, count: Int, color: Color) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text("\(count) \(label)")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(color)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color.opacity(0.1))
        .clipShape(Capsule())
    }
}

// MARK: - Loan Config Row

struct AdminLoanConfigRow: View {
    let config: AdminLoanConfig
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                // Icon square
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(config.iconColor.opacity(0.12))
                        .frame(width: 50, height: 50)
                    Image(systemName: config.icon)
                        .font(.title3)
                        .foregroundStyle(config.iconColor)
                        .accessibilityHidden(true)
                }

                // Name + quick metrics
                VStack(alignment: .leading, spacing: 5) {
                    Text(config.name)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    HStack(spacing: 10) {
                        metricChip(
                            icon: "percent",
                            text: "\(String(format: "%.1f", config.interestRate))% p.a."
                        )
                        metricChip(
                            icon: "indianrupeesign",
                            text: "₹\(Int(config.processingFee)) fee"
                        )
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 8) {
                    // Active/Inactive badge
                    Text(config.isActive ? "Active" : "Inactive")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundStyle(config.isActive ? AppTheme.Colors.success : AppTheme.Colors.textSecondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            config.isActive
                                ? AppTheme.Colors.successLight
                                : Color.gray.opacity(0.12)
                        )
                        .clipShape(Capsule())

                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
            }
            .padding(16)
            .background(AppTheme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
            .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 18)
    }

    private func metricChip(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 9))
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .accessibilityHidden(true)
            Text(text)
                .font(.caption2)
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }
}

// MARK: - Loan Config Edit View

struct AdminLoanConfigEditView: View {
    @Environment(\.dismiss) private var dismiss

    @State var config: AdminLoanConfig
    var onSave: (AdminLoanConfig) -> Void

    var body: some View {
        NavigationStack {
            Form {
                // Status toggle
                Section {
                    Toggle("Loan Product Active", isOn: $config.isActive)
                        .tint(AppTheme.Colors.primary)
                } header: {
                    Label("Status", systemImage: config.isActive ? "checkmark.circle.fill" : "xmark.circle.fill")
                }

                // Interest & Fees
                Section(header: Label("Interest & Fees", systemImage: "percent")) {
                    doubleRow(label: "Base Interest Rate (%)", value: $config.interestRate)
                    doubleRow(label: "Processing Fee (₹ flat)", value: $config.processingFee)
                    doubleRow(label: "Penalty Rate (%)",       value: $config.penaltyRate)
                }

                // Loan Amount Range
                Section(header: Label("Loan Amount Range (₹)", systemImage: "indianrupeesign.circle")) {
                    intRow(label: "Minimum Amount (₹)",
                           value: Binding(get: { Int(config.minAmount) }, set: { config.minAmount = Double($0) }))
                    intRow(label: "Maximum Amount (₹)",
                           value: Binding(get: { Int(config.maxAmount) }, set: { config.maxAmount = Double($0) }))
                }

                // Tenure
                Section(header: Label("Tenure Range (Months)", systemImage: "calendar")) {
                    intRow(label: "Minimum Tenure (months)", value: $config.minTenureMonths)
                    intRow(label: "Maximum Tenure (months)", value: $config.maxTenureMonths)
                }

                // Eligibility
                Section(header: Label("Eligibility Criteria", systemImage: "person.badge.shield.checkmark")) {
                    intRow(label: "Minimum Credit Score", value: $config.minCreditScore)
                    doubleRow(label: "Max DTI Ratio (%)", value: $config.maxDtiRatio)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle("Edit \(config.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            .padding(8)
                            .background(Color.black.opacity(0.04))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: {
                        onSave(config)
                        dismiss()
                    }) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(8)
                            .background(AppTheme.Colors.primary)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Form Row Helpers

    @ViewBuilder
    private func doubleRow(label: String, value: Binding<Double>) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(AppTheme.Colors.textPrimary)
            Spacer()
            TextField("0.0", value: value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(AppTheme.Colors.primary)
                .fontWeight(.semibold)
                .frame(width: 80)
        }
    }

    @ViewBuilder
    private func intRow(label: String, value: Binding<Int>) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(AppTheme.Colors.textPrimary)
            Spacer()
            TextField("0", value: value, format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(AppTheme.Colors.primary)
                .fontWeight(.semibold)
                .frame(width: 100)
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        AdminLoanConfigView(viewModel: AdminViewModel.preview())
    }
}
