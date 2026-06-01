// LoanView.swift
// lms
//

import SwiftUI

struct LoanView: View {

    var viewModel: BorrowerViewModel

    @State private var selectedTypeItem: MockData.LoanTypeItem = MockData.loanTypes[0]
    @State private var showAllCategories: Bool                  = false
    @State private var selectedLoanProduct: LoanProduct?        = nil
    @State private var showLoanFlow: Bool                       = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {

                    // ── Loan Type Grid Header + View All Button
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            SectionLabel(text: "Loan Category")
                            Spacer()
                            Button {
                                showAllCategories = true
                            } label: {
                                HStack(spacing: 4) {
                                    Text("View All")
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 10, weight: .bold))
                                }
                            }
                            .font(.footnote.bold())
                            .foregroundColor(AppTheme.Colors.primary)
                        }

                        LoanTypeGrid(
                            items: Array(MockData.loanTypes.prefix(4))
                        ) { item in
                            selectedLoanProduct = loanProduct(from: item)
                            showLoanFlow = true
                        }
                    }

                    // ── EMI Calculator
                    VStack(alignment: .leading, spacing: 8) {
                        SectionLabel(text: "EMI Calculator")
                        EMICalculatorView()
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle("Loan")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(isPresented: $showAllCategories) {
                AllLoanCategoriesPage(selectedTypeItem: $selectedTypeItem) { item in
                    showAllCategories = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        selectedLoanProduct = loanProduct(from: item)
                        showLoanFlow = true
                    }
                }
            }
            .navigationDestination(isPresented: $showLoanFlow) {
                if let product = selectedLoanProduct {
                    LoanApplicationFlowView(product: product)
                        .environment(viewModel)
                        .navigationBarBackButtonHidden()
                }
            }
            .task {
                await viewModel.fetchProducts()
            }
        }
    }

    private func loanProduct(from item: MockData.LoanTypeItem) -> LoanProduct {
        if let existingProduct = viewModel.dataStore.products.first(where: { $0.loanType == item.type }) {
            return existingProduct
        }
        
        return LoanProduct(
            id: UUID(),
            name: item.name,
            loanType: item.type,
            description: "\(item.name) - \(item.subtitle)",
            minimumAmount: 10_000,
            maximumAmount: item.maxAmount,
            minimumTenure: item.tenureOptions.first ?? 6,
            maximumTenure: item.tenureOptions.last ?? 60,
            interestRate: item.defaultInterestRate,
            processingFee: 999,
            penaltyRate: 2.0,
            minimumSalary: 15_000,
            minimumCreditScore: 650,
            featuresJson: nil,
            isActive: true,
            createdAt: Date(),
            updatedAt: Date(),
            closureDate: nil,
            isClosed: false
        )
    }
}


// MARK: - Loan Type Grid
private struct LoanTypeGrid: View {
    let items: [MockData.LoanTypeItem]
    var onSelect: ((MockData.LoanTypeItem) -> Void)? = nil

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
            spacing: 12
        ) {
            ForEach(items) { item in
                Button {
                    onSelect?(item)
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color(hex: item.iconBg))
                                .frame(width: 44, height: 44)
                            Image(systemName: item.systemImage)
                                .font(.system(size: 20))
                                .foregroundColor(Color(hex: item.iconFg))
                        }
                        Text(item.name)
                            .font(.footnote.bold())
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Text(item.subtitle)
                            .font(.caption2)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                        Text(String(format: "%.1f%% p.a.", item.defaultInterestRate))
                            .font(.caption2.bold())
                            .foregroundColor(Color(hex: item.iconFg))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(AppTheme.Colors.surface)
                    .cornerRadius(AppTheme.Radius.card)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - All Loan Categories Page (push navigation)

private struct AllLoanCategoriesPage: View {
    @Binding var selectedTypeItem: MockData.LoanTypeItem
    let onSelect: (MockData.LoanTypeItem) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Select a loan category below to apply.")
                    .font(.footnote)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    .padding(.horizontal, 4)

                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                    spacing: 12
                ) {
                    ForEach(MockData.loanTypes) { item in
                        Button {
                            onSelect(item)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color(hex: item.iconBg))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: item.systemImage)
                                        .font(.system(size: 20))
                                        .foregroundColor(Color(hex: item.iconFg))
                                }
                                Text(item.name)
                                    .font(.footnote.bold())
                                    .foregroundColor(AppTheme.Colors.textPrimary)
                                Text(item.subtitle)
                                    .font(.caption2)
                                    .foregroundColor(AppTheme.Colors.textSecondary)
                                Text(String(format: "%.1f%% p.a.", item.defaultInterestRate))
                                    .font(.caption2.bold())
                                    .foregroundColor(Color(hex: item.iconFg))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(AppTheme.Colors.surface)
                            .cornerRadius(AppTheme.Radius.card)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .navigationTitle("All Loan Categories")
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: - Previews
#Preview("Can Apply")   { LoanView(viewModel: .previewActiveLoanUser) }
#Preview("KYC Pending") { LoanView(viewModel: .previewNewUser) }
#Preview("KYC Reupload") { LoanView(viewModel: .previewKYCReupload) }
