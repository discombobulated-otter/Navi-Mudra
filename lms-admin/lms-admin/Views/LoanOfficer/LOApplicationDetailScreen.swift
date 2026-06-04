import SwiftUI

// MARK: - LO Application Detail Screen
// Ported from the loan officer team's ApplicationDetailScreen.swift.
// Shows borrower info, documents, risk summary via segmented tabs.

struct LOApplicationDetailScreen: View {

    var viewModel: LoanOfficerViewModel
    let application: LOLoanApplication
    var apiViewModel: LOApplicationAPIViewModel? = nil
    var serverApplicationId: String? = nil
    @State private var selectedTab   = 0
    @State private var documents: [LOKYCDocument] = []
    @State private var selectedDocument: LOKYCDocument? = nil
    @State private var localServerApplication: LOServerApplication? = nil
    
    private var currentApplication: LOLoanApplication {
        localServerApplication?.toDisplayModel() ?? application
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {

                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text(application.borrower.name)
                            .font(AppTheme.Font.title.bold())
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                        Text("Customer ID: \(application.id)")
                            .font(AppTheme.Font.subhead)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                        HStack(spacing: 16) {
                            Label(currentApplication.loanType.rawValue, systemImage: "building.columns")
                            Label(currentApplication.tenure, systemImage: "calendar")
                        }
                        .font(AppTheme.Font.footnote)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        Text(currentApplication.amount)
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(AppTheme.Colors.primary)
                    }

                    // Tab picker
                    Picker("Details", selection: $selectedTab) {
                        Text("Info").tag(0)
                        Text("Documents").tag(1)
                        Text("Risk").tag(2)
                        if currentApplication.stage.rawValue.lowercased() == "disbursed" {
                            Text("EMI Schedule").tag(3)
                        }
                    }
                    .pickerStyle(.segmented)

                    // Tab content
                    switch selectedTab {
                    case 0: borrowerInfoSection
                    case 1: documentsSection
                    case 2: riskSummarySection
                    case 3: emiScheduleSection
                    default: borrowerInfoSection
                    }
                }
                .padding()
            }

            // Fixed action buttons
            actionButtonsSection
                .padding(.horizontal)
                .padding(.bottom, 12)
                .background(AppTheme.Colors.background)
        }
        .background(AppTheme.Colors.background)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if documents.isEmpty { documents = currentApplication.documents }
        }
        .task {
            if let id = serverApplicationId ?? localServerApplication?.id ?? application.id.components(separatedBy: "-").last, let vm = apiViewModel {
                if let detail = await vm.getApplicationDetail(id: id) {
                    self.localServerApplication = detail
                    self.documents = detail.toDisplayModel().documents
                }
            }
        }

        .sheet(item: $selectedDocument) { doc in
            if let idx = documents.firstIndex(where: { $0.id == doc.id }) {
                let binding = $documents[idx]
                NavigationStack {
                    LODocumentViewerScreen(
                        document: binding,
                        onVerify: {
                            guard let docId = binding.wrappedValue.networkId, let vm = apiViewModel else { return false }
                            return await vm.verifyApplicationDocument(documentId: docId, verified: true, remarks: nil)
                        },
                        onResubmit: { notes in
                            guard let docId = binding.wrappedValue.networkId, let vm = apiViewModel else { return false }
                            return await vm.verifyApplicationDocument(documentId: docId, verified: false, remarks: notes)
                        }
                    )
                }
            }
        }
    }
}

// MARK: - Borrower Info

extension LOApplicationDetailScreen {

    var borrowerInfoSection: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 16) {
                SectionLabel(text: "Personal Information")
                LOInfoRow(label: "Phone",   value: currentApplication.borrower.phone)
                LOInfoRow(label: "Email",   value: currentApplication.borrower.email)
                LOInfoRow(label: "Address", value: currentApplication.borrower.address)
            }
            .cardStyle()

            VStack(alignment: .leading, spacing: 16) {
                SectionLabel(text: "Employment Details")
                LOInfoRow(label: "Occupation",      value: currentApplication.borrower.employment)
                LOInfoRow(label: "Employer",        value: currentApplication.borrower.employer)
                LOInfoRow(label: "Monthly Income",  value: currentApplication.borrower.monthlyIncome)
                LOInfoRow(label: "Experience",      value: "\(currentApplication.borrower.yearsEmployed) Years")
            }
            .cardStyle()

            VStack(alignment: .leading, spacing: 16) {
                SectionLabel(text: "Loan Details")
                LOInfoRow(label: "Loan Type",   value: application.loanType.rawValue)
                LOInfoRow(label: "Amount",      value: application.amount)
                LOInfoRow(label: "Tenure",      value: application.tenure)
                LOInfoRow(label: "Interest Rate", value: application.interestRate)
                LOInfoRow(label: "Application Date",
                          value: application.submissionDate.formatted(date: .abbreviated, time: .omitted))
            }
            .cardStyle()
        }
    }
}

// MARK: - Documents

extension LOApplicationDetailScreen {

    var documentsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(documents.enumerated()), id: \.element.id) { _, doc in
                Button { selectedDocument = doc } label: {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: AppTheme.Radius.small)
                                .fill(doc.status == .verified ? AppTheme.Colors.successLight :
                                      doc.status == .rejected ? AppTheme.Colors.danger.opacity(0.1) :
                                      AppTheme.Colors.primaryLight)
                                .frame(width: 40, height: 40)
                            Image(systemName: doc.status.icon)
                                .font(.system(size: 16))
                                .foregroundStyle(doc.status.color)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(doc.name)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(AppTheme.Colors.textPrimary)
                            Text(doc.type)
                                .font(.system(size: 12))
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                        }
                        Spacer()
                        LOStatusBadge(text: doc.status.rawValue, color: doc.status.color)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12))
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                    }
                    .padding()
                    .background(AppTheme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
                }
            }
        }
    }
    
    var emiScheduleSection: some View {
        VStack(spacing: 16) {
            if currentApplication.emiRecords.isEmpty {
                Text("No EMI schedule available.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                ForEach(currentApplication.emiRecords) { record in
                    HStack(spacing: 16) {
                        // Left: Month & Due Date
                        VStack(alignment: .leading, spacing: 4) {
                            Text(record.month)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.primary)
                            if let pd = record.paidDate {
                                Text("Paid on \(pd)")
                                    .font(.system(size: 12))
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("Due on \(record.dueDate)")
                                    .font(.system(size: 12))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        
                        Spacer()
                        
                        // Right: Amount & Status
                        VStack(alignment: .trailing, spacing: 4) {
                            Text(record.amount)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.primary)
                            
                            LOStatusBadge(text: record.status.rawValue, color: record.status.color)
                        }
                    }
                    .padding()
                    .background(AppTheme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
                }
            }
        }
    }
}

// MARK: - Risk Summary

extension LOApplicationDetailScreen {

    var creditScoreNormalized: Double {
        Double(currentApplication.riskProfile.creditScore - 300) / 600.0
    }

    var creditScoreColor: Color {
        currentApplication.riskProfile.creditScore >= 750 ? AppTheme.Colors.success :
        currentApplication.riskProfile.creditScore >= 650 ? .orange : AppTheme.Colors.danger
    }

    var incomeStabilityScore: Double {
        switch currentApplication.riskProfile.incomeStability {
        case "Very Stable": return 0.95
        case "Stable":      return 0.75
        case "Variable":    return 0.45
        default:            return 0.5
        }
    }

    var loanHistoryScore: Double {
        switch currentApplication.riskProfile.repaymentHistory {
        case "Excellent": return 0.9
        case "Good":      return 0.7
        case "Fair":      return 0.5
        default:          return 0.3
        }
    }

    var riskSummarySection: some View {
        VStack(spacing: 16) {
            LORiskScoreGauge(score: currentApplication.riskProfile.riskScore, maxScore: 100)
                .cardStyle()

            VStack(alignment: .leading, spacing: 16) {
                SectionLabel(text: "Credit Profile")
                creditScoreBar
                LOInfoRow(label: "Income Stability",    value: currentApplication.riskProfile.incomeStability)
                LOInfoRow(label: "Repayment History",   value: currentApplication.riskProfile.repaymentHistory)
                LOInfoRow(label: "Debt-to-Income Ratio",
                          value: String(format: "%.0f%%", currentApplication.riskProfile.debtToIncomeRatio * 100),
                          valueColor: currentApplication.riskProfile.debtToIncomeRatio > 0.4 ? AppTheme.Colors.danger : AppTheme.Colors.success)
                LOInfoRow(label: "Existing Loans",      value: "\(currentApplication.riskProfile.existingLoans)")
            }
            .cardStyle()

            VStack(alignment: .leading, spacing: 16) {
                SectionLabel(text: "Eligibility")
                LOInfoRow(label: "Max Eligible Amount",  value: currentApplication.riskProfile.maxEligibleAmount, valueColor: AppTheme.Colors.primary)
                LOInfoRow(label: "Recommended Tenure",   value: currentApplication.riskProfile.recommendedTenure)
                LOInfoRow(label: "Applied Amount",       value: currentApplication.amount)
                LOInfoRow(label: "Applied Tenure",       value: currentApplication.tenure)
            }
            .cardStyle()

            VStack(alignment: .leading, spacing: 14) {
                SectionLabel(text: "Risk Factor Breakdown")
                LORiskFactorBar(label: "Credit Score",    value: creditScoreNormalized,  color: creditScoreColor)
                LORiskFactorBar(label: "Income Stability",value: incomeStabilityScore,   color: .green)
                LORiskFactorBar(label: "Debt Ratio",
                                value: currentApplication.riskProfile.debtToIncomeRatio,
                                color: currentApplication.riskProfile.debtToIncomeRatio > 0.4 ? AppTheme.Colors.danger : AppTheme.Colors.success)
                LORiskFactorBar(label: "Loan History",    value: loanHistoryScore,        color: .blue)
            }
            .cardStyle()
        }
    }

    var creditScoreBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Credit Score").foregroundStyle(AppTheme.Colors.textSecondary)
                Spacer()
                Text("\(currentApplication.riskProfile.creditScore)")
                    .font(.headline.bold())
                    .foregroundStyle(creditScoreColor)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.gray.opacity(0.15))
                    Capsule().fill(creditScoreColor).frame(width: geo.size.width * creditScoreNormalized)
                }
            }
            .frame(height: 10)
            HStack {
                Text("300").font(.caption2).foregroundStyle(AppTheme.Colors.textSecondary)
                Spacer()
                Text("900").font(.caption2).foregroundStyle(AppTheme.Colors.textSecondary)
            }
        }
    }
}

// MARK: - Risk Factor Bar

struct LORiskFactorBar: View {
    let label: String
    let value: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label).font(.system(size: 13)).foregroundStyle(AppTheme.Colors.textSecondary)
                Spacer()
                Text(String(format: "%.0f%%", value * 100))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(AppTheme.Colors.textPrimary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.gray.opacity(0.12)).frame(height: 7)
                    Capsule().fill(color).frame(width: geo.size.width * min(value, 1.0), height: 7)
                }
            }
            .frame(height: 7)
        }
    }
}

// MARK: - Action Buttons

extension LOApplicationDetailScreen {

    var actionButtonsSection: some View {
        VStack(spacing: 12) {
            let status = currentApplication.backendStatus.lowercased()
            let hasResubmit = documents.contains(where: { $0.status == .resubmit })
            
            if status != "escalated" && status != "approved" && status != "rejected" && status != "disbursed" && status != "active" && !hasResubmit {
                NavigationLink {
                    LORemarksApprovalScreen(
                        viewModel: viewModel,
                        application: application,
                        apiViewModel: apiViewModel,
                        serverApplicationId: serverApplicationId
                    )
                } label: {
                    LOPrimaryActionButton("Final Review", color: AppTheme.Colors.primary)
                        .clipShape(Capsule())
                }
            }

            if currentApplication.stage == .approved {
                NavigationLink {
                    LOSanctionLetterScreen(application: application)
                } label: {
                    LOPrimaryActionButton("Generate Sanction Letter", color: .teal)
                }
            }
        }
    }
}

#Preview {
    NavigationStack { LOApplicationDetailScreen(viewModel: LoanOfficerViewModel(officer: BankEmployee(
        userId: UUID(),
        employeeCode: "LO-001",
        firstName: "Neha",
        lastName: "Sharma",
        email: "neha.sharma@bank.com",
        phoneNumber: "+91 98765 43210",
        branchName: "Mumbai HQ",
        branchId: "BR001",
        region: "West",
        role: .officer
    ), dataStore: BankDataStore()), application: loSampleApplications[0]) }
}
