// LoanView.swift
// lms
//
// Loan tab: loan-type picker + live EMI calculator.
// All data flows through BorrowerViewModel and MockData.LoanTypeItem.
// No hardcoded interest rates, tenure lists, or display strings.

import SwiftUI

struct LoanView: View {

    var viewModel: BorrowerViewModel

    // Local UI state (not persisted until submission)
    @State private var selectedTypeItem: MockData.LoanTypeItem = MockData.loanTypes[0]
    @State private var loanAmountText: String                   = ""
    @State private var selectedTenure: Int                      = MockData.loanTypes[0].tenureOptions[0]
    @State private var showSubmitConfirm: Bool                  = false
    @State private var submissionError: String?                 = nil

    // Derived from the selected LoanTypeItem — no hardcoded rate
    private var interestRate: Double { selectedTypeItem.defaultInterestRate }

    // EMI calculation using LoanApplication.calculatedEMI — single source of truth
    private var parsedAmount: Double {
        Double(loanAmountText.replacingOccurrences(of: ",", with: "")) ?? 0
    }

    private var calculatedEMI: Double {
        guard parsedAmount > 0, selectedTenure > 0 else { return 0 }
        var dummy = LoanApplication(
            borrowerId: viewModel.session.borrowerId,
            loanProductId: UUID(),
            loanType: selectedTypeItem.type,
            requestedAmount: parsedAmount,
            tenureMonths: selectedTenure
        )
        dummy.interestRate = interestRate
        return dummy.calculatedEMI
    }

    private var totalPayable: Double {
        calculatedEMI * Double(selectedTenure)
    }

    private var totalInterest: Double {
        max(0, totalPayable - parsedAmount)
    }

    private var canSubmit: Bool {
        viewModel.session.canApplyForLoan &&
        parsedAmount > 0 &&
        parsedAmount <= selectedTypeItem.maxAmount
    }

    private var amountExceedsMax: Bool {
        parsedAmount > selectedTypeItem.maxAmount && parsedAmount > 0
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    // ── Loan type picker
                    HStack {
                        SectionLabel(text: "Loan Type")
                        Spacer()
                    }

                    LoanTypeGrid(
                        items: MockData.loanTypes,
                        selected: $selectedTypeItem,
                        onSelect: { item in
                            selectedTypeItem = item
                            // Reset tenure to first valid option for this type
                            selectedTenure = item.tenureOptions.first ?? 12
                            // Reset amount if it exceeds new max
                            if parsedAmount > item.maxAmount {
                                loanAmountText = ""
                            }
                        }
                    )

                    // ── EMI Calculator section
                    SectionLabel(text: "EMI Calculator")

                    // Amount field
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Loan Amount (₹)")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(AppTheme.Colors.textPrimary)
                            Spacer()
                            Text("Max ₹\(Int(selectedTypeItem.maxAmount).formatted())")
                                .font(.system(size: 11))
                                .foregroundColor(AppTheme.Colors.textSecondary)
                        }
                        TextField("e.g. 500000", text: $loanAmountText)
                            #if os(iOS)
                            .keyboardType(.numberPad)
                            #endif
                            .font(.system(size: 15))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 11)
                            .background(AppTheme.Colors.surface)
                            .cornerRadius(AppTheme.Radius.pill)
                            .overlay(
                                RoundedRectangle(cornerRadius: AppTheme.Radius.pill)
                                    .stroke(amountExceedsMax ? AppTheme.Colors.danger : Color.gray.opacity(0.25), lineWidth: 1)
                            )
                        if amountExceedsMax {
                            Text("Amount exceeds the maximum of ₹\(Int(selectedTypeItem.maxAmount).formatted()) for \(selectedTypeItem.name).")
                                .font(.system(size: 11))
                                .foregroundColor(AppTheme.Colors.danger)
                        }
                    }

                    // Tenure picker — options vary by loan type
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Tenure")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(AppTheme.Colors.textPrimary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(selectedTypeItem.tenureOptions, id: \.self) { months in
                                    Button {
                                        selectedTenure = months
                                    } label: {
                                        Text("\(months) mo")
                                            .font(.system(size: 13, weight: selectedTenure == months ? .bold : .regular))
                                            .foregroundColor(selectedTenure == months ? .white : AppTheme.Colors.textPrimary)
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 8)
                                            .background(selectedTenure == months ? AppTheme.Colors.primary : AppTheme.Colors.surface)
                                            .cornerRadius(AppTheme.Radius.pill)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: AppTheme.Radius.pill)
                                                    .stroke(selectedTenure == months ? Color.clear : Color.gray.opacity(0.25), lineWidth: 1)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // ── EMI result card
                    EMIResultCard(
                        emi: calculatedEMI,
                        rate: interestRate,
                        totalPayable: totalPayable,
                        totalInterest: totalInterest,
                        amount: parsedAmount
                    )

                    // ── Apply Now button
                    Button {
                        showSubmitConfirm = true
                    } label: {
                        Text("Apply Now")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(canSubmit ? AppTheme.Colors.primary : Color.gray.opacity(0.4))
                            .cornerRadius(AppTheme.Radius.medium)
                    }
                    .disabled(!canSubmit)

                    // Contextual hint below button
                    if !viewModel.session.canApplyForLoan {
                        HStack(spacing: 6) {
                            Image(systemName: "info.circle")
                                .font(.system(size: 12))
                            Text("Complete KYC verification to apply for a loan.")
                        }
                        .font(.system(size: 11))
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .frame(maxWidth: .infinity)
                    } else if amountExceedsMax {
                        Text("Reduce the loan amount to enable submission.")
                            .font(.system(size: 11))
                            .foregroundColor(AppTheme.Colors.danger)
                            .frame(maxWidth: .infinity)
                    }

                    // Submission error
                    if let err = submissionError {
                        Text(err)
                            .font(.system(size: 12))
                            .foregroundColor(AppTheme.Colors.danger)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle("Loan")
            .navigationBarTitleDisplayMode(.large)
            .confirmationDialog("Submit Application", isPresented: $showSubmitConfirm) {
                Button("Confirm Apply") {
                    Task {
                        do {
                            let app = try viewModel.createNewLoanApplication(
                                loanType: selectedTypeItem.type,
                                amount: parsedAmount,
                                duration: selectedTenure,
                                interestRate: interestRate
                            )
                            try await viewModel.submitLoanApplication(app)
                            submissionError = nil
                        } catch let err as BorrowerError {
                            submissionError = err.errorDescription
                        } catch {
                            submissionError = error.localizedDescription
                        }
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Apply for a \(selectedTypeItem.name) of ₹\(Int(parsedAmount).formatted()) over \(selectedTenure) months at \(String(format: "%.1f", interestRate))% p.a.?")
            }
        }
    }
}

// MARK: - Loan Type Grid
private struct LoanTypeGrid: View {
    let items: [MockData.LoanTypeItem]
    @Binding var selected: MockData.LoanTypeItem
    let onSelect: (MockData.LoanTypeItem) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(items) { item in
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
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Text(item.subtitle)
                            .font(.system(size: 11))
                            .foregroundColor(AppTheme.Colors.textSecondary)
                        Text(String(format: "%.1f%% p.a.", item.defaultInterestRate))
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(Color(hex: item.iconFg))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(AppTheme.Colors.surface)
                    .cornerRadius(AppTheme.Radius.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.Radius.card)
                            .stroke(selected.type == item.type ? AppTheme.Colors.primary : Color.clear, lineWidth: 2)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - EMI Result Card
private struct EMIResultCard: View {
    let emi: Double
    let rate: Double
    let totalPayable: Double
    let totalInterest: Double
    let amount: Double

    var body: some View {
        VStack(spacing: 0) {
            // Primary EMI display
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("EST. MONTHLY EMI")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.75))
                        .kerning(0.8)
                    Text(emi > 0 ? "₹\(Int(emi).formatted())" : "—")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(.white)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("INTEREST RATE")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.75))
                        .kerning(0.8)
                    Text(String(format: "%.2f%%", rate))
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.white)
                    Text("per annum")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.65))
                }
            }
            .padding(18)

            if emi > 0 {
                Divider().background(.white.opacity(0.25))

                // Breakdown row sourced from LoanApplication computed properties
                HStack {
                    BreakdownItem(label: "Principal",      value: "₹\(Int(amount).formatted())")
                    Spacer()
                    BreakdownItem(label: "Total Interest", value: "₹\(Int(totalInterest).formatted())")
                    Spacer()
                    BreakdownItem(label: "Total Payable",  value: "₹\(Int(totalPayable).formatted())")
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
            }
        }
        .background(AppTheme.Colors.primary)
        .cornerRadius(AppTheme.Radius.large)
    }
}

private struct BreakdownItem: View {
    let label: String
    let value: String
    var body: some View {
        VStack(spacing: 3) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.white.opacity(0.65))
                .kerning(0.5)
            Text(value)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)
        }
    }
}

// MARK: - Previews
#Preview("KYC Approved — Can Apply") {
    LoanView(viewModel: .previewActiveLoanUser)
}

#Preview("KYC Pending — Cannot Apply") {
    LoanView(viewModel: .previewNewUser)
}

#Preview("KYC Reupload — Cannot Apply") {
    LoanView(viewModel: .previewKYCReupload)
}
