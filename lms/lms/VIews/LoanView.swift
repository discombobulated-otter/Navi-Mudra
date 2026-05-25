// LoanView.swift
// lms
//

import SwiftUI

struct LoanView: View {

    var viewModel: BorrowerViewModel

    @State private var selectedTypeItem: MockData.LoanTypeItem = MockData.loanTypes[0]
    @State private var loanAmountText: String                   = "50000"
    @State private var selectedTenure: Int                      = 24
    @State private var selectedRateType: String                 = "Flat Interest"
    @State private var sliderAmount: Double                     = 50_000
    @FocusState private var amountFieldFocused: Bool
    @State private var showAllCategoriesSheet: Bool             = false
    @State private var showAllCategories: Bool                   = false
    @State private var selectedLoanProduct: LoanProduct? = nil
    @State private var showLoanFlow: Bool = false

    private var interestRate: Double { selectedTypeItem.defaultInterestRate }

    private var parsedAmount: Double {
        Double(loanAmountText.replacingOccurrences(of: ",", with: "")) ?? 0
    }

    private var calculatedEMI: Double {
        guard parsedAmount >= 10_000, selectedTenure > 0 else { return 0 }
        let P = parsedAmount
        let R = interestRate
        let T = Double(selectedTenure)

        if selectedRateType == "Flat Interest" {
            // Flat: Total Interest = P × R × (T/12) / 100
            let totalInterest = P * R * (T / 12.0) / 100.0
            return (P + totalInterest) / T
        } else {
            // Reducing Balance: standard amortization
            let r = R / 12.0 / 100.0
            guard r > 0 else { return P / T }
            return P * r * pow(1 + r, T) / (pow(1 + r, T) - 1)
        }
    }

    private var totalPayable: Double  { calculatedEMI * Double(selectedTenure) }
    private var totalInterest: Double { max(0, totalPayable - parsedAmount) }

    private var amountExceedsMax: Bool {
        parsedAmount > selectedTypeItem.maxAmount && parsedAmount > 0
    }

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
//                                    Text("View All")
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 10, weight: .bold))
                                }
                            }
                            .font(.system(size: 13, weight: .bold))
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

                        EMICalculatorCard(
                            selectedTypeItem:  $selectedTypeItem,
                            loanAmountText:    $loanAmountText,
                            sliderAmount:      $sliderAmount,
                            selectedTenure:    $selectedTenure,
                            selectedRateType:  $selectedRateType,
                            amountFieldFocused: $amountFieldFocused,
                            maxAmount:         selectedTypeItem.maxAmount,
                            tenureOptions:     selectedTypeItem.tenureOptions,
                            calculatedEMI:     calculatedEMI,
                            interestRate:      interestRate,
                            totalPayable:      totalPayable,
                            totalInterest:     totalInterest,
                            parsedAmount:      parsedAmount,
                            amountExceedsMax:  amountExceedsMax
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle("Loan")
            .toolbarTitleDisplayMode(.inlineLarge)
            .onTapGesture { amountFieldFocused = false }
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
            .onChange(of: selectedTypeItem) { _, newItem in
                selectedTenure = newItem.tenureOptions.contains(selectedTenure)
                    ? selectedTenure
                    : (newItem.tenureOptions.first ?? 12)
                sliderAmount = min(sliderAmount, newItem.maxAmount)
                if sliderAmount < 10_000 { sliderAmount = 10_000 }
                loanAmountText = String(format: "%.0f", sliderAmount)
            }
        }
    }

    private func loanProduct(from item: MockData.LoanTypeItem) -> LoanProduct {
        LoanProduct(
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

// MARK: - EMI Calculator Card
private struct EMICalculatorCard: View {
    @Binding var selectedTypeItem:  MockData.LoanTypeItem
    @Binding var loanAmountText:    String
    @Binding var sliderAmount:      Double
    @Binding var selectedTenure:    Int
    @Binding var selectedRateType:  String
    var amountFieldFocused: FocusState<Bool>.Binding

    let maxAmount:        Double
    let tenureOptions:    [Int]
    let calculatedEMI:    Double
    let interestRate:     Double
    let totalPayable:     Double
    let totalInterest:    Double
    let parsedAmount:     Double
    let amountExceedsMax: Bool

    private let rateTypes = ["Flat Interest", "Reducing Balance"]

    var body: some View {
        VStack(spacing: 0) {

            // ── PURPLE TOP: Result
            VStack(spacing: 20) {

                // Monthly EMI label + big number
                VStack(spacing: 6) {
                    Text("Monthly EMI")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.75))

                    Text(calculatedEMI > 0 ? "₹\(Int(calculatedEMI).formatted())" : "—")
                        .font(.system(size: 48, weight: .black))
                        .foregroundColor(.white)
                        .contentTransition(.numericText())
                        .animation(.spring(duration: 0.35), value: calculatedEMI)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 6)

                // Rate badge
                HStack(spacing: 5) {
                    Image(systemName: "percent")
                        .font(.system(size: 12, weight: .bold))
                    Text(String(format: "%.1f%% per annum", interestRate))
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundColor(AppTheme.Colors.primary)
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .background(Color.white)
                .cornerRadius(100)

                // 3-column breakdown
                HStack(spacing: 0) {
                    ResultBreakdownItem(label: "Principal",
                                        value: "₹\(Int(parsedAmount).formatted())",
                                        dot: .white)
                    Rectangle().fill(.white.opacity(0.25)).frame(width: 1, height: 44)
                    ResultBreakdownItem(label: "Interest",
                                        value: "₹\(Int(totalInterest).formatted())",
                                        dot: Color(hex: "C4B0F7"))
                    Rectangle().fill(.white.opacity(0.25)).frame(width: 1, height: 44)
                    ResultBreakdownItem(label: "Total Payable",
                                        value: "₹\(Int(totalPayable).formatted())",
                                        dot: Color(hex: "F0EDFF"))
                }
                .background(Color.white.opacity(0.12))
                .cornerRadius(16)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 22)
            .background(AppTheme.Colors.primary)

            // ── WHITE BOTTOM: Amount + Slider + Tenure + Interest Type
            VStack(spacing: 0) {

                // Category Selection Dropdown Menu
                VStack(alignment: .leading, spacing: 8) {
                    Text("Loan Category")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(AppTheme.Colors.textSecondary)

                    Menu {
                        ForEach(MockData.loanTypes) { item in
                            Button {
                                withAnimation {
                                    selectedTypeItem = item
                                }
                            } label: {
                                Label(item.name, systemImage: item.systemImage)
                            }
                        }
                    } label: {
                        HStack {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color(hex: selectedTypeItem.iconBg))
                                    .frame(width: 32, height: 32)
                                Image(systemName: selectedTypeItem.systemImage)
                                    .font(.system(size: 14))
                                    .foregroundColor(Color(hex: selectedTypeItem.iconFg))
                            }

                            Text(selectedTypeItem.name)
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(AppTheme.Colors.textPrimary)

                            Spacer()

                            Image(systemName: "chevron.down")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(AppTheme.Colors.textSecondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(AppTheme.Colors.background.opacity(0.4))
                        .cornerRadius(10)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 8)

                divider

                // Amount row
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center) {
                        Text("Loan Amount")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(AppTheme.Colors.textSecondary)
                        Spacer()
                        // Tappable amount — shows text field when focused
                        HStack(spacing: 2) {
                            Text("₹")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(AppTheme.Colors.primary)
                            TextField("0", text: $loanAmountText)
                                .keyboardType(.numberPad)
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(AppTheme.Colors.primary)
                                .multilineTextAlignment(.trailing)
                                .focused(amountFieldFocused)
                                .frame(minWidth: 60, maxWidth: 140)
                                .onChange(of: loanAmountText) { _, val in
                                    let clean = val.replacingOccurrences(of: ",", with: "")
                                    if let d = Double(clean) {
                                        sliderAmount = min(max(d, 0), maxAmount)
                                    } else if clean.isEmpty {
                                        sliderAmount = 0
                                    }
                                }
                        }
                    }

                    // Slider
                    Slider(value: $sliderAmount, in: 10_000...maxAmount, step: 5_000)
                        .tint(AppTheme.Colors.primary)
                        .onChange(of: sliderAmount) { _, val in
                            let s = String(format: "%.0f", val)
                            if s != loanAmountText.replacingOccurrences(of: ",", with: "") {
                                loanAmountText = s
                            }
                        }

                    HStack {
                        Text("₹10,000")
                        Spacer()
                        Text("₹\(Int(maxAmount).formatted())")
                    }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Color.gray.opacity(0.5))

                    if amountExceedsMax {
                        Text("Exceeds max limit of ₹\(Int(maxAmount).formatted())")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(AppTheme.Colors.danger)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 18)

                divider

                // Tenure chips
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Tenure")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(AppTheme.Colors.textSecondary)
                        Spacer()
                        Text("\(selectedTenure) months")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(AppTheme.Colors.primary)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(tenureOptions, id: \.self) { months in
                                Button {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        selectedTenure = months
                                    }
                                } label: {
                                    Text("\(months) mo")
                                        .font(.system(size: 13,
                                                      weight: selectedTenure == months ? .bold : .semibold))
                                        .foregroundColor(
                                            selectedTenure == months ? .white : AppTheme.Colors.textPrimary
                                        )
                                        .padding(.horizontal, 18)
                                        .padding(.vertical, 10)
                                        .background(
                                            Capsule().fill(
                                                selectedTenure == months
                                                ? AppTheme.Colors.primary
                                                : AppTheme.Colors.background
                                            )
                                        )
                                        .shadow(color: selectedTenure == months
                                                ? AppTheme.Colors.primary.opacity(0.25) : .clear,
                                                radius: 5, x: 0, y: 3)
                                }
                                .buttonStyle(.plain)
                                .animation(.easeInOut(duration: 0.15), value: selectedTenure)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    // Tenure slider
                    if tenureOptions.count > 1,
                       let minT = tenureOptions.first,
                       let maxT = tenureOptions.last {
                        Slider(
                            value: Binding(
                                get: { Double(selectedTenure) },
                                set: { newVal in
                                    // Snap to nearest available tenure option
                                    let nearest = tenureOptions.min(by: {
                                        abs(Double($0) - newVal) < abs(Double($1) - newVal)
                                    }) ?? selectedTenure
                                    if nearest != selectedTenure {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                            selectedTenure = nearest
                                        }
                                    }
                                }
                            ),
                            in: Double(minT)...Double(maxT),
                            step: 6
                        )
                        .tint(AppTheme.Colors.primary)

                        HStack {
                            Text("\(minT) mo")
                            Spacer()
                            Text("\(maxT) mo")
                        }
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(Color.gray.opacity(0.5))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 18)

                divider

                // Interest type toggle
                VStack(alignment: .leading, spacing: 10) {
                    Text("Interest Type")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(AppTheme.Colors.textSecondary)

                    HStack(spacing: 0) {
                        ForEach(rateTypes, id: \.self) { option in
                            Button {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    selectedRateType = option
                                }
                            } label: {
                                Text(option)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(
                                        selectedRateType == option ? .white : AppTheme.Colors.primary
                                    )
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(
                                        selectedRateType == option
                                        ? AppTheme.Colors.primary
                                        : Color.clear
                                    )
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(AppTheme.Colors.primaryLight)
                    .cornerRadius(14)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 18)
            }
            .background(AppTheme.Colors.surface)
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: AppTheme.Colors.primary.opacity(0.15), radius: 16, x: 0, y: 6)
    }

    private var divider: some View {
        Rectangle()
            .fill(AppTheme.Colors.background)
            .frame(height: 1)
    }
}

// MARK: - Result Breakdown Item
private struct ResultBreakdownItem: View {
    let label: String; let value: String; let dot: Color
    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 5) {
                Circle().fill(dot).frame(width: 7, height: 7)
                Text(label)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(.white.opacity(0.75))
            }
            Text(value)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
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
                    .font(.system(size: 13))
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
