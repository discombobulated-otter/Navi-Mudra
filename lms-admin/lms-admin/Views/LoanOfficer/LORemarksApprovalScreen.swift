import SwiftUI

// MARK: - LO Remarks & Approval Screen
// Ported from the loan officer team's RemarksApprovalScreen.swift.
// Officer submits a recommendation (approval or rejection) with remarks.

struct LORemarksApprovalScreen: View {

    var viewModel: LoanOfficerViewModel
    let application: LOLoanApplication
    @State private var recommendation: RecommendationType = .approval
    @State private var remarks                = ""
    @State private var recommendedRate        = ""
    @State private var showSubmitConfirmation = false
    @State private var showSuccessAlert       = false
    @Environment(\.dismiss) var dismiss

    enum RecommendationType: String, CaseIterable {
        case approval  = "Recommend Approval"
        case rejection = "Flag for Rejection"
    }

    var isFormValid: Bool  { !remarks.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    var kycComplete: Bool  { application.documents.allSatisfy { $0.status == .verified } }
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

                // Recommendation
                VStack(alignment: .leading, spacing: 14) {
                    Text("Recommendation").font(.headline)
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
                    }
                }
                .cardStyle()

                // Submit
                Button { showSubmitConfirmation = true } label: {
                    LOPrimaryActionButton(
                        "Submit Recommendation",
                        icon: recommendation == .approval ? "hand.thumbsup.fill" : "hand.thumbsdown.fill",
                        color: recommendation == .approval ? .green : .red
                    )
                }
                .disabled(!isFormValid)
                .opacity(isFormValid ? 1 : 0.5)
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
                viewModel.submitOfficerReview(
                    applicationIdCode: application.id, 
                    isApproved: recommendation == .approval, 
                    remarks: remarks, 
                    recommendedRate: Double(recommendedRate) ?? 9.5
                )
                showSuccessAlert = true 
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You are about to \(recommendation.rawValue.lowercased()) for \(application.borrower.name). This will be forwarded to the manager for final review.")
        }
        .alert("Submitted Successfully", isPresented: $showSuccessAlert) {
            Button("OK") { dismiss() }
        } message: {
            Text("Your recommendation has been forwarded to the manager for final decision.")
        }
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
