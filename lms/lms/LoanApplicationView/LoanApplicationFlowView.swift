
import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

// MARK: - Root Flow View
// Entry point. Initialise with a LoanProduct and present as a sheet or full-screen cover.
// All model types (LoanApplicationStep, LoanDocumentRequirement, etc.) live in
// LoanApplicationFlowViewModel.swift — do NOT redeclare them here.

struct LoanApplicationFlowView: View {
    @Environment(BorrowerViewModel.self) private var borrowerVM
    @State private var flowVM: LoanApplicationFlowViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var showExitAlert = false

    init(product: LoanProduct, existingApplication: LoanApplication? = nil) {
        _flowVM = State(initialValue: LoanApplicationFlowViewModel(product: product, existingApplication: existingApplication))
    }

    var body: some View {
        ZStack {
            AppTheme.Colors.background.ignoresSafeArea()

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
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.primary)
                }
                .accessibilityLabel("Back")
            }
        }
        .alert("Exit loan application?", isPresented: $showExitAlert) {
            if let draft = flowVM.draftApplication {
                Button("Delete Draft", role: .destructive) {
                    Task {
                        try? await borrowerVM.deleteDraftApplication(draft)
                        dismiss()
                    }
                }
                Button("Save & Exit") { dismiss() }
                Button("Continue filling", role: .cancel) {}
            } else {
                Button("Discard", role: .destructive) { dismiss() }
                Button("Continue filling", role: .cancel) {}
            }
        } message: {
            if flowVM.draftApplication != nil {
                Text("You can delete this draft or save your progress to continue later.")
            } else {
                Text("Your progress won't be saved.")
            }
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
        .onAppear {
            flowVM.autoFill(from: borrowerVM.session.profile, kyc: borrowerVM.session.kycProfile)
        }
        .toolbar(.hidden, for: .tabBar)
    }
}

// MARK: - Step Header (progress bar + step label)

private struct FlowStepHeader: View {
    let step: LoanApplicationStep
    let accentColor: Color

    private let allSteps = LoanApplicationStep.allCases
    private let stepLabels = ["Loan Details", "Personal Info", "Documents"]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {

            // ── Step title + counter
            HStack {
                Text(stepLabel)
                    .font(.title3.weight(.semibold))
                Spacer()
                Text("Step \(step.rawValue) of \(allSteps.count)")
                    .font(.caption)
                    .foregroundStyle(Color(.secondaryLabel))
            }

            // ── 3-step progress indicator: ●───●┄┄┄○┄┄┄○
            HStack(spacing: 0) {
                ForEach(Array(allSteps.enumerated()), id: \.element.rawValue) { index, s in
                    // Circle for this step
                    stepCircle(for: s)

                    // Connecting line (not after last step)
                    if index < allSteps.count - 1 {
                        stepLine(afterStep: s)
                    }
                }
            }
            .padding(.bottom, 4)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 20)
    }

    private var stepLabel: String {
        switch step {
        case .loanDetails:     return "Loan details"
        case .personalDetails: return "Personal details"
        case .uploadDocuments: return "Upload documents"
        }
    }

    // ── Circle: filled purple for completed/current, outline for upcoming
    @ViewBuilder
    private func stepCircle(for s: LoanApplicationStep) -> some View {
        let isCompleted = s.rawValue < step.rawValue
        let isCurrent   = s.rawValue == step.rawValue

        ZStack {
            if isCompleted {
                Circle()
                    .fill(accentColor)
                    .frame(width: 28, height: 28)
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .accessibilityHidden(true)
            } else if isCurrent {
                Circle()
                    .fill(accentColor)
                    .frame(width: 28, height: 28)
                Text("\(s.rawValue)")
                    .font(.footnote.bold())
                    .foregroundStyle(.white)
            } else {
                Circle()
                    .stroke(Color(.systemGray3), lineWidth: 1.5)
                    .frame(width: 28, height: 28)
                Text("\(s.rawValue)")
                    .font(.footnote.bold())
                    .foregroundStyle(Color(.systemGray2))
            }
        }
    }

    // ── Line: solid for completed, dotted for upcoming
    @ViewBuilder
    private func stepLine(afterStep s: LoanApplicationStep) -> some View {
        let isCompleted = s.rawValue < step.rawValue

        GeometryReader { geo in
            if isCompleted {
                // Solid line
                Path { path in
                    path.move(to: CGPoint(x: 0, y: geo.size.height / 2))
                    path.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height / 2))
                }
                .stroke(accentColor, lineWidth: 2)
            } else {
                // Dotted line
                Path { path in
                    path.move(to: CGPoint(x: 0, y: geo.size.height / 2))
                    path.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height / 2))
                }
                .stroke(Color(.systemGray3), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
            }
        }
        .frame(height: 28)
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
                VStack(alignment: .leading, spacing: 12) {
                    Label("How much do you need?", systemImage: "indianrupeesign.circle")
                        .font(.footnote.bold())
                        .foregroundStyle(Color(.secondaryLabel))

                    // Editable amount field
                    HStack {
                        Text("₹")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(loanAccentColor(product.loanType))
                        TextField("Enter amount", text: Binding(
                            get: { "\(Int(flowVM.requestedAmount).inrFormatted)" },
                            set: { newVal in
                                let clean = newVal.replacingOccurrences(of: ",", with: "")
                                if let d = Double(clean) {
                                    flowVM.requestedAmount = min(max(d, product.minimumAmount), product.maximumAmount)
                                }
                            }
                        ))
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(loanAccentColor(product.loanType))
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)

                    Text("Loan amount")
                        .font(.caption2)
                        .foregroundStyle(Color(.secondaryLabel))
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
                    .font(.caption2)
                    .foregroundStyle(Color(.tertiaryLabel))
                }
                .padding(14)
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 16)
                .padding(.bottom, 12)

                // ── Tenure card ───────────────────────────────────────────
                VStack(alignment: .leading, spacing: 12) {
                    Label("Repayment tenure", systemImage: "calendar")
                        .font(.footnote.bold())
                        .foregroundStyle(Color(.secondaryLabel))

                    Text(tenureDisplay)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(loanAccentColor(product.loanType))
                        .frame(maxWidth: .infinity)

                    Text("Repayment tenure")
                        .font(.caption2)
                        .foregroundStyle(Color(.secondaryLabel))
                        .frame(maxWidth: .infinity)

                    Slider(
                        value: Binding(
                            get: { Double(flowVM.tenureMonths) },
                            set: { flowVM.tenureMonths = Int($0) }
                        ),
                        in: Double(product.minimumTenure)...Double(product.maximumTenure),
                        step: 6
                    )
                    .tint(loanAccentColor(product.loanType))

                    HStack {
                        Text(tenureLabel(product.minimumTenure))
                        Spacer()
                        Text(tenureLabel(product.maximumTenure))
                    }
                    .font(.caption2)
                    .foregroundStyle(Color(.tertiaryLabel))
                }
                .padding(14)
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 16)
                .padding(.bottom, 12)

                // ── EMI summary card ──────────────────────────────────────
                VStack(alignment: .leading, spacing: 0) {
                    Label("EMI breakdown", systemImage: "chart.bar")
                        .font(.subheadline.bold())
                        .foregroundStyle(Color(.label))
                        .padding(.bottom, 10)

                    VStack(spacing: 0) {
                        EMISummaryRow(label: "Est. monthly EMI",
                                     value: "₹\(Int(flowVM.estimatedMonthlyEMI).inrFormatted)",
                                     highlight: true,
                                     color: loanAccentColor(product.loanType))
                        Divider()
                        EMISummaryRow(label: "Interest rate", value: "\(String(format: "%.2f", product.interestRate))% p.a.")
                        if product.penaltyRate > 0 {
                            Divider()
                            EMISummaryRow(label: "Penalty rate", value: "+\(String(format: "%.2f", product.penaltyRate))% p.a.",
                                         color: .orange)
                            Divider()
                            EMISummaryRow(label: "Effective rate",
                                         value: "\(String(format: "%.2f", product.interestRate + product.penaltyRate))% p.a.")
                        }
                        Divider()
                        EMISummaryRow(label: "Processing fee", value: "₹\(Int(product.processingFee).inrFormatted)")
                        Divider()
                        EMISummaryRow(
                            label: "Total repayment",
                            value: "₹\(Int(flowVM.estimatedMonthlyEMI * Double(flowVM.tenureMonths)).inrFormatted)"
                        )
                    }
                }
                .padding(14)
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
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
        "\(flowVM.tenureMonths) months"
    }

    private func tenureLabel(_ months: Int) -> String {
        "\(months) months"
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
                .font(.subheadline.weight(highlight ? .medium : .regular))
                .foregroundStyle(highlight ? Color(.label) : Color(.secondaryLabel))
            Spacer()
            Text(value)
                .font(.subheadline.weight(highlight ? .semibold : .medium))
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
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Date of birth")
                                    .font(.caption).foregroundStyle(Color(.secondaryLabel))
                                Text(flowVM.dateOfBirth, style: .date)
                                    .font(.subheadline)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12)).foregroundStyle(Color(.tertiaryLabel))
                                .accessibilityHidden(true)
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
                        LockedFormRow(label: "PAN number",     icon: "creditcard.fill",  value: maskedPAN(flowVM.panNumber))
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
                        Divider().padding(.leading, 44)
                        FormRow(label: "Credit score", icon: "speedometer",
                                text: $flowVM.creditScoreText, placeholder: "e.g. 750", keyboard: .numberPad,
                                showError: showValidation && flowVM.creditScoreText.trimmed.isEmpty,
                                errorMsg: "Required")
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 16)
                
                // ── Eligibility Error ─────────────────────────────────────
                if showValidation, let error = flowVM.eligibilityErrorText {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.red)
                            .accessibilityHidden(true)
                        Text(error)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .background(Color.red.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .padding(.horizontal, 16).padding(.bottom, 16)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
        }
        .safeAreaInset(edge: .bottom) {
            FlowContinueButton(title: "Continue to documents",
                               accentColor: loanAccentColor(flowVM.product.loanType)) {
                withAnimation { 
                    showValidation = true
                    if flowVM.isPersonalDetailsValid && flowVM.isEligible {
                        flowVM.goNext() 
                    }
                }
            }
        }
    }

    private func maskedAadhaar(_ num: String) -> String {
        let digits = num.filter { $0.isNumber }
        guard digits.count >= 4 else { return num.isEmpty ? "—" : num }
        return "XXXX XXXX " + digits.suffix(4)
    }

    private func maskedPAN(_ num: String) -> String {
        guard num.count >= 4 else { return num.isEmpty ? "—" : num }
        return "XXXXXX" + num.suffix(4)
    }
}

// MARK: - Step 3: Upload Documents

private struct UploadDocumentsStepView: View {
    @Bindable var flowVM: LoanApplicationFlowViewModel
    let borrowerVM: BorrowerViewModel

    @State private var pickingFor: LoanDocumentRequirement?
    @State private var photosItem: PhotosPickerItem?
    @State private var showSourcePicker = false
    @State private var showFilePicker = false
    @State private var showPhotoPicker = false
    @State private var infoDocument: LoanDocumentRequirement? = nil

    private let accent = AppTheme.Colors.primary
    private let bgTint = AppTheme.Colors.background

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {

                FlowStepHeader(step: .uploadDocuments, accentColor: accent)

                // ── KYC auto-attached ─────────────────────────────
                if let kyc = borrowerVM.session.kycProfile, !kyc.documents.isEmpty {
                    VStack(spacing: 0) {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.shield.fill")
                                .font(.system(size: 15))
                                .foregroundStyle(.green)
                                .accessibilityHidden(true)
                            Text("KYC Documents (auto-attached)")
                                .font(.subheadline.bold())
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Color.green.opacity(0.06))

                        ForEach(kyc.documents) { doc in
                            HStack(spacing: 12) {
                                Image(systemName: "doc.text.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(.green)
                                    .frame(width: 32)
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(doc.documentType.replacingOccurrences(of: "_", with: " ").capitalized)
                                        .font(.subheadline.bold())
                                    Text("Verified")
                                        .font(.caption2)
                                        .foregroundStyle(.green)
                                }
                                Spacer()
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                                    .accessibilityHidden(true)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            if doc.id != kyc.documents.last?.id {
                                Divider().padding(.leading, 60)
                            }
                        }
                    }
                    .background(Color(.systemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 16)
                }

                // ── Required documents header ─────────────────────
                HStack {
                    Text("Required Documents")
                        .font(.subheadline.bold())
                    Spacer()
                    Text("\(flowVM.uploadedCount) of \(flowVM.totalDocCount)")
                        .font(.footnote.bold())
                        .foregroundStyle(accent)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)

                // ── Document rows ─────────────────────────────────
                VStack(spacing: 0) {
                    ForEach(flowVM.requiredDocuments) { req in
                        DocumentUploadRowView(
                            req: req,
                            borrowerVM: borrowerVM,
                            flowVM: flowVM,
                            accent: accent,
                            infoDocument: $infoDocument,
                            pickingFor: $pickingFor,
                            showPhotoPicker: $showPhotoPicker,
                            showFilePicker: $showFilePicker
                        )
                    }
                }
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 16)
                .padding(.bottom, 16)

                // ── Guidelines ────────────────────────────────────
                VStack(alignment: .leading, spacing: 8) {
                    Label("Guidelines", systemImage: "info.circle")
                        .font(.footnote.bold())
                        .foregroundStyle(Color(.secondaryLabel))

                    VStack(alignment: .leading, spacing: 6) {
                        guidelineRow("JPG, PNG, or PDF — max 5 MB each")
                        guidelineRow("Documents must be clear and fully visible")
                        guidelineRow("All documents must be valid and not expired")
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 16)
                .padding(.bottom, 20)

                // ── AI Suggested Rate ────────────────────────────
                if flowVM.isFetchingRate {
                    ProgressView("Calculating estimated rate...")
                        .font(.footnote)
                        .padding()
                        .frame(maxWidth: .infinity)
                } else if let rate = flowVM.suggestedRate, let explanation = flowVM.suggestionExplanation {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: "sparkles")
                                .foregroundStyle(AppTheme.Colors.primary)
                                .accessibilityHidden(true)
                            Text("AI Estimated Interest Rate")
                                .font(.subheadline.bold())
                            Spacer()
                            Text(String(format: "%.1f%%", rate))
                                .font(.title3.bold())
                                .foregroundStyle(AppTheme.Colors.primary)
                        }
                        
                        Text(explanation)
                            .font(.caption)
                            .foregroundStyle(Color(.secondaryLabel))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        LinearGradient(
                            colors: [AppTheme.Colors.primary.opacity(0.1), AppTheme.Colors.primary.opacity(0.02)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(AppTheme.Colors.primary.opacity(0.2), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 20)
                }

                // ── Error ─────────────────────────────────────────
                if let err = flowVM.submissionError {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.red)
                            .accessibilityHidden(true)
                        Text(err).font(.system(size: 13)).foregroundStyle(.red)
                    }
                    .padding(.horizontal, 20).padding(.bottom, 12)
                }
            }
        }
        .background(AppTheme.Colors.background)
        .alert(infoDocument?.displayName ?? "Document Info",
               isPresented: Binding(get: { infoDocument != nil }, set: { if !$0 { infoDocument = nil } })) {
            Button("OK", role: .cancel) { infoDocument = nil }
        } message: {
            Text(infoDocument?.hint ?? "")
        }
        .photosPicker(
            isPresented: $showPhotoPicker,
            selection: $photosItem,
            matching: .any(of: [.images])
        )
        .onChange(of: photosItem) { _, newItem in
            guard let req = pickingFor, let newItem = newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    let fileName = "\(req.documentType.replacingOccurrences(of: " ", with: "_")).jpg"
                    let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
                    try? data.write(to: tempURL)
                    
                    let item = UploadedDocumentItem(
                        requiredType: req,
                        fileName: fileName,
                        fileURL: tempURL,
                        fileType: .image,
                        fileData: data
                    )
                    await MainActor.run {
                        flowVM.attachDocument(item, using: borrowerVM)
                        photosItem = nil
                        pickingFor = nil
                    }
                } else {
                    await MainActor.run {
                        photosItem = nil
                        pickingFor = nil
                    }
                }
            }
        }
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.pdf, .image],
            allowsMultipleSelection: false
        ) { result in
            guard let req = pickingFor else { return }
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    let isPDF = url.pathExtension.lowercased() == "pdf"
                    
                    if url.startAccessingSecurityScopedResource() {
                        defer { url.stopAccessingSecurityScopedResource() }
                        let fileName = url.lastPathComponent
                        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
                        if let data = try? Data(contentsOf: url) {
                            try? data.write(to: tempURL)
                            let item = UploadedDocumentItem(
                                requiredType: req,
                                fileName: fileName,
                                fileURL: tempURL,
                                fileType: isPDF ? .pdf : .image,
                                fileData: data
                            )
                            flowVM.attachDocument(item, using: borrowerVM)
                        }
                    }
                }
            case .failure:
                break
            }
            pickingFor = nil
        }
        .task {
            await flowVM.fetchSuggestedRate(using: borrowerVM)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 6) {
                if !flowVM.allMandatoryUploaded {
                    Text("Upload all required (*) documents to submit")
                        .font(.caption)
                        .foregroundStyle(Color(.secondaryLabel))
                }
                FlowContinueButton(
                    title: flowVM.isSubmitting ? "Submitting…" : "Submit Application",
                    accentColor: accent,
                    isDisabled: !flowVM.allMandatoryUploaded || flowVM.isSubmitting
                ) {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    Task { await flowVM.submit(using: borrowerVM) }
                }
            }
        }
    }

    private func guidelineRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "checkmark")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Color(.tertiaryLabel))
                .padding(.top, 2)
                .accessibilityHidden(true)
            Text(text)
                .font(.caption)
                .foregroundStyle(Color(.secondaryLabel))
        }
    }
}

// MARK: - KYC Doc attached row (read-only)

private struct KYCDocAttachedRow: View {
    let doc: KYCDocument
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "paperclip.circle.fill")
                .font(.system(size: 18)).foregroundStyle(.green).frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(doc.documentType.replacingOccurrences(of: "_", with: " ").capitalized)
                    .font(.subheadline.bold())
                Text("Verified during KYC onboarding")
                    .font(.caption).foregroundStyle(Color(.secondaryLabel))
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
            .font(.caption2.bold())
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
                                .accessibilityHidden(true)
                        }
                        VStack(spacing: 6) {
                            Text("Application submitted!")
                                .font(.title.weight(.semibold))
                            Text("We'll review your \(product.name.lowercased()) application\nand keep you updated at every step.")
                                .font(.subheadline)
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
                        .font(.callout.weight(.medium))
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
            Text(label).font(.subheadline).foregroundStyle(Color(.secondaryLabel))
            Spacer()
            if let (text, color) = badge {
                Text(text)
                    .font(.caption.bold()).foregroundStyle(color)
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
                    .accessibilityHidden(true)
                if !isLast {
                    Rectangle()
                        .fill(Color(.separator).opacity(0.5))
                        .frame(width: 1.5).frame(maxHeight: .infinity)
                        .padding(.vertical, 3)
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(step.title).font(.subheadline.bold())
                    Spacer()
                    Text(step.eta).font(.caption2).foregroundStyle(Color(.tertiaryLabel))
                }
                Text(step.detail)
                    .font(.caption).foregroundStyle(Color(.secondaryLabel))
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
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(label).font(.caption)
                        .foregroundStyle(showError ? .red : Color(.secondaryLabel))
                    TextField(placeholder.isEmpty ? label : placeholder, text: $text)
                        .font(.subheadline).keyboardType(keyboard)
                }
            }
            .padding(.vertical, 12)
            if showError {
                Text(errorMsg).font(.caption2).foregroundStyle(.red)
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
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(label).font(.caption).foregroundStyle(Color(.secondaryLabel))
                Text(value.isEmpty ? "—" : value).font(.subheadline)
            }
            Spacer()
            Image(systemName: "lock.fill")
                .font(.system(size: 11)).foregroundStyle(Color(.tertiaryLabel))
                .accessibilityHidden(true)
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
                .font(.callout.weight(.semibold))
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

// MARK: - Loan-type accent colour (view-layer helper)

func loanAccentColor(_ type: LoanType) -> Color {
    AppTheme.Colors.primary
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

private struct DocumentUploadRowView: View {
    let req: LoanDocumentRequirement
    let borrowerVM: BorrowerViewModel
    let flowVM: LoanApplicationFlowViewModel
    let accent: Color
    @Binding var infoDocument: LoanDocumentRequirement?
    @Binding var pickingFor: LoanDocumentRequirement?
    @Binding var showPhotoPicker: Bool
    @Binding var showFilePicker: Bool
    
    @State private var showLocalPicker = false

    var body: some View {
        let uploaded = flowVM.uploadedItem(for: req)
        let isUploaded = uploaded != nil
        
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                // Left: Icon
                Image(systemName: isUploaded ? "checkmark.circle.fill" : "doc.text")
                    .font(.system(size: 20))
                    .foregroundStyle(isUploaded ? .green : accent)
                    .frame(width: 28)
                    .accessibilityHidden(true)

                // Middle: Text
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Text(req.displayName)
                            .font(.subheadline)
                            .foregroundStyle(Color(.label))
                        if req.isMandatory {
                            Text("*")
                                .font(.subheadline.bold())
                                .foregroundStyle(.red)
                        }
                    }
                    if isUploaded {
                        Text(uploaded?.fileName ?? "Uploaded")
                            .font(.caption)
                            .foregroundStyle(.green)
                            .lineLimit(1)
                    } else {
                        Text(req.hint)
                            .font(.caption)
                            .foregroundStyle(Color(.secondaryLabel))
                            .lineLimit(1)
                    }
                }

                Spacer()

                // Right: Action buttons
                HStack(spacing: 10) {
                    // Info button
                    Button {
                        infoDocument = req
                    } label: {
                        Image(systemName: "info.circle")
                            .font(.system(size: 16))
                            .foregroundStyle(Color(.systemGray))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Document Info")

                    if isUploaded {
                        Button {
                            pickingFor = req
                            showLocalPicker = true
                        } label: {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 14))
                                .foregroundStyle(accent)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Re-upload document")

                        Button {
                            flowVM.removeDocument(for: req, using: borrowerVM)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 14))
                                .foregroundStyle(Color(.systemGray))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Remove document")
                    } else {
                        Button {
                            pickingFor = req
                            showLocalPicker = true
                        } label: {
                            Text("Upload")
                                .font(.footnote.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 7)
                                .background(accent)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .confirmationDialog("Upload from", isPresented: $showLocalPicker, titleVisibility: .visible) {
                Button("Photo Library") {
                    showPhotoPicker = true
                }
                Button("Files") {
                    showFilePicker = true
                }
                Button("Cancel", role: .cancel) {}
            }

            if req.id != flowVM.requiredDocuments.last?.id {
                Divider().padding(.leading, 56)
            }
        }
    }
}
