import SwiftUI

// MARK: - Loan Detail View (Manager)
// Full tabbed view: Info, Documents, Risk — mirrors the officer's LOApplicationDetailScreen.
// Also shows the manager action buttons (Disburse, Reject, Send Back).

struct LoanDetailView: View {

    let detail: LoanDetailItem

    // Full server application for documents + risk data
    var serverApplication: LOServerApplication? = nil

    // Status of this application — controls which action buttons are shown
    var applicationStatus: String = "escalated"

    // Callbacks for local datastore fallback
    var onApprove: () -> Void = {}
    var onReject:  () -> Void = {}
    var onSendBack: () -> Void = {}

    // Real API integration
    var apiViewModel: ManagerApplicationAPIViewModel? = nil
    var serverApplicationId: String? = nil

    private var normalizedStatus: String {
        applicationStatus.lowercased()
    }

    @State private var selectedTab   = 0
    @State private var remarks       = ""
    @State private var showSendBack  = false
    @State private var showReject    = false
    @State private var showDisburse  = false
    @State private var disburseAmount = ""
    @State private var disburseRate   = ""
    @State private var isSubmitting   = false
    @State private var showSuccess    = false
    @State private var successMessage = ""
    @State private var selectedDocument: LOKYCDocument? = nil
    @State private var mutableSelectedDoc: LOKYCDocument? = nil
    @State private var localServerApplication: LOServerApplication? = nil
    
    // AI Suggestion State
    @State private var suggestedRate: Double? = nil
    @State private var suggestionExplanation: String? = nil
    @State private var isLoadingSuggestion = false
    
    private var currentServerApp: LOServerApplication? {
        localServerApplication ?? serverApplication
    }

    @Environment(\.dismiss) private var dismiss

    // Derived documents from currentServerApp
    private var documents: [LOKYCDocument] {
        currentServerApp?.documents?.map { doc in
            let status: LODocumentStatus = doc.verified == true ? .verified : .pending
            return LOKYCDocument(
                name: doc.name,
                type: doc.documentType,
                status: status,
                remarks: doc.remarks ?? "",
                networkId: doc.id,
                url: doc.documentUrl
            )
        } ?? []
    }

    // Risk profile derived from currentServerApp KYC data
    private var riskProfile: LORiskProfile {
        currentServerApp?.toDisplayModel().riskProfile
            ?? LORiskProfile(
                creditScore: detail.creditScore,
                incomeStability: detail.monthlyIncome > 100_000 ? "Very Stable" : detail.monthlyIncome > 50_000 ? "Stable" : "Variable",
                repaymentHistory: detail.creditScore >= 750 ? "Excellent" : detail.creditScore >= 700 ? "Good" : "Fair",
                debtToIncomeRatio: detail.foirPercentage / 100,
                existingLoans: 0,
                riskScore: min(Int(Double(max(detail.creditScore - 300, 0)) / 600.0 * 100), 100),
                maxEligibleAmount: "₹\(Int(detail.monthlyIncome * 60).formatted())",
                recommendedTenure: "\(detail.tenureMonths / 12) Years"
            )
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {

                    // ── Application header ──────────────────────────────
                    VStack(alignment: .leading, spacing: 8) {
                        Text(detail.borrowerName)
                            .font(AppTheme.Font.title.bold())
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                        Text("Customer ID: \(detail.applicationCode)")
                            .font(AppTheme.Font.subhead)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                        HStack(spacing: 16) {
                            Label(detail.loanType, systemImage: "building.columns")
                            Label(detail.tenureText, systemImage: "calendar")
                        }
                        .font(AppTheme.Font.footnote)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        Text(ManagerViewModel.formatIndianAmount(detail.amount))
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(AppTheme.Colors.primary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 16)

                    // ── Tab picker ──────────────────────────────────────
                    Picker("Section", selection: $selectedTab) {
                        Text("Info").tag(0)
                        Text("Documents").tag(1)
                        Text("Risk").tag(2)
                        if normalizedStatus == "disbursed" || normalizedStatus == "active" {
                            Text("EMI Schedule").tag(3)
                        }
                    }
                    .pickerStyle(.segmented)

                    // ── Tab content ─────────────────────────────────────
                    switch selectedTab {
                    case 0: infoSection
                    case 1: documentsSection
                    case 2: riskSection
                    case 3: emiSection
                    default: infoSection
                    }

                    Spacer(minLength: 120)
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)
                .padding(.bottom, 20)
            }
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .overlay(alignment: .bottom) { bottomActions }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            disburseAmount = "\(Int(detail.amount))"
        }
        .task {
            if let id = serverApplicationId ?? serverApplication?.id, let vm = apiViewModel {
                if let detail = await vm.getApplicationDetail(id: id) {
                    self.localServerApplication = detail
                }
            }
        }
        .sheet(item: $selectedDocument) { doc in
            NavigationStack {
                // Use a mutable binding so the viewer can update status locally
                let binding = Binding<LOKYCDocument>(
                    get: { mutableSelectedDoc ?? doc },
                    set: { mutableSelectedDoc = $0 }
                )
                LODocumentViewerScreen(document: binding, isReadOnly: true)
            }
        }
        .onChange(of: selectedDocument) { _, newDoc in
            mutableSelectedDoc = newDoc
        }
        .alert("Success", isPresented: $showSuccess) {
            Button("OK") { dismiss() }
        } message: { Text(successMessage) }
    }

    // MARK: - Info Tab

    private var infoSection: some View {
        VStack(spacing: 16) {

            // Personal info
            VStack(alignment: .leading, spacing: 14) {
                SectionLabel(text: "Personal Information")
                infoRow("Phone",   currentServerApp?.borrower?.phone ?? "N/A")
                Divider()
                infoRow("Email",   currentServerApp?.borrower?.user?.email ?? "N/A")
                Divider()
                let kyc = currentServerApp?.borrower?.kycProfile
                let addrParts = [kyc?.currentAddressLine1, kyc?.currentAddressLine2,
                                 kyc?.currentCity, kyc?.currentState, kyc?.currentPincode]
                    .compactMap { $0 }.filter { !$0.isEmpty }
                infoRow("Address", addrParts.isEmpty ? "N/A" : addrParts.joined(separator: ", "))
            }
            .managerCard()

            // Employment
            VStack(alignment: .leading, spacing: 14) {
                SectionLabel(text: "Employment Details")
                let kyc = currentServerApp?.borrower?.kycProfile
                infoRow("Occupation",     kyc?.occupation ?? "N/A")
                Divider()
                infoRow("Employer",       kyc?.companyName ?? "N/A")
                Divider()
                infoRow("Monthly Income", "₹\(Int(kyc?.monthlyIncome ?? detail.monthlyIncome).formatted())")
            }
            .managerCard()

            // Application Details
            VStack(alignment: .leading, spacing: 14) {
                SectionLabel(text: "Application Details")
                infoRow("Status",          applicationStatus.capitalized)
                Divider()
                if let appDate = currentServerApp?.applicationDate ?? currentServerApp?.createdAt {
                    infoRow("Applied On",      formattedDate(appDate))
                    Divider()
                }
                infoRow("Assigned Officer", currentServerApp?.assignedOfficer?.name ?? "N/A")
                Divider()
                infoRow("Assigned Manager", currentServerApp?.assignedManager?.name ?? "N/A")
            }
            .managerCard()

            // Loan details
            VStack(alignment: .leading, spacing: 14) {
                SectionLabel(text: "Loan Details")
                infoRow("Type",    detail.loanType)
                Divider()
                infoRow("Amount",  ManagerViewModel.formatIndianAmount(detail.amount))
                Divider()
                infoRow("Tenure",  detail.tenureText)
                Divider()
                infoRow("Interest", "\(String(format: "%.1f", detail.interestRate))% p.a.")
                Divider()
                infoRow("EMI",     "\(ManagerViewModel.formatIndianAmount(detail.emiAmount))/mo")
                Divider()
                infoRow("Fee",     ManagerViewModel.formatIndianAmount(detail.processingFee))
            }
            .managerCard()

            // Officer remarks if present
            if let remarks = currentServerApp?.officerRemarks, !remarks.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    SectionLabel(text: "Officer Remarks")
                        .padding(.leading, 18)
                    
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "bubble.left.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(AppTheme.Colors.primary)
                            .padding(.top, 2)
                        
                        Text(remarks)
                            .font(AppTheme.Font.body)
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                            .lineSpacing(3)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.Colors.primary.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
                }
            }
        }
    }

    // MARK: - Documents Tab

    private var documentsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if documents.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                    Text("No documents attached")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                ForEach(documents) { doc in
                    Button {
                        selectedDocument = doc
                    } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.1))
                                    .frame(width: 40, height: 40)
                                Image(systemName: "doc.text.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(doc.name)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(.primary)
                                Text(doc.type)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundStyle(.black)
                        }
                        .padding()
                        .background(Color(uiColor: .systemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .shadow(color: .black.opacity(0.03), radius: 6, y: 2)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Risk Tab

    private var riskSection: some View {
        let rp = riskProfile
        let creditNorm = min(Double(max(rp.creditScore - 300, 0)) / 600.0, 1.0)
        let creditColor: Color = rp.creditScore >= 750 ? .green : rp.creditScore >= 650 ? .orange : .red
        let incomeScore: Double = rp.incomeStability == "Very Stable" ? 0.95 : rp.incomeStability == "Stable" ? 0.75 : 0.45
        let historyScore: Double = rp.repaymentHistory == "Excellent" ? 0.9 : rp.repaymentHistory == "Good" ? 0.7 : 0.5

        return VStack(spacing: 16) {

            // Risk score gauge
            LORiskScoreGauge(score: rp.riskScore, maxScore: 100, explanation: rp.aiRiskExplanation)
                .managerCard()

            // Credit profile
            VStack(alignment: .leading, spacing: 14) {
                SectionLabel(text: "Credit Profile")

                // Credit score bar
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Credit Score").foregroundStyle(.secondary)
                        Spacer()
                        Text("\(rp.creditScore)").font(.headline.bold()).foregroundStyle(creditColor)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.gray.opacity(0.15))
                            Capsule().fill(creditColor).frame(width: geo.size.width * creditNorm)
                        }
                    }
                    .frame(height: 10)
                    HStack {
                        Text("300").font(.caption2).foregroundStyle(.secondary)
                        Spacer()
                        Text("900").font(.caption2).foregroundStyle(.secondary)
                    }
                }

                Divider()
                infoRow("Income Stability",     rp.incomeStability)
                Divider()
                infoRow("Repayment History",    rp.repaymentHistory)
                Divider()
                infoRow("Debt-to-Income Ratio", String(format: "%.0f%%", rp.debtToIncomeRatio * 100),
                        valueColor: rp.debtToIncomeRatio > 0.4 ? .red : .green)
                Divider()
                infoRow("Existing Loans",       "\(rp.existingLoans)")
            }
            .managerCard()

            // Eligibility
            VStack(alignment: .leading, spacing: 14) {
                SectionLabel(text: "Eligibility")
                infoRow("Max Eligible Amount",  rp.maxEligibleAmount, valueColor: Color(red: 0.48, green: 0.18, blue: 0.95))
                Divider()
                infoRow("Recommended Tenure",   rp.recommendedTenure)
                Divider()
                infoRow("Applied Amount",       ManagerViewModel.formatIndianAmount(detail.amount))
                Divider()
                infoRow("Applied Tenure",       detail.tenureText)
            }
            .managerCard()

            // Risk factor breakdown
            VStack(alignment: .leading, spacing: 14) {
                SectionLabel(text: "Risk Factor Breakdown")
                LORiskFactorBar(label: "Credit Score",     value: creditNorm,    color: creditColor)
                LORiskFactorBar(label: "Income Stability", value: incomeScore,   color: .green)
                LORiskFactorBar(label: "Debt Ratio",       value: rp.debtToIncomeRatio,
                                color: rp.debtToIncomeRatio > 0.4 ? .red : .green)
                LORiskFactorBar(label: "Loan History",     value: historyScore,  color: .blue)
            }
            .managerCard()
        }
    }

    // MARK: - EMI Tab

    private var emiSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let serverApp = currentServerApp {
                let records = serverApp.toDisplayModel().emiRecords
                if records.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary)
                        Text("No EMI records found")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                } else {
                    ForEach(records) { record in
                        HStack(spacing: 14) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(record.month)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(.primary)
                                if let pd = record.paidDate {
                                    Text("Paid on \(pd)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                } else {
                                    Text("Due on \(record.dueDate)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text(ManagerViewModel.formatIndianAmount(record.amountValue))
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(.primary)
                                LOStatusBadge(text: record.status.rawValue, color: record.status.color)
                            }
                        }
                        .padding()
                        .background(Color(uiColor: .systemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .shadow(color: .black.opacity(0.03), radius: 6, y: 2)
                    }
                }
            }
        }
    }

    // MARK: - Bottom Actions

    @ViewBuilder
    private var bottomActions: some View {
        if normalizedStatus != "disbursed" && normalizedStatus != "rejected" && normalizedStatus != "active" {
            VStack(spacing: 14) {
                if normalizedStatus == "escalated" {
                    // Escalated: show Accept, Reject, Send Back actions
                    HStack(spacing: 14) {
                        // Reject
                        Button {
                            showReject = true
                        } label: {
                            Text("Reject")
                                .font(.headline)
                                .foregroundStyle(Color.red)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(
                                    RoundedRectangle(cornerRadius: 25)
                                        .stroke(Color.red, lineWidth: 1.5)
                                )
                        }
                        .disabled(isSubmitting)

                        // Accept
                        Button {
                            disburseAmount = "\(Int(detail.amount))"
                            disburseRate   = String(format: "%.1f", detail.interestRate)
                            showDisburse   = true
                        } label: {
                            Text("Accept")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color(red: 0.48, green: 0.18, blue: 0.95))
                                .clipShape(RoundedRectangle(cornerRadius: 25))
                        }
                        .disabled(isSubmitting)
                    }

                    // Send Back
                    Button { showSendBack = true } label: {
                        Text("Send Back with Remarks")
                            .font(.subheadline.bold())
                            .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                    }
                    .disabled(isSubmitting)
                } else {
                    // Under Review: only Send Back
                    Button { showSendBack = true } label: {
                        Text("Send Back with Remarks")
                            .font(.headline)
                            .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: 25)
                                    .stroke(Color(red: 0.48, green: 0.18, blue: 0.95), lineWidth: 1.5)
                            )
                    }
                    .disabled(isSubmitting)
                }
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 30)
                    .fill(Color(uiColor: .systemBackground))
                    .shadow(color: .black.opacity(0.1), radius: 20, y: -5)
            )
            .padding(.horizontal, 10)
            .padding(.bottom, 10)
            .sheet(isPresented: $showSendBack) { sendBackSheet }
            .sheet(isPresented: $showReject) { rejectSheet }
            .sheet(isPresented: $showDisburse) { disburseSheet }
        }
    }

    private var sendBackSheet: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Enter your remarks for the officer.")
                .font(.subheadline).foregroundStyle(.secondary)
            TextField("Add remark...", text: $remarks, axis: .vertical)
                .lineLimit(5...10)
                .padding(16)
                .background(Color(uiColor: .systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            Spacer()
            HStack(spacing: 14) {
                Button("Cancel") { showSendBack = false }
                    .font(.headline).foregroundStyle(.primary)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Color(uiColor: .systemGray5)).clipShape(RoundedRectangle(cornerRadius: 25))
                Button("Send Back") {
                    showSendBack = false
                    if let api = apiViewModel, let sid = serverApplicationId {
                        Task {
                            isSubmitting = true
                            let ok = await api.sendBackApplication(applicationId: sid, remarks: remarks)
                            isSubmitting = false
                            if ok { successMessage = "Application sent back to officer."; showSuccess = true }
                        }
                    } else { onSendBack(); dismiss() }
                }
                .font(.headline).foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(Color(red: 0.48, green: 0.18, blue: 0.95)).clipShape(RoundedRectangle(cornerRadius: 25))
            }
        }
        .padding(24).padding(.top, 10)
        .presentationDetents([.height(360)])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(30)
    }

    private var rejectSheet: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Reject Loan Application").font(.title3.bold())
            Text("Please provide a reason for rejecting this application.")
                .font(.subheadline).foregroundStyle(.secondary)
            TextField("Rejection reason...", text: $remarks, axis: .vertical)
                .lineLimit(5...10)
                .padding(16)
                .background(Color(uiColor: .systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            Spacer()
            HStack(spacing: 14) {
                Button("Cancel") { showReject = false }
                    .font(.headline).foregroundStyle(.primary)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Color(uiColor: .systemGray5)).clipShape(RoundedRectangle(cornerRadius: 25))
                Button("Confirm Rejection") {
                    showReject = false
                    if let api = apiViewModel, let sid = serverApplicationId {
                        Task {
                            isSubmitting = true
                            let ok = await api.rejectApplication(applicationId: sid, remarks: remarks)
                            isSubmitting = false
                            if ok { successMessage = "Application has been rejected."; showSuccess = true }
                        }
                    } else { onReject(); dismiss() }
                }
                .font(.headline).foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(Color.red).clipShape(RoundedRectangle(cornerRadius: 25))
            }
        }
        .padding(24).padding(.top, 10)
        .presentationDetents([.height(360)])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(30)
    }

    private var disburseSheet: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Disburse Loan").font(.title3.bold())
            Text("Confirm disbursement for \(detail.borrowerName).")
                .font(.subheadline).foregroundStyle(.secondary)
            labeledField("Approved Amount", binding: $disburseAmount, keyboard: .numberPad)
            
            VStack(alignment: .leading, spacing: 8) {
                labeledField("Interest Rate (%)", binding: $disburseRate, keyboard: .decimalPad)
                
                // AI Suggestion Box
                if isLoadingSuggestion {
                    HStack(spacing: 8) {
                        ProgressView()
                            .scaleEffect(0.7)
                        Text("Generating AI suggestion...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 4)
                } else if let rate = suggestedRate {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: "sparkles")
                                .foregroundStyle(.purple)
                            Text("AI Suggested Rate: \(String(format: "%.1f", rate))%")
                                .font(.caption.bold())
                                .foregroundStyle(.purple)
                            
                            Spacer()
                            
                            Button("Apply") {
                                disburseRate = String(format: "%.1f", rate)
                            }
                            .font(.caption2.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.purple.opacity(0.1))
                            .foregroundStyle(.purple)
                            .clipShape(Capsule())
                        }
                        
                        if let explanation = suggestionExplanation {
                            Text(explanation)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(10)
                    .background(Color.purple.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.purple.opacity(0.2), lineWidth: 1)
                    )
                    .padding(.top, 4)
                }
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Manager Remarks (optional)").font(.caption.bold()).foregroundStyle(.secondary)
                TextField("Remarks...", text: $remarks, axis: .vertical)
                    .lineLimit(3...5).padding(12)
                    .background(Color(uiColor: .systemGray6)).clipShape(RoundedRectangle(cornerRadius: 12))
            }
            Spacer()
            HStack(spacing: 14) {
                Button("Cancel") { showDisburse = false }
                    .font(.headline).foregroundStyle(.primary)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Color(uiColor: .systemGray5)).clipShape(RoundedRectangle(cornerRadius: 25))
                Button("Confirm") {
                    showDisburse = false
                    if let api = apiViewModel, let sid = serverApplicationId {
                        Task {
                            isSubmitting = true
                            let ok = await api.disburseApplication(
                                applicationId: sid,
                                approvedAmount: Double(disburseAmount) ?? detail.amount,
                                interestRate: Double(disburseRate) ?? detail.interestRate,
                                remarks: remarks
                            )
                            isSubmitting = false
                            if ok { successMessage = "Loan disbursed! EMI schedule generated."; showSuccess = true }
                        }
                    } else { onApprove(); dismiss() }
                }
                .font(.headline).foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(Color(red: 0.13, green: 0.7, blue: 0.45)).clipShape(RoundedRectangle(cornerRadius: 25))
            }
        }
        .padding(24).padding(.top, 10)
        .presentationDetents([.height(680), .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(30)
        .task {
            if suggestedRate == nil, let api = apiViewModel, let sid = serverApplicationId {
                isLoadingSuggestion = true
                if let (rate, expl) = await api.getSuggestedInterestRate(applicationId: sid) {
                    suggestedRate = rate
                    suggestionExplanation = expl
                }
                isLoadingSuggestion = false
            }
        }
    }

    // MARK: - Helpers



    private func infoRow(_ label: String, _ value: String, valueColor: Color = .primary) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value).fontWeight(.semibold).foregroundStyle(valueColor)
        }
        .font(.subheadline)
    }

    private func labeledField(_ label: String, binding: Binding<String>, keyboard: UIKeyboardType) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.caption.bold()).foregroundStyle(.secondary)
            TextField(label, text: binding)
                .keyboardType(keyboard)
                .padding(12)
                .background(Color(uiColor: .systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func formattedDate(_ date: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "d MMM, yyyy"; return f.string(from: date)
    }
}

// MARK: - Card style helper for manager view

private extension View {
    func managerCard() -> some View {
        self.padding(18)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(uiColor: .systemBackground))
                    .shadow(color: .black.opacity(0.03), radius: 8, y: 2)
            )
    }
}

// MARK: - Preview

#Preview {
    LoanDetailView(detail: LoanDetailItem(
        id: UUID(),
        applicationCode: "LMS-2024-0841",
        borrowerName: "Priya Nair",
        isRecommended: true,
        submittedDate: Date(),
        loanType: "Home Loan",
        amount: 1_250_000,
        tenureMonths: 240,
        interestRate: 8.5,
        emiAmount: 10_840,
        processingFee: 12_500,
        creditScore: 742,
        monthlyIncome: 95_000,
        companyName: "TechCorp Pvt Ltd",
        foirPercentage: 42
    ))
}
