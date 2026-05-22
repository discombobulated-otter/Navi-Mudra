
import SwiftUI
import PhotosUI

// MARK: - Root Flow View
// Entry point. Initialise with a LoanProduct and present as a sheet or full-screen cover.
// All model types (LoanApplicationStep, LoanDocumentRequirement, etc.) live in
// LoanApplicationFlowViewModel.swift — do NOT redeclare them here.

struct LoanApplicationFlowView: View {
    @Environment(BorrowerViewModel.self) private var borrowerVM
    @State private var flowVM: LoanApplicationFlowViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var showExitAlert = false

    init(product: LoanProduct) {
        _flowVM = State(initialValue: LoanApplicationFlowViewModel(product: product))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "F0EDFF").ignoresSafeArea()

                switch flowVM.currentStep {
                case .loanDetails:
                    LoanDetailsStepView(flowVM: flowVM)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing),
                            removal: .move(edge: .leading)
                        ))

                case .personalDetails:
                    PersonalDetailsStepView(flowVM: flowVM)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing),
                            removal: .move(edge: .leading)
                        ))

                case .uploadDocuments:
                    UploadDocumentsStepView(flowVM: flowVM, borrowerVM: borrowerVM)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing),
                            removal: .move(edge: .leading)
                        ))
                }
            }
            .animation(.easeInOut(duration: 0.28), value: flowVM.currentStep)
            .navigationTitle(flowVM.product.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        if flowVM.currentStep == .loanDetails {
                            showExitAlert = true
                        } else {
                            withAnimation { flowVM.goBack() }
                        }
                    } label: {
                        if flowVM.currentStep == .loanDetails {
                            Image(systemName: "xmark")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Color(.label))
                        } else {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: 14, weight: .medium))
                                Text("Back")
                                    .font(.system(size: 16))
                            }
                            .foregroundStyle(Color.accentColor)
                        }
                    }
                }
            }
            .alert("Exit application?", isPresented: $showExitAlert) {
                Button("Discard", role: .destructive) { dismiss() }
                Button("Continue filling", role: .cancel) {}
            } message: {
                Text("Your progress won't be saved.")
            }
            // Full-screen confirmation overlay when submitted
            .fullScreenCover(isPresented: $flowVM.isSubmitted) {
                if let app = flowVM.submittedApplication {
                    LoanSubmissionConfirmationView(
                        application: app,
                        product: flowVM.product,
                        onDone: { dismiss() }
                    )
                }
            }
        }
        .onAppear {
            flowVM.autoFill(from: borrowerVM.session.profile, kyc: borrowerVM.session.kycProfile)
        }
        .interactiveDismissDisabled()
    }
}

// MARK: - Step Header (progress bar + step label)

private struct FlowStepHeader: View {
    let step: LoanApplicationStep
    let accentColor: Color

    private var stepLabel: String {
        switch step {
        case .loanDetails:     return "Loan details"
        case .personalDetails: return "Personal details"
        case .uploadDocuments: return "Upload documents"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(stepLabel)
                    .font(.system(size: 20, weight: .semibold))
                Spacer()
                Text("Step \(step.rawValue) of \(LoanApplicationStep.allCases.count)")
                    .font(.system(size: 12))
                    .foregroundStyle(Color(.secondaryLabel))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.systemFill)).frame(height: 4)
                    Capsule()
                        .fill(accentColor)
                        .frame(
                            width: geo.size.width * (Double(step.rawValue) / Double(LoanApplicationStep.allCases.count)),
                            height: 4
                        )
                        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: step.rawValue)
                }
            }
            .frame(height: 4)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 20)
    }
}

// MARK: - Step 1: Loan Details

private struct LoanDetailsStepView: View {
    @Bindable var flowVM: LoanApplicationFlowViewModel

    private var product: LoanProduct { flowVM.product }

    // Slider step — round to nearest 10k
    private var amountStep: Double { 10_000 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {

                FlowStepHeader(step: .loanDetails, accentColor: loanAccentColor(product.loanType))

                // ── Loan amount card ──────────────────────────────────────
                GroupBox {
                    VStack(spacing: 16) {
                        // Big display
                        VStack(spacing: 2) {
                            Text("₹\(Int(flowVM.requestedAmount).inrFormatted)")
                                .font(.system(size: 34, weight: .semibold, design: .rounded))
                                .foregroundStyle(loanAccentColor(product.loanType))
                            Text("Loan amount")
                                .font(.system(size: 12))
                                .foregroundStyle(Color(.secondaryLabel))
                        }
                        .frame(maxWidth: .infinity)

                        Slider(
                            value: $flowVM.requestedAmount,
                            in: product.minimumAmount...product.maximumAmount,
                            step: amountStep
                        )
                        .tint(loanAccentColor(product.loanType))

                        HStack {
                            Text("₹\(Int(product.minimumAmount).inrFormatted)")
                            Spacer()
                            Text("₹\(Int(product.maximumAmount).inrFormatted)")
                        }
                        .font(.system(size: 11))
                        .foregroundStyle(Color(.tertiaryLabel))

                        // Quick-pick chips
                        quickAmountChips
                    }
                } label: {
                    Label("How much do you need?", systemImage: "indianrupeesign.circle")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color(.secondaryLabel))
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)

                // ── Tenure card ───────────────────────────────────────────
                GroupBox {
                    VStack(spacing: 16) {
                        VStack(spacing: 2) {
                            Text(tenureDisplay)
                                .font(.system(size: 26, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color(.label))
                            Text("Repayment tenure")
                                .font(.system(size: 12))
                                .foregroundStyle(Color(.secondaryLabel))
                        }
                        .frame(maxWidth: .infinity)

                        Slider(
                            value: Binding(
                                get: { Double(flowVM.tenureMonths) },
                                set: { flowVM.tenureMonths = Int($0) }
                            ),
                            in: Double(product.minimumTenure)...Double(product.maximumTenure),
                            step: 12
                        )
                        .tint(loanAccentColor(product.loanType))

                        HStack {
                            Text("\(product.minimumTenure / 12) yr")
                            Spacer()
                            Text("\(product.maximumTenure / 12) yr")
                        }
                        .font(.system(size: 11))
                        .foregroundStyle(Color(.tertiaryLabel))

                        quickTenureChips
                    }
                } label: {
                    Label("Repayment tenure", systemImage: "calendar")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color(.secondaryLabel))
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)

                // ── EMI summary card ──────────────────────────────────────
                GroupBox {
                    VStack(spacing: 0) {
                        EMISummaryRow(label: "Est. monthly EMI",
                                     value: "₹\(Int(flowVM.estimatedMonthlyEMI).inrFormatted)",
                                     highlight: true,
                                     color: loanAccentColor(product.loanType))
                        Divider()
                        EMISummaryRow(label: "Interest rate", value: "\(String(format: "%.1f", product.interestRate))% p.a.")
                        Divider()
                        EMISummaryRow(label: "Processing fee", value: "₹\(Int(product.processingFee).inrFormatted)")
                        Divider()
                        EMISummaryRow(
                            label: "Total repayment",
                            value: "₹\(Int(flowVM.estimatedMonthlyEMI * Double(flowVM.tenureMonths)).inrFormatted)"
                        )
                    }
                } label: {
                    Label("EMI breakdown", systemImage: "chart.bar")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color(.secondaryLabel))
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
        }
        .safeAreaInset(edge: .bottom) {
            FlowContinueButton(title: "Continue", accentColor: loanAccentColor(product.loanType)) {
                withAnimation { flowVM.goNext() }
            }
        }
    }

    private var tenureDisplay: String {
        let years = flowVM.tenureMonths / 12
        let months = flowVM.tenureMonths % 12
        if months == 0 { return "\(years) years" }
        return "\(years) yr \(months) mo"
    }

    private var quickAmountChips: some View {
        let options: [Double] = [500_000, 1_000_000, 2_000_000, 5_000_000]
            .filter { $0 >= product.minimumAmount && $0 <= product.maximumAmount }
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options, id: \.self) { amt in
                    quickChip(
                        label: amt >= 100_000 ? "₹\(Int(amt / 100_000))L" : "₹\(Int(amt / 1000))K",
                        isSelected: Int(flowVM.requestedAmount) == Int(amt),
                        color: loanAccentColor(product.loanType),
                        action: { flowVM.requestedAmount = amt }
                    )
                }
            }
        }
    }

    private var quickTenureChips: some View {
        let options = [12, 24, 60, 120, 180, 240]
            .filter { $0 >= product.minimumTenure && $0 <= product.maximumTenure }
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options, id: \.self) { m in
                    quickChip(
                        label: m >= 12 ? "\(m / 12)yr" : "\(m)mo",
                        isSelected: flowVM.tenureMonths == m,
                        color: loanAccentColor(product.loanType),
                        action: { flowVM.tenureMonths = m }
                    )
                }
            }
        }
    }

    private func quickChip(label: String, isSelected: Bool, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 13, weight: isSelected ? .medium : .regular))
                .padding(.horizontal, 14).padding(.vertical, 7)
                .background(isSelected ? color : Color(.secondarySystemFill))
                .foregroundStyle(isSelected ? .white : Color(.label))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
    }
}

private struct EMISummaryRow: View {
    let label: String
    let value: String
    var highlight: Bool = false
    var color: Color = Color(.label)

    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 14, weight: highlight ? .medium : .regular))
                .foregroundStyle(highlight ? Color(.label) : Color(.secondaryLabel))
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: highlight ? .semibold : .medium))
                .foregroundStyle(highlight ? color : Color(.label))
        }
        .padding(.vertical, 11)
    }
}

// MARK: - Step 2: Personal Details

private struct PersonalDetailsStepView: View {
    @Bindable var flowVM: LoanApplicationFlowViewModel
    @State private var showValidation = false
    @State private var showDatePicker = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {

                FlowStepHeader(step: .personalDetails, accentColor: loanAccentColor(flowVM.product.loanType))

                // ── KYC pre-filled banner ─────────────────────────────────
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundStyle(.green).font(.system(size: 18))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Details pre-filled from KYC")
                            .font(.system(size: 13, weight: .medium))
                        Text("Review and edit if anything has changed")
                            .font(.system(size: 12)).foregroundStyle(Color(.secondaryLabel))
                    }
                    Spacer()
                }
                .padding(14)
                .background(Color(.systemGreen).opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(.systemGreen).opacity(0.2), lineWidth: 0.5))
                .padding(.horizontal, 16)
                .padding(.bottom, 20)

                // ── Basic info ────────────────────────────────────────────
                GroupBox("Basic information") {
                    VStack(spacing: 0) {
                        FormRow(label: "First name",  icon: "person.fill",         text: $flowVM.firstName,
                                showError: showValidation && flowVM.firstName.trimmed.isEmpty,
                                errorMsg: "Required")
                        Divider().padding(.leading, 44)
                        FormRow(label: "Last name",   icon: "person.fill",         text: $flowVM.lastName,
                                showError: showValidation && flowVM.lastName.trimmed.isEmpty,
                                errorMsg: "Required")
                        Divider().padding(.leading, 44)
                        FormRow(label: "Gender",      icon: "person.2.fill",       text: $flowVM.gender,
                                placeholder: "e.g. Male / Female / Other")
                        Divider().padding(.leading, 44)

                        // DOB row
                        HStack(spacing: 12) {
                            Image(systemName: "calendar")
                                .font(.system(size: 15))
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 32)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Date of birth")
                                    .font(.system(size: 12)).foregroundStyle(Color(.secondaryLabel))
                                Text(flowVM.dateOfBirth, style: .date)
                                    .font(.system(size: 15))
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12)).foregroundStyle(Color(.tertiaryLabel))
                        }
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                        .onTapGesture { showDatePicker.toggle() }

                        if showDatePicker {
                            DatePicker("", selection: $flowVM.dateOfBirth, displayedComponents: .date)
                                .datePickerStyle(.wheel)
                                .labelsHidden()
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 16)

                // ── KYC identity (locked) ─────────────────────────────────
                GroupBox("Identity (from KYC — locked)") {
                    VStack(spacing: 0) {
                        LockedFormRow(label: "PAN number",     icon: "creditcard.fill",  value: flowVM.panNumber)
                        Divider().padding(.leading, 44)
                        LockedFormRow(label: "Aadhaar number", icon: "doc.fill",         value: maskedAadhaar(flowVM.aadharNumber))
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 16)

                // ── Address ───────────────────────────────────────────────
                GroupBox("Current address") {
                    VStack(spacing: 0) {
                        FormRow(label: "Address line 1", icon: "house.fill",       text: $flowVM.addressLine1)
                        Divider().padding(.leading, 44)
                        FormRow(label: "Address line 2", icon: "house.fill",       text: $flowVM.addressLine2,
                                placeholder: "Optional")
                        Divider().padding(.leading, 44)
                        FormRow(label: "City",           icon: "building.2.fill",  text: $flowVM.city)
                        Divider().padding(.leading, 44)
                        FormRow(label: "State",          icon: "map.fill",         text: $flowVM.state)
                        Divider().padding(.leading, 44)
                        FormRow(label: "Pincode",        icon: "mappin.circle.fill", text: $flowVM.pincode,
                                keyboard: .numberPad)
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 16)

                // ── Employment & income ───────────────────────────────────
                GroupBox("Employment & income") {
                    VStack(spacing: 0) {
                        FormRow(label: "Occupation",    icon: "briefcase.fill",  text: $flowVM.occupation,
                                showError: showValidation && flowVM.occupation.trimmed.isEmpty,
                                errorMsg: "Required")
                        Divider().padding(.leading, 44)
                        FormRow(label: "Company name",  icon: "building.2.fill", text: $flowVM.companyName)
                        Divider().padding(.leading, 44)
                        FormRow(label: "Monthly income (₹)", icon: "indianrupeesign.circle.fill",
                                text: $flowVM.monthlyIncome, keyboard: .numberPad,
                                showError: showValidation && flowVM.monthlyIncome.trimmed.isEmpty,
                                errorMsg: "Required")
                        Divider().padding(.leading, 44)
                        FormRow(label: "Existing EMIs/month (₹)", icon: "arrow.triangle.2.circlepath",
                                text: $flowVM.existingDebts, placeholder: "0 if none", keyboard: .numberPad)
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 16)

                // ── Loan purpose ──────────────────────────────────────────
                GroupBox("Loan purpose") {
                    VStack(alignment: .leading, spacing: 10) {
                        if showValidation && flowVM.loanPurpose.trimmed.isEmpty {
                            Text("Please select a purpose")
                                .font(.system(size: 12)).foregroundStyle(.red)
                        }
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(loanPurposeOptions(for: flowVM.product.loanType), id: \.self) { option in
                                    Button(action: { flowVM.loanPurpose = option }) {
                                        Text(option)
                                            .font(.system(size: 13, weight: flowVM.loanPurpose == option ? .medium : .regular))
                                            .padding(.horizontal, 14).padding(.vertical, 8)
                                            .background(flowVM.loanPurpose == option
                                                        ? loanAccentColor(flowVM.product.loanType)
                                                        : Color(.secondarySystemFill))
                                            .foregroundStyle(flowVM.loanPurpose == option ? .white : Color(.label))
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                    .animation(.easeInOut(duration: 0.15), value: flowVM.loanPurpose)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 32)
            }
        }
        .safeAreaInset(edge: .bottom) {
            FlowContinueButton(title: "Continue to documents",
                               accentColor: loanAccentColor(flowVM.product.loanType)) {
                showValidation = true
                guard flowVM.isPersonalDetailsValid else { return }
                withAnimation { flowVM.goNext() }
            }
        }
    }

    private func maskedAadhaar(_ num: String) -> String {
        guard num.count >= 4 else { return num.isEmpty ? "—" : num }
        return "XXXX XXXX " + num.suffix(4)
    }
}

// MARK: - Step 3: Upload Documents

private struct UploadDocumentsStepView: View {
    @Bindable var flowVM: LoanApplicationFlowViewModel
    let borrowerVM: BorrowerViewModel

    @State private var pickingFor: LoanDocumentRequirement?
    @State private var photosItem: PhotosPickerItem?

    private let appAccent = Color(hex: "7E58F4")
    private let appBg     = Color(hex: "F0EDFF")

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {

                FlowStepHeader(step: .uploadDocuments, accentColor: appAccent)

                // ── KYC auto-attached ─────────────────────────────
                if let kyc = borrowerVM.session.kycProfile, !kyc.documents.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.shield.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(.green)
                            Text("From KYC (auto-attached)")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Color(.label))
                        }

                        ForEach(kyc.documents) { doc in
                            HStack(spacing: 12) {
                                Image(systemName: "doc.text.fill")
                                    .font(.system(size: 18))
                                    .foregroundStyle(.green)
                                    .frame(width: 36, height: 36)
                                    .background(.green.opacity(0.1))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(doc.documentType.replacingOccurrences(of: "_", with: " ").capitalized)
                                        .font(.system(size: 14, weight: .medium))
                                    Text("Verified")
                                        .font(.system(size: 12))
                                        .foregroundStyle(.green)
                                }
                                Spacer()
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                                    .font(.system(size: 18))
                            }
                            .padding(12)
                            .background(Color(.systemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding(16)
                    .background(appBg.opacity(0.5))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }

                // ── Required documents ────────────────────────────
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Required Documents")
                            .font(.system(size: 14, weight: .semibold))
                        Spacer()
                        Text("\(flowVM.uploadedCount)/\(flowVM.totalDocCount)")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(appAccent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(appBg)
                            .clipShape(Capsule())
                    }

                    ForEach(flowVM.requiredDocuments) { req in
                        let uploaded = flowVM.uploadedItem(for: req)
                        let isUploaded = uploaded != nil

                        VStack(spacing: 0) {
                            HStack(spacing: 12) {
                                // Icon
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(isUploaded ? Color.green.opacity(0.1) : appBg)
                                        .frame(width: 40, height: 40)
                                    Image(systemName: isUploaded ? "checkmark.circle.fill" : "doc.badge.plus")
                                        .font(.system(size: 18))
                                        .foregroundStyle(isUploaded ? .green : appAccent)
                                }

                                // Text
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(req.displayName)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(Color(.label))
                                        if req.isMandatory {
                                            Text("Required")
                                                .font(.system(size: 10, weight: .semibold))
                                                .foregroundStyle(.white)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(appAccent.opacity(0.8))
                                                .clipShape(Capsule())
                                        }
                                    }
                                    Text(isUploaded ? (uploaded?.fileName ?? "Uploaded") : req.hint)
                                        .font(.system(size: 12))
                                        .foregroundStyle(isUploaded ? .green : Color(.secondaryLabel))
                                        .lineLimit(1)
                                }

                                Spacer()

                                // Action button
                                if isUploaded {
                                    Button { flowVM.removeDocument(for: req) } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 20))
                                            .foregroundStyle(Color(.systemGray3))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)

                            // Upload button
                            Button { pickingFor = req } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: isUploaded ? "arrow.triangle.2.circlepath" : "arrow.up.circle.fill")
                                        .font(.system(size: 13))
                                    Text(isUploaded ? "Replace" : "Upload")
                                        .font(.system(size: 13, weight: .medium))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .foregroundStyle(isUploaded ? Color(.secondaryLabel) : appAccent)
                                .background(isUploaded ? Color(.systemGray6) : appBg)
                            }
                            .buttonStyle(.plain)
                        }
                        .background(Color(.systemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(isUploaded ? Color.green.opacity(0.3) : Color(.separator).opacity(0.3), lineWidth: 1)
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)

                // ── Guidelines ────────────────────────────────────
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "info.circle.fill")
                            .foregroundStyle(appAccent)
                            .font(.system(size: 14))
                        Text("Upload Guidelines")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(.label))
                    }
                    ForEach(["JPG, PNG, PDF — max 5 MB each",
                             "Documents must be clear and fully visible",
                             "All documents must be valid and not expired",
                             "Required docs must be uploaded to submit"], id: \.self) { tip in
                        HStack(alignment: .top, spacing: 8) {
                            Circle()
                                .fill(appAccent.opacity(0.5))
                                .frame(width: 5, height: 5)
                                .padding(.top, 6)
                            Text(tip)
                                .font(.system(size: 12))
                                .foregroundStyle(Color(.secondaryLabel))
                        }
                    }
                }
                .padding(14)
                .background(appBg.opacity(0.5))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .padding(.horizontal, 16)
                .padding(.bottom, 20)

                // ── Submission error ──────────────────────────────
                if let err = flowVM.submissionError {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.red)
                        Text(err).font(.system(size: 13)).foregroundStyle(.red)
                    }
                    .padding(.horizontal, 20).padding(.bottom, 12)
                }
            }
        }
        .photosPicker(
            isPresented: Binding(get: { pickingFor != nil }, set: { if !$0 { pickingFor = nil } }),
            selection: $photosItem,
            matching: .any(of: [.images])
        )
        .onChange(of: photosItem) { _, newItem in
            guard let req = pickingFor, newItem != nil else { return }
            let item = UploadedDocumentItem(
                requiredType: req,
                fileName: "\(req.documentType.replacingOccurrences(of: " ", with: "_")).jpg",
                fileURL: URL(string: "file://uploaded/\(req.documentType.replacingOccurrences(of: " ", with: "_")).jpg")!,
                fileType: .image
            )
            flowVM.attachDocument(item)
            photosItem = nil
            pickingFor = nil
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 6) {
                if !flowVM.allMandatoryUploaded {
                    Text("Upload all required documents to submit")
                        .font(.system(size: 12))
                        .foregroundStyle(Color(.secondaryLabel))
                }
                FlowContinueButton(
                    title: flowVM.isSubmitting ? "Submitting…" : "Submit Application",
                    accentColor: appAccent,
                    isDisabled: !flowVM.allMandatoryUploaded || flowVM.isSubmitting
                ) {
                    Task { await flowVM.submit(using: borrowerVM) }
                }
            }
        }
    }


    private let uploadTips = [
        "Accepted formats: JPG, PNG, PDF (max 5 MB each).",
        "Ensure documents are clear, in-focus, and fully visible.",
        "All documents must be valid and not expired.",
        "Marked required (★) docs must be uploaded to submit.",
    ]
}

// MARK: - Document Upload Row

private struct DocumentUploadRow: View {
    let requirement: LoanDocumentRequirement
    let uploadedItem: UploadedDocumentItem?
    let accentColor: Color
    let onUpload: () -> Void
    let onRemove: () -> Void

    private var isUploaded: Bool { uploadedItem != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: isUploaded ? "checkmark.circle.fill" : "doc.badge.plus")
                    .font(.system(size: 20))
                    .foregroundStyle(isUploaded ? Color(.systemGreen) : accentColor)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(requirement.displayName)
                            .font(.system(size: 14, weight: .medium))
                        if requirement.isMandatory {
                            Text("Required")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.orange)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Color.orange.opacity(0.1))
                                .clipShape(Capsule())
                        }
                    }
                    Text(isUploaded ? (uploadedItem?.fileName ?? "Uploaded") : requirement.hint)
                        .font(.system(size: 12))
                        .foregroundStyle(isUploaded ? Color(.systemGreen) : Color(.secondaryLabel))
                        .lineLimit(2)
                }

                Spacer()

                if isUploaded {
                    Button(action: onRemove) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(Color(.systemGray3))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)

            // Upload / re-upload tap area
            Button(action: onUpload) {
                HStack(spacing: 6) {
                    Image(systemName: isUploaded ? "arrow.triangle.2.circlepath" : "plus")
                        .font(.system(size: 12))
                    Text(isUploaded ? "Replace" : "Upload")
                        .font(.system(size: 13, weight: .medium))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .foregroundStyle(isUploaded ? Color(.secondaryLabel) : accentColor)
                .background(Color(.secondarySystemFill))
            }
            .buttonStyle(.plain)
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(
                    isUploaded ? Color(.systemGreen).opacity(0.5) : Color(.separator).opacity(0.5),
                    lineWidth: isUploaded ? 1 : 0.5
                )
        )
    }
}

// MARK: - KYC Doc attached row (read-only)

private struct KYCDocAttachedRow: View {
    let doc: KYCDocument
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "paperclip.circle.fill")
                .font(.system(size: 18)).foregroundStyle(.green).frame(width: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(doc.documentType.replacingOccurrences(of: "_", with: " ").capitalized)
                    .font(.system(size: 14, weight: .medium))
                Text("Verified during KYC onboarding")
                    .font(.system(size: 12)).foregroundStyle(Color(.secondaryLabel))
            }
            Spacer()
            statusBadge
        }
        .padding(.vertical, 10)
    }

    private var statusBadge: some View {
        let (label, color): (String, Color) = {
            switch doc.verificationStatus {
            case .approved: return ("Verified", .green)
            case .pending:  return ("Pending", .orange)
            case .rejected: return ("Rejected", .red)
            }
        }()
        return Text(label)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(color)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(color.opacity(0.1))
            .clipShape(Capsule())
    }
}

// MARK: - Confirmation screen

struct LoanSubmissionConfirmationView: View {
    let application: LoanApplication
    let product: LoanProduct
    let onDone: () -> Void

    @State private var animateCheck = false
    @State private var showTimeline = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {

                    // ── Animated checkmark ────────────────────────────────
                    VStack(spacing: 14) {
                        ZStack {
                            Circle().fill(Color(.systemGreen).opacity(0.1)).frame(width: 100, height: 100)
                            Circle().fill(Color(.systemGreen).opacity(0.18)).frame(width: 76, height: 76)
                            Image(systemName: "checkmark")
                                .font(.system(size: 34, weight: .semibold))
                                .foregroundStyle(Color(.systemGreen))
                                .scaleEffect(animateCheck ? 1 : 0.2)
                                .opacity(animateCheck ? 1 : 0)
                        }
                        VStack(spacing: 6) {
                            Text("Application submitted!")
                                .font(.system(size: 24, weight: .semibold))
                            Text("We'll review your \(product.name.lowercased()) application\nand keep you updated at every step.")
                                .font(.system(size: 14))
                                .foregroundStyle(Color(.secondaryLabel))
                                .multilineTextAlignment(.center)
                                .lineSpacing(3)
                        }
                    }
                    .padding(.top, 52).padding(.bottom, 32).padding(.horizontal, 24)

                    // ── Application summary ───────────────────────────────
                    GroupBox("Application summary") {
                        VStack(spacing: 0) {
                            SummaryRow(label: "Reference",
                                       value: "LMS-\(String(application.id.uuidString.prefix(8)).uppercased())",
                                       mono: true)
                            Divider()
                            SummaryRow(label: "Loan type",    value: product.name)
                            Divider()
                            SummaryRow(label: "Amount",       value: "₹\(Int(application.requestedAmount).inrFormatted)")
                            Divider()
                            SummaryRow(label: "Tenure",
                                       value: "\(application.tenureMonths / 12) yr (\(application.tenureMonths) mo)")
                            Divider()
                            SummaryRow(label: "Applied on",   value: application.applicationDate.formatted(date: .abbreviated, time: .omitted))
                            Divider()
                            SummaryRow(label: "Status", badge: ("Under review", Color(.systemOrange)))
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 16)

                    // ── What happens next ─────────────────────────────────
                    GroupBox("What happens next") {
                        VStack(spacing: 0) {
                            ForEach(Array(timelineSteps.enumerated()), id: \.offset) { idx, step in
                                TimelineRow(step: step, isLast: idx == timelineSteps.count - 1)
                            }
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 40)
                    .opacity(showTimeline ? 1 : 0)
                    .offset(y: showTimeline ? 0 : 16)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarBackButtonHidden()
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { onDone() }
                        .font(.system(size: 16, weight: .medium))
                }
            }
            .onAppear {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.15)) {
                    animateCheck = true
                }
                withAnimation(.easeOut(duration: 0.4).delay(0.55)) {
                    showTimeline = true
                }
            }
        }
    }

    private var timelineSteps: [(icon: String, color: Color, title: String, detail: String, eta: String)] {[
        ("person.badge.clock.fill",       .green,  "Officer assigned",      "A loan officer will review your file",          "Today"),
        ("doc.text.magnifyingglass",      .blue,   "Document verification", "KYC and submitted docs verified",               "1–2 days"),
        ("chart.bar.doc.horizontal.fill", .indigo, "Credit assessment",     "Eligibility and credit score evaluation",       "2–3 days"),
        ("checkmark.seal.fill",           .orange, "Approval decision",     "Approval or rejection sent via push + SMS",     "3–5 days"),
        ("banknote.fill",                 .green,  "Disbursal",             "Loan amount credited to your bank account",     "5–7 days"),
    ]}
}

private struct SummaryRow: View {
    let label: String
    var value: String = ""
    var mono: Bool = false
    var badge: (String, Color)? = nil

    var body: some View {
        HStack {
            Text(label).font(.system(size: 14)).foregroundStyle(Color(.secondaryLabel))
            Spacer()
            if let (text, color) = badge {
                Text(text)
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(color)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background(color.opacity(0.1)).clipShape(Capsule())
            } else {
                Text(value)
                    .font(.system(size: 14, weight: .medium,
                                  design: mono ? .monospaced : .default))
                    .foregroundStyle(Color(.label))
            }
        }
        .padding(.vertical, 11)
    }
}

private struct TimelineRow: View {
    let step: (icon: String, color: Color, title: String, detail: String, eta: String)
    let isLast: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                Image(systemName: step.icon)
                    .font(.system(size: 15))
                    .foregroundStyle(step.color)
                    .frame(width: 36, height: 36)
                    .background(step.color.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                if !isLast {
                    Rectangle()
                        .fill(Color(.separator).opacity(0.5))
                        .frame(width: 1.5).frame(maxHeight: .infinity)
                        .padding(.vertical, 3)
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(step.title).font(.system(size: 14, weight: .medium))
                    Spacer()
                    Text(step.eta).font(.system(size: 11)).foregroundStyle(Color(.tertiaryLabel))
                }
                Text(step.detail)
                    .font(.system(size: 12)).foregroundStyle(Color(.secondaryLabel))
                    .padding(.bottom, isLast ? 8 : 20)
            }
        }
        .padding(.top, 12)
    }
}

// MARK: - Shared small helpers (View-layer only — no model types)

private struct FormRow: View {
    let label: String
    let icon: String
    @Binding var text: String
    var placeholder: String = ""
    var keyboard: UIKeyboardType = .default
    var showError: Bool = false
    var errorMsg: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundStyle(showError ? .red : Color.accentColor)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 1) {
                    Text(label).font(.system(size: 12))
                        .foregroundStyle(showError ? .red : Color(.secondaryLabel))
                    TextField(placeholder.isEmpty ? label : placeholder, text: $text)
                        .font(.system(size: 15)).keyboardType(keyboard)
                }
            }
            .padding(.vertical, 12)
            if showError {
                Text(errorMsg).font(.system(size: 11)).foregroundStyle(.red)
                    .padding(.bottom, 6)
            }
        }
    }
}

private struct LockedFormRow: View {
    let label: String
    let icon: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15)).foregroundStyle(Color.accentColor).frame(width: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text(label).font(.system(size: 12)).foregroundStyle(Color(.secondaryLabel))
                Text(value.isEmpty ? "—" : value).font(.system(size: 15))
            }
            Spacer()
            Image(systemName: "lock.fill")
                .font(.system(size: 11)).foregroundStyle(Color(.tertiaryLabel))
        }
        .padding(.vertical, 12)
    }
}

struct FlowContinueButton: View {
    let title: String
    let accentColor: Color
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(isDisabled ? Color(.systemGray3) : accentColor)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .disabled(isDisabled)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Loan-type accent colour

func loanAccentColor(_ type: LoanType) -> Color {
    Color(hex: "7E58F4")
}

// MARK: - Loan purpose options per loan type

func loanPurposeOptions(for type: LoanType) -> [String] {
    switch type {
    case .personal:   return ["Medical", "Travel", "Wedding", "Home renovation", "Debt consolidation", "Other"]
    case .home:       return ["Purchase", "Construction", "Renovation", "Plot purchase", "Balance transfer"]
    case .vehicle:    return ["New vehicle", "Used vehicle", "Electric vehicle", "Commercial use"]
    case .business:   return ["Working capital", "Equipment purchase", "Expansion", "Inventory", "Other"]
    case .education:  return ["Tuition fees", "Living expenses", "Study materials", "Study abroad"]
    case .gold:       return ["Emergency funds", "Business need", "Medical", "Other"]
    case .insurance:  return ["Premium funding", "Policy loan"]
    case .taxation:   return ["Advance tax", "Tax demand payment", "GST payment"]
    case .quick:      return ["Emergency", "Short-term need", "Other"]
    case .government: return ["Personal use", "Home", "Vehicle", "Education"]
    }
}

// MARK: - Int helper

extension Int {
    var inrFormatted: String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.locale = Locale(identifier: "en_IN")
        return f.string(from: NSNumber(value: self)) ?? "\(self)"
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespaces) }
}
