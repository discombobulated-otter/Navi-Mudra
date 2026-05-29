import SwiftUI

// MARK: - Loan Detail View
// Displays the full details of a loan application for the manager to review.
// Shows applicant info, loan details, borrower profile, and approval actions.

struct LoanDetailView: View {
    
    // The detail data to display
    let detail: LoanDetailItem
    
    // Callbacks for manager actions (local datastore fallback)
    var onApprove: () -> Void = {}
    var onReject: () -> Void = {}
    var onSendBack: () -> Void = {}
    
    // Real API integration (optional)
    var apiViewModel: ManagerApplicationAPIViewModel? = nil
    var serverApplicationId: String? = nil
    
    // Remarks text bound to the input field
    @State private var remarks: String = ""
    @State private var showingSendBackAlert = false
    @State private var showDisburseSheet = false
    @State private var disburseAmount: String = ""
    @State private var disburseRate: String = ""
    @State private var isSubmitting = false
    @State private var showSuccessAlert = false
    @State private var successMessage = ""
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            
            // MARK: - Navigation Header
            headerBar
            
            ScrollView {
                VStack(spacing: 18) {
                    
                    // MARK: - Top Profile Card
                    profileCard
                    
                    // MARK: - Loan Details Section
                    loanDetailsCard
                    
                    // MARK: - Borrower Profile Section
                    borrowerProfileCard
                    
                    // Add some bottom padding before the sticky footer
                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)
                .padding(.bottom, 120) // Leave space for sticky bottom actions
            }
        }
        .background(
            Color(red: 0.95, green: 0.93, blue: 0.99)
                .ignoresSafeArea()
        )
        .overlay(alignment: .bottom) {
            // MARK: - Sticky Bottom Actions
            bottomActionView
        }
        .navigationBarHidden(true)
    }
    
    // MARK: - Header Bar
    
    private var headerBar: some View {
        HStack {
            Button(action: { dismiss() }) {
                ZStack {
                    Circle()
                        .fill(Color(uiColor: .systemBackground))
                        .frame(width: 40, height: 40)
                        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
                    
                    Image(systemName: "chevron.left")
                        .font(.body)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                }
            }
            
            Spacer()
            
            Text("Loan Details")
                .font(.title3)
                .fontWeight(.bold)
            
            Spacer()
            
            // Invisible placeholder to center the title
            Circle().frame(width: 40, height: 40).opacity(0)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
    }
    
    // MARK: - Profile Card
    
    private var profileCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(detail.applicationCode)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            HStack {
                Text(detail.borrowerName)
                    .font(.title2)
                    .fontWeight(.bold)
                
                
                Spacer()
            }
            
            HStack(spacing: 6) {
                Image(systemName: "calendar")
                    .foregroundStyle(.secondary)
                Text("Submitted \(formattedDate(detail.submittedDate))")
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.03), radius: 8, y: 2)
        )
    }
    
    // MARK: - Loan Details Card
    
    private var loanDetailsCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("LOAN DETAILS")
                .font(.caption)
                .fontWeight(.bold)
                .tracking(1.5)
                .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
            
            HStack(alignment: .top) {
                detailColumn(label: "Type", value: detail.loanType)
                detailColumn(label: "Amount", value: ManagerViewModel.formatIndianAmount(detail.amount))
            }
            
            HStack(alignment: .top) {
                detailColumn(label: "Tenure", value: detail.tenureText)
                detailColumn(label: "EMI", value: "\(ManagerViewModel.formatIndianAmount(detail.emiAmount))/mo")
            }
            
            HStack(alignment: .top) {
                detailColumn(label: "Interest", value: "\(String(format: "%.1f", detail.interestRate))% p.a.")
                detailColumn(label: "Fee", value: ManagerViewModel.formatIndianAmount(detail.processingFee))
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.03), radius: 8, y: 2)
        )
    }
    
    // MARK: - Borrower Profile Card
    
    private var borrowerProfileCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("BORROWER PROFILE")
                .font(.caption)
                .fontWeight(.bold)
                .tracking(1.5)
                .foregroundStyle(.secondary)
            
            // Credit Score Row
            HStack {
                Text("Credit Score")
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(detail.creditScore)")
                    .fontWeight(.semibold)
                
                Text(detail.creditScoreLabel)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(RoundedRectangle(cornerRadius: 4).fill(detail.creditScoreColor))
            }
            
            Divider()
            
            // Income Row
            HStack {
                Text("Monthly Income")
                    .foregroundStyle(.secondary)
                Spacer()
                Text(ManagerViewModel.formatIndianAmount(detail.monthlyIncome))
                    .fontWeight(.semibold)
            }
            
            Divider()
            
            // Employment Row
            HStack {
                Text("Employment")
                    .foregroundStyle(.secondary)
                Spacer()
                Text(detail.companyName)
                    .fontWeight(.semibold)
            }
            
            Divider()
            
            // FOIR Progress Bar Row
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("FOIR")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(Int(detail.foirPercentage))%")
                        .fontWeight(.semibold)
                }
                
                // Progress Bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(uiColor: .systemGray5))
                            .frame(height: 8)
                        
                        Capsule()
                            .fill(Color(red: 0.48, green: 0.18, blue: 0.95))
                            .frame(width: geometry.size.width * CGFloat(detail.foirPercentage / 100), height: 8)
                    }
                }
                .frame(height: 8)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.03), radius: 8, y: 2)
        )
    }
    
    // MARK: - Bottom Action View
    
    private var bottomActionView: some View {
        VStack(spacing: 16) {
            
            // Disburse and Reject buttons side-by-side
            HStack(spacing: 16) {
                // Reject Button
                Button(action: {
                    if let api = apiViewModel, let serverId = serverApplicationId {
                        Task {
                            isSubmitting = true
                            let success = await api.rejectApplication(applicationId: serverId, remarks: remarks.isEmpty ? "Rejected by manager" : remarks)
                            isSubmitting = false
                            if success {
                                successMessage = "Application has been rejected."
                                showSuccessAlert = true
                            }
                        }
                    } else {
                        onReject()
                        dismiss()
                    }
                }) {
                    Text("Reject")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: 25)
                                .stroke(Color.red, lineWidth: 1.5)
                        )
                }
                .disabled(isSubmitting)
                
                // Disburse Button
                Button(action: {
                    disburseAmount = "\(Int(detail.amount))"
                    disburseRate = String(format: "%.1f", detail.interestRate)
                    showDisburseSheet = true
                }) {
                    Text("Disburse")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(red: 0.48, green: 0.18, blue: 0.95))
                        .cornerRadius(25)
                        .shadow(color: Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.3), radius: 8, x: 0, y: 4)
                }
                .disabled(isSubmitting)
            }
            
            // Send Back Button
            Button(action: { showingSendBackAlert = true }) {
                Text("Send Back with Remarks")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
            }
            .disabled(isSubmitting)
            .sheet(isPresented: $showingSendBackAlert) {
                VStack(alignment: .leading, spacing: 20) {
                    
                    Text("Please enter your remarks for the officer.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    TextField("Add remark...", text: $remarks, axis: .vertical)
                        .lineLimit(5...10)
                        .padding(16)
                        .background(Color(uiColor: .systemGray6))
                        .cornerRadius(16)
                    
                    Spacer()
                    
                    HStack(spacing: 16) {
                        Button("Cancel") {
                            showingSendBackAlert = false
                        }
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(uiColor: .systemGray5))
                        .cornerRadius(25)
                        
                        Button("Send Back") {
                            showingSendBackAlert = false
                            if let api = apiViewModel, let serverId = serverApplicationId {
                                Task {
                                    isSubmitting = true
                                    let success = await api.sendBackApplication(applicationId: serverId, remarks: remarks)
                                    isSubmitting = false
                                    if success {
                                        successMessage = "Application sent back to officer."
                                        showSuccessAlert = true
                                    }
                                }
                            } else {
                                onSendBack()
                                dismiss()
                            }
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(red: 0.48, green: 0.18, blue: 0.95))
                        .cornerRadius(25)
                    }
                }
                .padding(24)
                .padding(.top, 10)
                .presentationDetents([.height(350)])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(30)
            }
            .sheet(isPresented: $showDisburseSheet) {
                disburseSheetView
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
        .alert("Success", isPresented: $showSuccessAlert) {
            Button("OK") { dismiss() }
        } message: {
            Text(successMessage)
        }
    }
    
    private var disburseSheetView: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Disburse Loan")
                .font(.title3.bold())
            
            Text("Confirm the disbursement details for \(detail.borrowerName).")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Approved Amount")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                TextField("Amount", text: $disburseAmount)
                    .keyboardType(.numberPad)
                    .padding(12)
                    .background(Color(uiColor: .systemGray6))
                    .cornerRadius(12)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Interest Rate (%)")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                TextField("Rate", text: $disburseRate)
                    .keyboardType(.decimalPad)
                    .padding(12)
                    .background(Color(uiColor: .systemGray6))
                    .cornerRadius(12)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Manager Remarks (optional)")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                TextField("Remarks...", text: $remarks, axis: .vertical)
                    .lineLimit(3...5)
                    .padding(12)
                    .background(Color(uiColor: .systemGray6))
                    .cornerRadius(12)
            }
            
            Spacer()
            
            HStack(spacing: 16) {
                Button("Cancel") {
                    showDisburseSheet = false
                }
                .font(.headline)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color(uiColor: .systemGray5))
                .cornerRadius(25)
                
                Button("Confirm Disbursement") {
                    showDisburseSheet = false
                    if let api = apiViewModel, let serverId = serverApplicationId {
                        Task {
                            isSubmitting = true
                            let success = await api.disburseApplication(
                                applicationId: serverId,
                                approvedAmount: Double(disburseAmount) ?? detail.amount,
                                interestRate: Double(disburseRate) ?? detail.interestRate,
                                remarks: remarks
                            )
                            isSubmitting = false
                            if success {
                                successMessage = "Loan has been disbursed successfully! EMI schedule has been generated."
                                showSuccessAlert = true
                            }
                        }
                    } else {
                        onApprove()
                        dismiss()
                    }
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color(red: 0.13, green: 0.7, blue: 0.45))
                .cornerRadius(25)
            }
        }
        .padding(24)
        .padding(.top, 10)
        .presentationDetents([.height(500)])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(30)
    }
    
    // MARK: - Helpers
    
    private func detailColumn(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM, yyyy"
        return formatter.string(from: date)
    }
}

// MARK: - Preview

#Preview {
    LoanDetailView(detail: LoanDetailItem(
        id: UUID(),
        applicationCode: "LMS-2024-0841",
        borrowerName: "Priya Nair",
        isRecommended: true,
        submittedDate: Calendar.current.date(from: DateComponents(year: 2024, month: 10, day: 12)) ?? Date(),
        loanType: "Home Loan",
        amount: 1250000,
        tenureMonths: 240,
        interestRate: 8.5,
        emiAmount: 10840,
        processingFee: 12500,
        creditScore: 742,
        monthlyIncome: 95000,
        companyName: "TechCorp Pvt Ltd",
        foirPercentage: 42
    ))
}
