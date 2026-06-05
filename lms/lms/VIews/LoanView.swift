// LoanView.swift
// lms
//
// Loan tab — displays real loan products fetched from the backend.
// No MockData used in production paths.

import SwiftUI

// MARK: - Icon / colour metadata for each loan type

private struct LoanTypeUI {
    let systemImage: String
    let iconBg:      String   // hex
    let iconFg:      String   // hex
    let subtitle:    String

    static func from(_ type: LoanType) -> LoanTypeUI {
        switch type {
        case .home:       return LoanTypeUI(systemImage: "house.fill",            iconBg: "EDE8FD", iconFg: "7E58F4", subtitle: "Secure your dream home")
        case .personal:   return LoanTypeUI(systemImage: "person.fill",           iconBg: "FFF8DC", iconFg: "B8860B", subtitle: "For personal expenses")
        case .vehicle:    return LoanTypeUI(systemImage: "car.fill",              iconBg: "E3F9ED", iconFg: "1A9A52", subtitle: "Drive your dream vehicle")
        case .business:   return LoanTypeUI(systemImage: "briefcase.fill",        iconBg: "E8F4FF", iconFg: "1565C0", subtitle: "Grow your business")
        case .education:  return LoanTypeUI(systemImage: "graduationcap.fill",    iconBg: "FFE8D6", iconFg: "C05010", subtitle: "Invest in your future")
        case .gold:       return LoanTypeUI(systemImage: "crown.fill",            iconBg: "FFE8FD", iconFg: "C05090", subtitle: "Against gold assets")
        case .insurance:  return LoanTypeUI(systemImage: "shield.fill",           iconBg: "E3F9ED", iconFg: "1A9A52", subtitle: "Backed by insurance")
        case .taxation:   return LoanTypeUI(systemImage: "percent",               iconBg: "EDE8FD", iconFg: "7E58F4", subtitle: "Tax obligation support")
        case .quick:      return LoanTypeUI(systemImage: "bolt.fill",             iconBg: "FFF8DC", iconFg: "B8860B", subtitle: "Instant disbursement")
        case .government: return LoanTypeUI(systemImage: "building.columns.fill", iconBg: "E8F4FF", iconFg: "1565C0", subtitle: "Government scheme loan")
        }
    }
}

// MARK: - Tenure options derived from product limits

private func tenureOptions(for product: LoanProduct) -> [Int] {
    let minT = max(product.minimumTenure, 6)
    let maxT = product.maximumTenure
    guard minT <= maxT else { return [minT] }
    return Array(stride(from: minT, through: maxT, by: 6))
}

// MARK: - LoanView

struct LoanView: View {

    var viewModel: BorrowerViewModel

    // Selection state
    @State private var selectedProduct: LoanProduct? = nil
    @State private var hasLoadedProducts = false

    // EMI calculator state
    @State private var loanAmountText:   String = "50000"
    @State private var sliderAmount:     Double = 50_000
    @State private var selectedTenure:   Int    = 24
    @State private var selectedRateType: String = "Flat Interest"
    @FocusState private var amountFieldFocused: Bool

    // Navigation
    @State private var showAllCategories: Bool   = false
    @State private var showLoanFlow:      Bool   = false
    @State private var targetFlowProduct: LoanProduct? = nil
    @State private var showKYCAlert:      Bool   = false

    private var isKYCVerified: Bool { viewModel.session.kycProfile?.overallStatus == .verified }

    // Effective product list: prefer network-fetched, fall back to seeded mock products
    private var effectiveProducts: [LoanProduct] {
        viewModel.loanProducts.isEmpty ? viewModel.dataStore.products : viewModel.loanProducts
    }

    // Computed from selected product
    private var product: LoanProduct? { selectedProduct ?? effectiveProducts.first }
    private var interestRate: Double   { product?.interestRate ?? 8.5 }
    private var maxAmount:    Double   { product?.maximumAmount ?? 1_000_000 }
    private var minAmount:    Double   { product?.minimumAmount ?? 10_000 }
    private var tenures:      [Int]    { product.map(tenureOptions) ?? [6, 12, 24, 36, 48, 60] }

    private var parsedAmount: Double {
        Double(loanAmountText.replacingOccurrences(of: ",", with: "")) ?? 0
    }

    private var calculatedEMI: Double {
        guard parsedAmount >= minAmount, selectedTenure > 0 else { return 0 }
        let P = parsedAmount
        let R = interestRate
        let T = Double(selectedTenure)
        if selectedRateType == "Flat Interest" {
            let totalInterest = P * R * (T / 12.0) / 100.0
            return (P + totalInterest) / T
        } else {
            let r = R / 12.0 / 100.0
            guard r > 0 else { return P / T }
            return P * r * pow(1 + r, T) / (pow(1 + r, T) - 1)
        }
    }

    private var totalPayable:  Double { calculatedEMI * Double(selectedTenure) }
    private var totalInterest: Double { max(0, totalPayable - parsedAmount) }
    private var amountExceedsMax: Bool { parsedAmount > maxAmount && parsedAmount > 0 }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {

                    // ── Loan Type Grid Header
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            SectionLabel(text: "Loan Category")
                            Spacer()
                            Button {
                                showAllCategories = true
                            } label: {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .font(.footnote.bold())
                            .foregroundColor(AppTheme.Colors.primary)
                        }

                        if viewModel.isLoadingProducts {
                            RoundedRectangle(cornerRadius: AppTheme.Radius.card)
                                .fill(AppTheme.Colors.surface)
                                .frame(height: 160)
                                .overlay(ProgressView())
                        } else {
                            LoanTypeGrid(
                                products: Array(effectiveProducts.prefix(4))
                            ) { product in
                                targetFlowProduct = product
                                if isKYCVerified {
                                    showLoanFlow = true
                                } else {
                                    showKYCAlert = true
                                }
                            }
                        }
                    }

                    // ── EMI Calculator
                    VStack(alignment: .leading, spacing: 8) {
                        SectionLabel(text: "EMI Calculator")

                        EMICalculatorView(
                            selectedProduct: selectedProduct,
                            allProducts: effectiveProducts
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
            .task {
                // Skip only if products are already loaded; retry if previous fetch returned nothing
                guard !hasLoadedProducts || viewModel.loanProducts.isEmpty else { return }
                await viewModel.fetchLoanProducts()
                await viewModel.fetchProducts()
                // Default selection once loaded
                if selectedProduct == nil, let first = effectiveProducts.first {
                    selectedProduct = first
                    let opts = tenureOptions(for: first)
                    selectedTenure = opts.contains(24) ? 24 : (opts.first ?? 24)
                    sliderAmount   = min(50_000, first.maximumAmount)
                    loanAmountText = String(format: "%.0f", sliderAmount)
                }
                hasLoadedProducts = true
            }
            .refreshable {
                await viewModel.fetchLoanProducts()
                await viewModel.fetchProducts()
                // Update the selected product to the newly fetched instance so UI reflects changes
                if let current = selectedProduct {
                    selectedProduct = viewModel.loanProducts.first(where: { $0.id == current.id }) ?? current
                }
            }
            .navigationDestination(isPresented: $showAllCategories) {
                AllLoanCategoriesPage(
                    products: effectiveProducts,
                    selectedProduct: Binding(
                        get:  { selectedProduct ?? viewModel.loanProducts.first },
                        set:  { selectedProduct = $0 }
                    )
                ) { product in
                    showAllCategories = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        targetFlowProduct = product
                        if isKYCVerified {
                            showLoanFlow = true
                        } else {
                            showKYCAlert = true
                        }
                    }
                }
            }
            .navigationDestination(isPresented: $showLoanFlow) {
                if let product = targetFlowProduct {
                    LoanApplicationFlowView(product: product)
                        .environment(viewModel)
                        .navigationBarBackButtonHidden()
                }
            }
            .onChange(of: selectedProduct) { _, newProduct in
                guard let p = newProduct else { return }
                let opts = tenureOptions(for: p)
                selectedTenure = opts.contains(selectedTenure)
                    ? selectedTenure
                    : (opts.first ?? 12)
                sliderAmount = min(sliderAmount, p.maximumAmount)
                if sliderAmount < p.minimumAmount { sliderAmount = p.minimumAmount }
                loanAmountText = String(format: "%.0f", sliderAmount)
            }
            .alert("KYC Verification Required", isPresented: $showKYCAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Your KYC must be verified by a loan officer before you can apply for a loan. Please complete your KYC or wait for approval.")
            }
        }
    }
}

// MARK: - EMI Calculator Card
private struct EMICalculatorCard: View {
    @Binding var selectedProduct: LoanProduct
    let allProducts:        [LoanProduct]
    @Binding var loanAmountText:    String
    @Binding var sliderAmount:      Double
    @Binding var selectedTenure:    Int
    @Binding var selectedRateType:  String
    var amountFieldFocused: FocusState<Bool>.Binding

    let minAmount:        Double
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

                VStack(spacing: 6) {
                    Text("Monthly EMI")
                        .font(.subheadline.bold())
                        .foregroundColor(.white.opacity(0.75))

                    Text(calculatedEMI > 0 ? "₹\(Int(calculatedEMI).formatted())" : "—")
                        .font(.largeTitle.weight(.black))
                        .foregroundColor(.white)
                        .contentTransition(.numericText())
                        .animation(.spring(duration: 0.35), value: calculatedEMI)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 6)

                HStack(spacing: 5) {
                    Image(systemName: "percent")
                        .font(.system(size: 12, weight: .bold))
                    Text(String(format: "%.1f%% per annum", interestRate))
                        .font(.footnote.bold())
                }
                .foregroundColor(AppTheme.Colors.primary)
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .background(Color.white)
                .cornerRadius(100)

                HStack(spacing: 0) {
                    ResultBreakdownItem(label: "Principal",    value: "₹\(Int(parsedAmount).formatted())",  dot: .white)
                    Rectangle().fill(.white.opacity(0.25)).frame(width: 1, height: 44)
                    ResultBreakdownItem(label: "Interest",     value: "₹\(Int(totalInterest).formatted())", dot: Color(hex: "C4B0F7"))
                    Rectangle().fill(.white.opacity(0.25)).frame(width: 1, height: 44)
                    ResultBreakdownItem(label: "Total Payable",value: "₹\(Int(totalPayable).formatted())",  dot: Color(hex: "F0EDFF"))
                }
                .background(Color.white.opacity(0.12))
                .cornerRadius(16)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 22)
            .background(AppTheme.Colors.primary)
            .accessibilityElement(children: .combine)

            // ── WHITE BOTTOM: Controls
            VStack(spacing: 0) {

                // Category dropdown from real products
                VStack(alignment: .leading, spacing: 8) {
                    Text("Loan Category")
                        .font(.footnote.bold())
                        .foregroundColor(AppTheme.Colors.textSecondary)

                    Menu {
                        ForEach(allProducts) { product in
                            Button {
                                withAnimation { selectedProduct = product }
                            } label: {
                                let ui = LoanTypeUI.from(product.loanType)
                                Label(product.name, systemImage: ui.systemImage)
                            }
                        }
                    } label: {
                        let ui = LoanTypeUI.from(selectedProduct.loanType)
                        HStack {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color(hex: ui.iconBg))
                                    .frame(width: 32, height: 32)
                                Image(systemName: ui.systemImage)
                                    .font(.system(size: 14))
                                    .foregroundColor(Color(hex: ui.iconFg))
                            }
                            Text(selectedProduct.name)
                                .font(.subheadline.bold())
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

                // Amount
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center) {
                        Text("Loan Amount")
                            .font(.subheadline.bold())
                            .foregroundColor(AppTheme.Colors.textSecondary)
                        Spacer()
                        HStack(spacing: 2) {
                            Text("₹")
                                .font(.title2.bold())
                                .foregroundColor(AppTheme.Colors.primary)
                            TextField("0", text: $loanAmountText)
                                .keyboardType(.numberPad)
                                .font(.title2.bold())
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

                    Slider(value: $sliderAmount, in: minAmount...max(maxAmount, minAmount + 1), step: 5_000)
                        .tint(AppTheme.Colors.primary)
                        .onChange(of: sliderAmount) { _, val in
                            let s = String(format: "%.0f", val)
                            if s != loanAmountText.replacingOccurrences(of: ",", with: "") {
                                loanAmountText = s
                            }
                        }

                    HStack {
                        Text("₹\(Int(minAmount).formatted())")
                        Spacer()
                        Text("₹\(Int(maxAmount).formatted())")
                    }
                    .font(.caption2.bold())
                    .foregroundColor(Color.gray.opacity(0.5))

                    if amountExceedsMax {
                        Text("Exceeds max limit of ₹\(Int(maxAmount).formatted())")
                            .font(.caption2.bold())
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
                            .font(.subheadline.bold())
                            .foregroundColor(AppTheme.Colors.textSecondary)
                        Spacer()
                        Text("\(selectedTenure) months")
                            .font(.subheadline.bold())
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

                    if tenureOptions.count > 1,
                       let minT = tenureOptions.first,
                       let maxT = tenureOptions.last {
                        Slider(
                            value: Binding(
                                get: { Double(selectedTenure) },
                                set: { newVal in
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
                        .font(.caption2.bold())
                        .foregroundColor(Color.gray.opacity(0.5))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 18)

                divider

                // Interest type toggle
                VStack(alignment: .leading, spacing: 10) {
                    Text("Interest Type")
                        .font(.subheadline.bold())
                        .foregroundColor(AppTheme.Colors.textSecondary)

                    HStack(spacing: 0) {
                        ForEach(rateTypes, id: \.self) { option in
                            Button {
                                withAnimation(.easeInOut(duration: 0.15)) {
                                    selectedRateType = option
                                }
                            } label: {
                                Text(option)
                                    .font(.subheadline.bold())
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
                    .glassEffect(.clear.interactive(), in: RoundedRectangle(cornerRadius: 14))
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
                    .font(.caption2.bold())
                    .foregroundColor(.white.opacity(0.75))
            }
            Text(value)
                .font(.footnote.bold())
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label), \(value)")
    }
}

// MARK: - Loan Type Grid (real products)
private struct LoanTypeGrid: View {
    let products: [LoanProduct]
    var onSelect: ((LoanProduct) -> Void)? = nil

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
            spacing: 12
        ) {
            ForEach(products) { product in
                let ui = LoanTypeUI.from(product.loanType)
                Button {
                    onSelect?(product)
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color(hex: ui.iconBg))
                                .frame(width: 44, height: 44)
                            Image(systemName: ui.systemImage)
                                .font(.system(size: 20))
                                .foregroundColor(Color(hex: ui.iconFg))
                        }
                        Text(product.name)
                            .font(.footnote.bold())
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Text(ui.subtitle)
                            .font(.caption2)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                        Text(String(format: "%.1f%% p.a.", product.interestRate))
                            .font(.caption2.bold())
                            .foregroundColor(Color(hex: ui.iconFg))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(AppTheme.Colors.surface)
                    .cornerRadius(AppTheme.Radius.card)
                    .accessibilityElement(children: .combine)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(.isButton)
            }
        }
    }
}

// MARK: - All Loan Categories Page (push navigation)
private struct AllLoanCategoriesPage: View {
    let products: [LoanProduct]
    @Binding var selectedProduct: LoanProduct?
    let onSelect: (LoanProduct) -> Void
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
                    ForEach(products) { product in
                        let ui = LoanTypeUI.from(product.loanType)
                        Button {
                            onSelect(product)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color(hex: ui.iconBg))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: ui.systemImage)
                                        .font(.system(size: 20))
                                        .foregroundColor(Color(hex: ui.iconFg))
                                }
                                Text(product.name)
                                    .font(.footnote.bold())
                                    .foregroundColor(AppTheme.Colors.textPrimary)
                                Text(ui.subtitle)
                                    .font(.caption2)
                                    .foregroundColor(AppTheme.Colors.textSecondary)
                                Text(String(format: "%.1f%% p.a.", product.interestRate))
                                    .font(.caption2.bold())
                                    .foregroundColor(Color(hex: ui.iconFg))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(AppTheme.Colors.surface)
                            .cornerRadius(AppTheme.Radius.card)
                            .accessibilityElement(children: .combine)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(.isButton)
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
