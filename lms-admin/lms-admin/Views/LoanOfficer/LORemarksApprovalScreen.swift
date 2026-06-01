import SwiftUI

// MARK: - LO Remarks & Approval Screen
// Officer can escalate to manager or send back to borrower, with remarks.

struct LORemarksApprovalScreen: View {

    var viewModel: LoanOfficerViewModel
    let application: LOLoanApplication
    
    /// Real API view model for network calls
    var apiViewModel: LOApplicationAPIViewModel? = nil
    /// The real server application ID (UUID) — needed for API calls
    var serverApplicationId: String? = nil
    
    @State private var recommendation: RecommendationType = .escalate
    @State private var remarks                = ""
    @State private var recommendedRate        = ""
    @State private var showSubmitConfirmation = false
    @State private var showSuccessAlert       = false
    @State private var isSubmitting           = false
    @Environment(\.dismiss) var dismiss

    enum RecommendationType: String, CaseIterable {
        case escalate  = "Escalate to Manager"
        case sendBack  = "Send Back to Borrower"
    }

    var isFormValid: Bool  { !remarks.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    // A borrower can only submit a loan application after KYC is verified.
    // The application stage being at riskReview or beyond confirms KYC is complete.
    var kycComplete: Bool  { application.stage != .kycPending }
    var riskReviewed: Bool { application.riskProfile.riskScore > 0 }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {

                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Final Review").font(.largeTitle.bold())
                    Text("\(application.borrower.name) • \(application.id)").foregroundColor(.gray)
                }

                // Summary
                VStack(alignment: .leading, spacing: 14) {
                    Text("Application Summary").font(.headline)
                    LOInfoRow(label: "Loan Type",    value: application.loanType.rawValue)
                    LOInfoRow(label: "Amount",        value: application.amount)
                    LOInfoRow(label: "Risk Level",    value: application.risk.rawValue, valueColor: application.risk.color)
                    LOInfoRow(label: "Credit Score",  value: "\(application.riskProfile.creditScore)")
                    LOInfoRow(label: "Current Stage", value: application.stage.rawValue, valueColor: application.stage.color)
                }
                .cardStyle()

                // Interest rate recommendation
                VStack(alignment: .leading, spacing: 14) {
                    Text("Interest Rate Recommendation").font(.headline)
                    LOInfoRow(label: "Current Rate", value: application.interestRate)
                    HStack {
                        Text("Recommended Rate").foregroundColor(.gray)
                        Spacer()
                        TextField("e.g. 9.5%", text: $recommendedRate)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 100)
                            .keyboardType(.decimalPad)
                    }
                }
                .cardStyle()

                // Checklist
                VStack(alignment: .leading, spacing: 14) {
                    Text("Review Checklist").font(.headline)
                    checklistRow(title: "KYC Verification",         complete: kycComplete)
                    checklistRow(title: "Risk Assessment",           complete: riskReviewed)
                    checklistRow(title: "Documents Reviewed",        complete: !application.documents.isEmpty)
                    checklistRow(title: "Borrower Details Verified", complete: true)
                }
                .cardStyle()

                // Decision
                VStack(alignment: .leading, spacing: 14) {
                    Text("Decision").font(.headline)
                    Picker("Decision", selection: $recommendation) {
                        ForEach(RecommendationType.allCases, id: \.self) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)

                    Text("Officer Remarks")
                        .font(.subheadline.bold())
                        .foregroundColor(.gray)

                    TextEditor(text: $remarks)
                        .frame(height: 160)
                        .padding(8)
                        .background(AppTheme.Colors.background)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.borderLavender, lineWidth: 1)
                        )

                    if !isFormValid {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.circle")
                            Text("Remarks are required before submitting")
                        }
                        .font(.caption)
                        .foregroundColor(.orange)
                    } else if recommendation == .escalate && !kycComplete {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.circle")
                            Text("All documents must be verified before escalating to a manager")
                        }
                        .font(.caption)
                        .foregroundColor(.orange)
                    }
                }
                .cardStyle()

                // Submit
                Button {
                    showSubmitConfirmation = true
                } label: {
                    if isSubmitting {
                        HStack {
                            ProgressView()
                                .tint(.white)
                            Text("Submitting...")
                                .foregroundColor(.white)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.gray)
                        .clipShape(RoundedRectangle(cornerRadius: 50))
                    } else {
                        LOPrimaryActionButton(
                            recommendation == .escalate ? "Escalate to Manager" : "Send Back to Borrower",
                            icon: recommendation == .escalate ? "arrow.up.forward.circle.fill" : "arrow.uturn.backward.circle.fill",
                            color: recommendation == .escalate ? AppTheme.Colors.primary : .orange
                        )
                    }
                }
                .disabled(!isFormValid || isSubmitting || (recommendation == .escalate && !kycComplete))
                .opacity(isFormValid && !isSubmitting && (recommendation != .escalate || kycComplete) ? 1 : 0.5)
            }
            .padding()
        }
        .background(AppTheme.Colors.background)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            remarks          = application.officerRemarks
            recommendedRate  = application.recommendedRate ?? ""
        }
        .alert("Confirm Submission", isPresented: $showSubmitConfirmation) {
            Button("Submit") {
                Task {
                    await submitDecision()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            if recommendation == .escalate {
                Text("You are about to escalate \(application.borrower.name)'s application to the manager for final approval.")
            } else {
                Text("You are about to send back \(application.borrower.name)'s application to the borrower for corrections.")
            }
        }
        .alert("Submitted Successfully", isPresented: $showSuccessAlert) {
            Button("OK") { dismiss() }
        } message: {
            if recommendation == .escalate {
                Text("The application has been escalated to the manager for final review.")
            } else {
                Text("The application has been sent back to the borrower.")
            }
        }
    }
    
    private func submitDecision() async {
        isSubmitting = true
        
        if let api = apiViewModel, let serverId = serverApplicationId {
            // Use real API
            let success: Bool
            if recommendation == .escalate {
                success = await api.escalateToManager(applicationId: serverId, remarks: remarks)
            } else {
                success = await api.sendBackToBorrower(applicationId: serverId, remarks: remarks)
            }
            if success {
                showSuccessAlert = true
            }
        } else {
            // Fallback to local datastore
            viewModel.submitOfficerReview(
                applicationIdCode: application.id,
                isApproved: recommendation == .escalate,
                remarks: remarks,
                recommendedRate: Double(recommendedRate) ?? 9.5
            )
            showSuccessAlert = true
        }
        
        isSubmitting = false
    }

    func checklistRow(title: String, complete: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: complete ? "checkmark.circle.fill" : "circle")
                .foregroundColor(complete ? .green : .gray)
            Text(title).foregroundColor(complete ? .primary : .gray)
            Spacer()
        }
    }
}

#Preview {
    NavigationStack { LORemarksApprovalScreen(viewModel: LoanOfficerViewModel(officer: BankEmployee(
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
