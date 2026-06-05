// EMICalculatorView.swift
// lms

import SwiftUI

// MARK: - LoanType Display Extensions

extension LoanType {
    var displayName: String {
        switch self {
        case .home:       return "Home Loan"
        case .personal:   return "Personal Loan"
        case .vehicle:    return "Auto Loan"
        case .education:  return "Education Loan"
        case .business:   return "Business Loan"
        case .gold:       return "Gold Loan"
        case .insurance:  return "Insurance Loan"
        case .taxation:   return "Taxation Loan"
        case .quick:      return "Quick Loan"
        case .government: return "Government Loan"
        }
    }

    var iconName: String {
        switch self {
        case .home:       return "house.fill"
        case .personal:   return "person.fill"
        case .vehicle:    return "car.fill"
        case .education:  return "graduationcap.fill"
        case .business:   return "briefcase.fill"
        case .gold:       return "crown.fill"
        case .insurance:  return "shield.fill"
        case .taxation:   return "percent"
        case .quick:      return "bolt.fill"
        case .government: return "building.columns.fill"
        }
    }
}

// MARK: - Private Color Helpers

private let cPurple   = Color(hex: "6C47FF")
private let cBgTint   = Color(hex: "F3F2FF")
private let cIconBg   = Color(hex: "EEEDFE")
private let cBorder   = Color(hex: "DDDAFF")
private let cDeepText = Color(hex: "3C3489")
private let cGreen    = Color(hex: "1D9E75")
private let cAmber    = Color(hex: "EF9F27")
private let cGreenBg  = Color(hex: "EDFAF4")
private let cAmberBg  = Color(hex: "FFF7E6")
private let cGreenLt  = Color(hex: "7DFFC5")
private let cAmberLt  = Color(hex: "FFD77A")

private let heroGradient = LinearGradient(
    colors: [Color(hex: "7B5FFF"), Color(hex: "5B37E0")],
    startPoint: .topLeading,
    endPoint: .bottomTrailing
)

// MARK: - EMI Calculator View

struct EMICalculatorView: View {
    var selectedProduct: LoanProduct?
    var allProducts: [LoanProduct] = []
    @State private var calcVM = EMICalculatorViewModel()
    @State private var showLoanTypePicker = false
    @State private var loanAmountText: String = "500000"
    @FocusState private var amountFocused: Bool
    @State private var showingScheduleSheet = false

    var body: some View {
        VStack(spacing: 0) {

            // ━━━ 1. Hero Card ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
            heroCard

            // ━━━ 2. Controls ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
            VStack(spacing: 0) {
                loanCategorySection
                sectionDivider
                loanAmountSection
                sectionDivider
                tenureSection
                
                sectionDivider
                
                Button {
                    showingScheduleSheet = true
                } label: {
                    Text("View Repayment Schedule")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(cPurple)
                        .cornerRadius(12)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .sheet(isPresented: $showingScheduleSheet) {
                    EMIScheduleView(calcVM: calcVM)
                }
            }
            .background(AppTheme.Colors.surface)
        }
        .onAppear {
            calcVM.allProducts = allProducts
            if let p = selectedProduct {
                calcVM.selectedProduct = p
                calcVM.selectedLoanType = p.loanType
                loanAmountText = String(format: "%.0f", calcVM.loanAmount)
            }
        }
        .onChange(of: selectedProduct) { _, newProduct in
            if let p = newProduct {
                calcVM.selectedProduct = p
                calcVM.selectedLoanType = p.loanType
                loanAmountText = String(format: "%.0f", calcVM.loanAmount)
            }
        }
        .onChange(of: allProducts) { _, products in
            calcVM.allProducts = products
            // Re-select to pick up any updated rates
            if let current = calcVM.selectedProduct,
               let refreshed = products.first(where: { $0.id == current.id }) {
                calcVM.selectedProduct = refreshed
            }
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: Color(hex: "7B5FFF").opacity(0.15), radius: 16, x: 0, y: 6)
        .onTapGesture { amountFocused = false }
    }

    // MARK: - 1. Hero Card

    private var heroCard: some View {
        VStack(spacing: 18) {

            // Monthly EMI
            VStack(spacing: 6) {
                Text("Monthly EMI")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white.opacity(0.75))

                Text(calcVM.monthlyEMI > 0 ? calcVM.monthlyEMI.inrFormatted : "—")
                    .font(.system(size: 42, weight: .bold))
                    .foregroundColor(.white)
                    .contentTransition(.numericText())
                    .animation(.spring(duration: 0.4), value: calcVM.monthlyEMI)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 12)

            // Rate breakdown pill — Interest Rate + Penalty Rate = Effective Rate
            HStack(spacing: 0) {
                rateColumn(label: "Interest Rate", value: calcVM.interestRate.percentFormatted, color: .white)
                operatorSign("+")
                rateColumn(
                    label: "Penalty Rate",
                    value: calcVM.penaltyRate > 0
                        ? String(format: "+%.2f%%", calcVM.penaltyRate)
                        : "0.00%",
                    color: calcVM.penaltyRate > 0 ? cAmberLt : cGreenLt
                )
                operatorSign("=")
                rateColumn(label: "Effective", value: calcVM.effectiveRate.percentFormatted, color: .white)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 8)
            .background(Color.white.opacity(0.12))
            .cornerRadius(12)
            .animation(.spring(duration: 0.3), value: calcVM.effectiveRate)

            // Caption
            Text(calcVM.selectedProduct != nil ? "Rates sourced from product details" : "Select a loan category to see rates")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.6))

            // Summary row
            HStack(spacing: 0) {
                summaryColumn(dot: .white, label: "Principal", value: calcVM.loanAmount.inrCompact)
                summaryDivider
                summaryColumn(dot: .white.opacity(0.6), label: "Interest", value: calcVM.totalInterest.inrCompact)
                summaryDivider
                summaryColumn(dot: .white.opacity(0.3), label: "Total Payable", value: calcVM.totalPayable.inrCompact)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 8)
            .background(Color.white.opacity(0.12))
            .cornerRadius(12)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 24)
        .background(heroGradient)
    }

    // MARK: - 2. Controls — Loan Category

    private var loanCategorySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Loan Category")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.secondary)

            Button { showLoanTypePicker = true } label: {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color(UIColor.tertiarySystemFill))
                            .frame(width: 40, height: 40)
                        Image(systemName: calcVM.selectedLoanType.iconName)
                            .font(.system(size: 16))
                            .foregroundColor(cPurple)
                    }
                    Text(calcVM.selectedLoanType.displayName)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.primary)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(AppTheme.Colors.background)
                .cornerRadius(12)
            }
            .buttonStyle(.plain)
            .sheet(isPresented: $showLoanTypePicker) {
                NavigationStack {
                    List {
                        // Show products from the backend if available; otherwise fall back to all loan types
                        if !calcVM.allProducts.isEmpty {
                            ForEach(calcVM.allProducts) { product in
                                Button {
                                    withAnimation(.spring(duration: 0.3)) {
                                        calcVM.selectedProduct = product
                                        calcVM.selectedLoanType = product.loanType
                                        loanAmountText = String(format: "%.0f", calcVM.loanAmount)
                                    }
                                    showLoanTypePicker = false
                                } label: {
                                    HStack(spacing: 12) {
                                        ZStack {
                                            Circle()
                                                .fill(Color(UIColor.tertiarySystemFill))
                                                .frame(width: 36, height: 36)
                                            Image(systemName: product.loanType.iconName)
                                                .font(.system(size: 15))
                                                .foregroundColor(cPurple)
                                        }
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(product.name)
                                                .font(.system(size: 16, weight: .medium))
                                                .foregroundColor(.primary)
                                            Text(String(format: "%.2f%% p.a.", product.interestRate))
                                                .font(.system(size: 12))
                                                .foregroundColor(.secondary)
                                        }
                                        Spacer()
                                        if calcVM.selectedProduct?.id == product.id {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundColor(cPurple)
                                        }
                                    }
                                }
                            }
                        } else {
                            ForEach(LoanType.allCases, id: \.self) { type in
                                Button {
                                    withAnimation(.spring(duration: 0.3)) {
                                        calcVM.selectedLoanType = type
                                        calcVM.onLoanTypeChanged()
                                    }
                                    showLoanTypePicker = false
                                } label: {
                                    HStack(spacing: 12) {
                                        ZStack {
                                            Circle()
                                                .fill(Color(UIColor.tertiarySystemFill))
                                                .frame(width: 36, height: 36)
                                            Image(systemName: type.iconName)
                                                .font(.system(size: 15))
                                                .foregroundColor(cPurple)
                                        }
                                        Text(type.displayName)
                                            .font(.system(size: 16, weight: .medium))
                                            .foregroundColor(.primary)
                                        Spacer()
                                        if calcVM.selectedLoanType == type {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundColor(cPurple)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .navigationTitle("Select Loan Category")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button { showLoanTypePicker = false
                            } label: {
                                Image(systemName: "checkmark")
                            }
                            .buttonStyle(.glassProminent)
                        }
                    }
                }
                .presentationDetents([.large])
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    // MARK: - 2. Controls — Loan Amount

    private var loanAmountSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Loan Amount")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.secondary)
                Spacer()
                HStack(spacing: 0) {
                    Text("₹")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(cPurple)
                    TextField("0", text: $loanAmountText)
                        .keyboardType(.numberPad)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(cPurple)
                        .focused($amountFocused)
                        .fixedSize()
                        .onChange(of: loanAmountText) {
                            let clean = loanAmountText.replacingOccurrences(of: ",", with: "")
                            if let val = Double(clean) {
                                calcVM.loanAmount = val.clamped(to: calcVM.amountRange)
                            }
                        }
                }
            }

            Slider(value: $calcVM.loanAmount, in: calcVM.amountRange, step: 10_000)
                .tint(cPurple)
                .onChange(of: calcVM.loanAmount) {
                    if !amountFocused {
                        loanAmountText = calcVM.loanAmount.inrRaw
                    }
                }

            HStack {
                Text(calcVM.amountRange.lowerBound.inrCompact)
                Spacer()
                Text(calcVM.amountRange.upperBound.inrCompact)
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(.gray.opacity(0.5))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .onAppear { loanAmountText = calcVM.loanAmount.inrRaw }
    }

    // MARK: - 2. Controls — Tenure

    private var tenureSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Tenure")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.secondary)
                Spacer()
                Text("\(calcVM.tenureMonths) months")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(cPurple)
                    .contentTransition(.numericText())
                    .animation(.spring(duration: 0.3), value: calcVM.tenureMonths)
            }


            Slider(
                value: Binding(
                    get: { Double(calcVM.tenureMonths) },
                    set: { calcVM.tenureMonths = Int($0) }
                ),
                in: calcVM.tenureRange,
                step: 6
            )
            .tint(cPurple)

            HStack {
                Text("\(Int(calcVM.tenureRange.lowerBound)) mo")
                Spacer()
                Text("\(Int(calcVM.tenureRange.upperBound)) mo")
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(.gray.opacity(0.5))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }



    // MARK: - Small Helpers

    private var sectionDivider: some View {
        Divider().padding(.leading, 20)
    }

    private func rateColumn(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 3) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(.white.opacity(0.6))
                .kerning(0.3)
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundColor(color)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity)
    }

    private func operatorSign(_ op: String) -> some View {
        Text(op)
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(.white.opacity(0.5))
    }

    private func summaryColumn(dot: Color, label: String, value: String) -> some View {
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
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity)
    }

    private var summaryDivider: some View {
        Rectangle().fill(.white.opacity(0.3)).frame(width: 1, height: 44)
    }


    private func tenureChipLabel(_ months: Int) -> String {
        months >= 12 ? "\(months / 12)yr" : "\(months)mo"
    }

}


// MARK: - Previews

#Preview("EMI Calculator") {
    EMICalculatorView()
}
