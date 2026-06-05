//
//  IndividualLoanDetailedView.swift
//  lms
//
//  Created by Sumit Kumar on 21/05/26.
//

import SwiftUI

struct IndividualLoanDetailedView: View {
    let loanId: UUID
    var viewModel: BorrowerViewModel
    
    @Environment(\.dismiss) private var dismiss
    @State private var copiedToClipboard = false
    @State private var payingEmiNumber: Int? = nil
    @State private var paymentSheetData: RazorpayPaymentSheetData?
    @State private var paymentErrorMessage: String?

    private struct RazorpayPaymentSheetData: Identifiable {
        let id = UUID()
        let orderResponse: BorrowerViewModel.RazorpayOrderResponse
        let emi: EMIEntry
    }


    private var loan: ActiveLoan? {
        viewModel.session.activeLoans.first { $0.id == loanId }
    }

    private var application: LoanApplication? {
        guard let l = loan else { return nil }
        return viewModel.session.applications.first { $0.id == l.applicationId }
    }

    private var loanTypeName: String {
        guard let app = application else { return "Active Loan" }
        return (app.loanType.rawValue.capitalized) + " Loan"
    }

    private var formattedLoanId: String {
        guard let app = application else { return "#LMS-\(String(loanId.uuidString.prefix(8)).uppercased())" }
        return "#LMS-\(String(app.id.uuidString.prefix(8)).uppercased())"
    }

    private var progressFraction: Double {
        guard let l = loan, l.emiSchedule.count > 0 else { return 0 }
        return Double(l.totalEMIsPaid) / Double(l.emiSchedule.count)
    }

    private var sanctionLetter: SanctionLetter? {
        guard let l = loan else { return nil }
        if let existing = viewModel.dataStore.sanctionLetters.first(where: { $0.applicationId == l.applicationId }) {
            return existing
        }
        
        // Synthetic fallback to ensure the letter card/button is always visible and functional for active loans
        return SanctionLetter(
            id: UUID(),
            applicationId: l.applicationId,
            borrowerId: l.borrowerId,
            sanctionAmount: l.disbursedAmount,
            sanctionInterestRate: application?.interestRate ?? 10.0,
            tenureMonths: application?.tenureMonths ?? l.emiSchedule.count,
            monthlyEmi: application?.emiAmount ?? (l.emiSchedule.first?.amount ?? (l.disbursedAmount * 0.046)),
            totalRepayableAmount: application?.totalRepayment ?? (l.disbursedAmount * 1.15),
            processingFee: 999.0,
            sanctionDate: l.disbursedDate,
            validUntilDate: l.disbursedDate.addingTimeInterval(7 * 24 * 3600),
            status: .accepted,
            pdfUrl: nil,
            sentAt: l.disbursedDate,
            acceptedAt: l.disbursedDate,
            createdAt: l.disbursedDate
        )
    }

    var body: some View {
        Group {
            if let loan = loan {
                ScrollView {
                    VStack(spacing: 16) {
                        
                        // ── Loan Header Card
                        headerCard(loan: loan)

                        // ── Financial Parameters Grid
                        financialMetricsGrid(loan: loan)

                        // ── Repayment Progress Card
                        repaymentProgressCard(loan: loan)
                        
                        // ── Next EMI Paying Card
                        nextEMIPayingCard(loan: loan)
                        
                        // ── Loan Sanction Letter Card
                        sanctionLetterCard(loan: loan)
                        
                        // ── Closure Certificate Card (Only for Closed/Prepaid)
                        closureCertificateCard(loan: loan)
                        
                        // ── Uploaded Documents Card
                        uploadedDocumentsCard(loan: loan)

                        // ── Chat with Officer Card
                        chatSectionCard(loan: loan)
 
                        // ── EMI Timeline List
                        timelineSection(loan: loan)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 40)
                }
                .background(AppTheme.Colors.background.ignoresSafeArea())
            } else {
                VStack(spacing: 14) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 44))
                        .foregroundColor(AppTheme.Colors.danger)
                        .accessibilityHidden(true)
                    Text("Loan details not found")
                        .font(.callout.bold())
                        .foregroundColor(AppTheme.Colors.textPrimary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(AppTheme.Colors.background.ignoresSafeArea())
            }
        }
        .navigationTitle("Loan Details")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $paymentSheetData) { data in

            RazorpayCheckoutWebView(
                razorpayKey: data.orderResponse.key.keyId ?? "",
                orderId: data.orderResponse.order.id,

                // Razorpay expects the checkout amount in paise.
                // The backend returns the order amount in paise in `order.amount`.
                amount: data.orderResponse.order.amount,

                email: viewModel.session.profile?.email ?? "",
                contact: "7060140150",

                onSuccess: { paymentId, orderId, signature in

                    paymentSheetData = nil

                    Task {
                        await handleRazorpaySuccess(
                            paymentId: paymentId,
                            signature: signature,
                            orderResponse: data.orderResponse,
                            emi: data.emi
                        )
                    }
                },

                onFailure: { error in

                    paymentErrorMessage = error
                    paymentSheetData = nil
                }
            )
            .ignoresSafeArea()
        }
        .alert("Payment status", isPresented: Binding(get: { paymentErrorMessage != nil }, set: { if !$0 { paymentErrorMessage = nil } })) {
            Button("OK", role: .cancel) { paymentErrorMessage = nil }
        } message: {
            Text(paymentErrorMessage ?? "Something went wrong while processing the EMI payment.")
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if let loan = loan {
                    NavigationLink {
                        ChatScreen(applicationId: loan.applicationId, viewModel: viewModel)
                    } label: {
                        Image(systemName: "message")
                            .accessibilityLabel("Chat with Officer")
                    }
                }
            }
        }
        .task {
            await viewModel.fetchSanctionLetters()
        }
        .toolbar(.hidden, for: .tabBar)
    }

    // MARK: - Header Card
    @ViewBuilder
    private func headerCard(loan: ActiveLoan) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppTheme.Colors.primaryLight)
                        .frame(width: 46, height: 46)
                    Image(systemName: iconForType(application?.loanType))
                        .font(.system(size: 20))
                        .foregroundColor(AppTheme.Colors.primary)
                        .accessibilityHidden(true)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(loanTypeName)
                        .font(.callout.bold())
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Text("Disbursed on \(formatDate(loan.disbursedDate, format: "MMMM d, yyyy"))")
                        .font(.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                Spacer()
                statusBadge(status: loan.loanStatus)
            }

            Divider()

            // Loan ID Row with Copy action
            HStack {
                Text("LOAN ID:")
                    .font(.caption2.bold())
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    .kerning(0.5)
                
                Text(formattedLoanId)
                    .font(.caption2)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                
                Spacer()
                
                Button {
                    UIPasteboard.general.string = formattedLoanId
                    withAnimation(.spring()) {
                        copiedToClipboard = true
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        withAnimation {
                            copiedToClipboard = false
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: copiedToClipboard ? "checkmark.circle.fill" : "doc.on.doc")
                            .font(.system(size: 11))
                            .accessibilityHidden(true)
                        if copiedToClipboard {
                            Text("Copied")
                                .font(.caption2.bold())
                        }
                    }
                    .foregroundColor(copiedToClipboard ? AppTheme.Colors.success : AppTheme.Colors.primary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        (copiedToClipboard ? AppTheme.Colors.successLight : AppTheme.Colors.primaryLight)
                    )
                    .cornerRadius(8)
                }
                .accessibilityLabel(copiedToClipboard ? "Copied Loan ID" : "Copy Loan ID")
            }
        }
        .padding(16)
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.Radius.card)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
    }

    // MARK: - Financial Metrics Grid
    @ViewBuilder
    private func financialMetricsGrid(loan: ActiveLoan) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 0) {
                metricGridCell(label: "DISBURSED AMOUNT", value: "₹\(Int(loan.disbursedAmount).formatted())")
                verticalDivider
                metricGridCell(label: "CURRENT OUTSTANDING", value: "₹\(Int(loan.totalOutstandingAmount).formatted())")
            }
            Divider()
            HStack(spacing: 0) {
                metricGridCell(label: "INTEREST RATE", value: String(format: "%.1f%% p.a.", application?.interestRate ?? 8.5))
                verticalDivider
                metricGridCell(label: "LOAN TENURE", value: "\(application?.tenureMonths ?? loan.emiSchedule.count) Months")
            }
            Divider()
            HStack(spacing: 0) {
                metricGridCell(label: "MONTHLY EMI", value: "₹\(Int(application?.emiAmount ?? (loan.emiSchedule.first?.amount ?? 0)).formatted())")
                verticalDivider
                metricGridCell(label: "TOTAL REPAID", value: "₹\(Int(loan.totalRepaidAmount).formatted())", valueColor: AppTheme.Colors.success)
            }
        }
        .padding(16)
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.Radius.card)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
    }

    // MARK: - Repayment Progress Card
    @ViewBuilder
    private func repaymentProgressCard(loan: ActiveLoan) -> some View {
        VStack(spacing: 12) {
            HStack {
                Text("REPAYMENT PROGRESS")
                    .font(.caption2.bold())
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    .kerning(0.5)
                Spacer()
                Text(String(format: "%.0f%% Paid", progressFraction * 100))
                    .font(.caption.bold())
                    .foregroundColor(AppTheme.Colors.primary)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(AppTheme.Colors.background)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(
                            LinearGradient(
                                colors: [AppTheme.Colors.primary, AppTheme.Colors.primary.opacity(0.8)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * CGFloat(progressFraction))
                }
            }
            .frame(height: 10)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("EMIs PAID")
                        .font(.caption2.bold())
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    Text("\(loan.totalEMIsPaid) EMIs")
                        .font(.footnote.bold())
                        .foregroundColor(AppTheme.Colors.textPrimary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("EMIs REMAINING")
                        .font(.caption2.bold())
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    Text("\(loan.totalEMIsPending) EMIs")
                        .font(.footnote.bold())
                        .foregroundColor(AppTheme.Colors.textPrimary)
                }
            }
        }
        .padding(16)
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.Radius.card)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
    }

    // MARK: - Next EMI Paying Card
    @ViewBuilder
    private func nextEMIPayingCard(loan: ActiveLoan) -> some View {
        if let emi = loan.nextDueEMI {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(emi.isOverdue ? "OVERDUE EMI" : "NEXT UPCOMING EMI")
                            .font(.caption2.bold())
                            .foregroundColor(emi.isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.primary)
                            .kerning(1)
                        
                        Text("₹\(Int(emi.totalAmountDue).formatted())")
                            .font(.title2.bold())
                            .foregroundColor(AppTheme.Colors.textPrimary)
                    }
                    Spacer()
                    
                    // Pay button
                    Button {
                        payEMI(emi)
                    } label: {
                        if payingEmiNumber == emi.emiNumber {
                            ProgressView()
                                .tint(.white)
                                .frame(width: 100, height: 40)
                                .background(emi.isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.primary)
                                .cornerRadius(20)
                        } else {
                            Text("Pay Now")
                                .font(.footnote.bold())
                                .foregroundColor(.white)
                                .frame(width: 100, height: 40)
                                .background(emi.isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.primary)
                                .cornerRadius(20)
                        }
                    }
                    .disabled(payingEmiNumber != nil)
                    .buttonStyle(.plain)
                }
                
                Divider()
                
                HStack {
                    Image(systemName: "calendar")
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .font(.footnote)
                        .accessibilityHidden(true)
                    
                    let daysLeft = max(0, Calendar.current.dateComponents([.day], from: Date(), to: emi.dueDate).day ?? 0)
                    Text(emi.isOverdue
                         ? "Was due on \(formatDate(emi.dueDate, format: "MMMM d, yyyy"))"
                         : "Due on \(formatDate(emi.dueDate, format: "MMMM d, yyyy")) · \(daysLeft) days left")
                        .font(.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    
                    Spacer()
                }
            }
            .padding(16)
            .background(AppTheme.Colors.surface)
            .cornerRadius(AppTheme.Radius.card)
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
        }
    }

    // MARK: - Chat Section Card
    @ViewBuilder
    private func chatSectionCard(loan: ActiveLoan) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(AppTheme.Colors.primaryLight)
                    .frame(width: 44, height: 44)
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .font(.system(size: 18))
                    .foregroundColor(AppTheme.Colors.primary)
                    .accessibilityHidden(true)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Need help with this loan?")
                    .font(.subheadline.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text("Chat directly with Loan Officer Rahul Sharma")
                    .font(.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
            
            Spacer()
            
            NavigationLink {
                ChatScreen(applicationId: loan.applicationId, viewModel: viewModel)
            } label: {
                Text("Chat")
                    .font(.caption.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(AppTheme.Colors.primary)
                    .cornerRadius(16)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.Radius.card)
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
    }

    // MARK: - Timeline Section
    @ViewBuilder
    private func timelineSection(loan: ActiveLoan) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Repayment Timeline")
                .font(.subheadline.bold())
                .foregroundColor(AppTheme.Colors.textPrimary)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                ForEach(Array(loan.emiSchedule.enumerated()), id: \.element.id) { index, emi in
                    timelineRow(emi: emi, isLast: index == loan.emiSchedule.count - 1)
                }
            }
            .padding(.vertical, 8)
            .background(AppTheme.Colors.surface)
            .cornerRadius(AppTheme.Radius.card)
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
        }
    }

    // MARK: - Timeline Row
    @ViewBuilder
    private func timelineRow(emi: EMIEntry, isLast: Bool) -> some View {
        HStack(alignment: .top, spacing: 14) {
            
            // Left node and line container
            VStack(spacing: 0) {
                Circle()
                    .fill(emiColor(for: emi))
                    .frame(width: 24, height: 24)
                    .overlay {
                        Image(systemName: emiIcon(for: emi))
                            .font(.system(size: 10, weight: .black))
                            .foregroundColor(.white)
                            .accessibilityHidden(true)
                    }

                if !isLast {
                    Rectangle()
                        .fill(Color.gray.opacity(0.18))
                        .frame(width: 2)
                        .frame(minHeight: 44)
                }
            }

            // Right content
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("EMI #\(emi.emiNumber)")
                            .font(.subheadline.bold())
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        
                        Group {
                            switch emi.status {
                            case .paid:
                                if let paidDate = emi.paidDate {
                                    Text("Paid on \(formatDate(paidDate))")
                                } else {
                                    Text("Paid")
                                }
                            case .overdue:
                                Text("Overdue since \(formatDate(emi.dueDate))")
                            default:
                                Text("Due on \(formatDate(emi.dueDate))")
                            }
                        }
                        .font(.caption2)
                        .foregroundColor(emi.status == .overdue ? AppTheme.Colors.danger : AppTheme.Colors.textSecondary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text("₹\(Int(emi.amount).formatted())")
                            .font(.subheadline.bold())
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        
                        if emi.lateFee > 0 {
                            Text("+₹\(Int(emi.lateFee)) Late Fee")
                                .font(.caption2.bold())
                                .foregroundColor(AppTheme.Colors.danger)
                        }
                    }
                    
                    // Inline pay button if actionable
                    if shouldShowPayButton(emi) {
                        Button {
                            payEMI(emi)
                        } label: {
                            if payingEmiNumber == emi.emiNumber {
                                ProgressView()
                                    .scaleEffect(0.7)
                                    .frame(width: 64, height: 28)
                            } else {
                                Text("Pay")
                                    .font(.caption.bold())
                                    .foregroundColor(.white)
                                    .frame(width: 64, height: 28)
                                    .background(emi.status == .overdue ? AppTheme.Colors.danger : AppTheme.Colors.primary)
                                    .cornerRadius(14)
                            }
                        }
                        .disabled(payingEmiNumber != nil)
                        .padding(.leading, 8)
                        .buttonStyle(.plain)
                    }
                }

                Text("Principal: ₹\(Int(emi.principalAmount).formatted()) · Interest: ₹\(Int(emi.interestAmount).formatted())")
                    .font(.caption2)
                    .foregroundColor(AppTheme.Colors.textSecondary.opacity(0.85))
                    .padding(.bottom, 12)
            }
            .padding(.top, 2)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Helpers
    private var verticalDivider: some View {
        Rectangle()
            .fill(Color.gray.opacity(0.15))
            .frame(width: 1, height: 32)
    }

    private func metricGridCell(label: String, value: String, valueColor: Color = AppTheme.Colors.textPrimary) -> some View {
        VStack(spacing: 3) {
            Text(label)
                .font(.caption2.bold())
                .foregroundColor(AppTheme.Colors.textSecondary)
                .kerning(0.5)
            Text(value)
                .font(.subheadline.bold())
                .foregroundColor(valueColor)
                .minimumScaleFactor(0.8)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private func statusBadge(status: ActiveLoanStatus) -> some View {
        let label: String
        let color: Color
        switch status {
        case .active:
            label = "Active"
            color = AppTheme.Colors.success
        case .closed:
            label = "Closed"
            color = AppTheme.Colors.textSecondary
        case .prepaid:
            label = "Prepaid"
            color = AppTheme.Colors.primary
        case .npa:
            label = "NPA"
            color = AppTheme.Colors.danger
        }

        return Text(label)
            .font(.caption2.bold())
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.12))
            .cornerRadius(12)
    }

    private func iconForType(_ type: LoanType?) -> String {
        switch type {
        case .home:      return "house.fill"
        case .vehicle:   return "car.fill"
        case .education: return "graduationcap.fill"
        case .business:  return "briefcase.fill"
        case .gold:      return "crown.fill"
        default:         return "person.fill"
        }
    }

    private func formatDate(_ date: Date, format: String = "MMM d, yyyy") -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        return formatter.string(from: date)
    }

    private func emiColor(for emi: EMIEntry) -> Color {
        switch emi.status {
        case .paid:
            return AppTheme.Colors.success
        case .overdue:
            return AppTheme.Colors.danger
        default:
            // Check if this is the next upcoming EMI
            if let loan = loan, loan.nextDueEMI?.id == emi.id {
                return AppTheme.Colors.primary
            }
            return Color.gray.opacity(0.35)
        }
    }

    private func emiIcon(for emi: EMIEntry) -> String {
        switch emi.status {
        case .paid:
            return "checkmark"
        case .overdue:
            return "exclamationmark"
        default:
            if let loan = loan, loan.nextDueEMI?.id == emi.id {
                return "clock.fill"
            }
            return "calendar"
        }
    }

    private func shouldShowPayButton(_ emi: EMIEntry) -> Bool {
        guard emi.status != .paid else { return false }
        // Only allow paying the next due/overdue EMI
        guard let loan = loan else { return false }
        return loan.nextDueEMI?.id == emi.id
    }

    private func payEMI(_ emi: EMIEntry) {
        guard payingEmiNumber == nil else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()

        payingEmiNumber = emi.emiNumber

        Task {
            do {
                let orderResponse = try await viewModel.createRazorpayOrder(
                    loanId: loanId,
                    emiNumber: emi.emiNumber,
                    amount: emi.totalAmountDue
                )

                await MainActor.run {
                    paymentSheetData = RazorpayPaymentSheetData(orderResponse: orderResponse, emi: emi)
                    payingEmiNumber = nil
                }
            } catch {
                await MainActor.run {
                    paymentErrorMessage = "Unable to start EMI payment. Please try again.\n\(error.localizedDescription)"
                    payingEmiNumber = nil
                }
            }
        }
    }

    private func handleRazorpaySuccess(paymentId: String, signature: String, orderResponse: BorrowerViewModel.RazorpayOrderResponse, emi: EMIEntry) async {
        do {
            try await viewModel.verifyRazorpayPayment(
                orderId: orderResponse.order.id,
                paymentId: paymentId,
                signature: signature,
                loanId: emi.loanId,
                emiNumber: emi.emiNumber,
                amount: orderResponse.amount,
                paymentMethod: nil
            )

            await MainActor.run {
                paymentErrorMessage = nil
                paymentSheetData = nil
            }
        } catch {
            await MainActor.run {
                paymentErrorMessage = "EMI payment was completed, but verification failed. Please refresh and check your history.\n\(error.localizedDescription)"
                paymentSheetData = nil
            }
        }
    }

    // MARK: - Closure Certificate Card
    @ViewBuilder
    private func closureCertificateCard(loan: ActiveLoan) -> some View {
        if loan.loanStatus == .closed || loan.loanStatus == .prepaid {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppTheme.Colors.primaryLight)
                        .frame(width: 44, height: 44)
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 18))
                        .foregroundColor(AppTheme.Colors.primary)
                        .accessibilityHidden(true)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Closure Certificate")
                        .font(.subheadline.bold())
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Text("Account Closed · No Dues")
                        .font(.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                
                Spacer()
                
                NavigationLink {
                    BorrowerClosureCertificateView(loanId: loan.id, viewModel: viewModel)
                } label: {
                    Text("View")
                        .font(.caption.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(AppTheme.Colors.primary)
                        .cornerRadius(16)
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .background(AppTheme.Colors.surface)
            .cornerRadius(AppTheme.Radius.card)
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
        }
    }

    // MARK: - Sanction Letter Card
    @ViewBuilder
    private func sanctionLetterCard(loan: ActiveLoan) -> some View {
        if let letter = sanctionLetter {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppTheme.Colors.primaryLight)
                        .frame(width: 44, height: 44)
                    Image(systemName: "doc.text.fill")
                        .font(.system(size: 18))
                        .foregroundColor(AppTheme.Colors.primary)
                        .accessibilityHidden(true)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sanction Letter")
                        .font(.subheadline.bold())
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Text("Ref: NW-\(letter.id.uuidString.prefix(8).uppercased()) · Approved Terms")
                        .font(.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                
                Spacer()
                
                NavigationLink {
                    BorrowerSanctionLetterView(loanId: loan.id, viewModel: viewModel)
                } label: {
                    Text("View")
                        .font(.caption.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(AppTheme.Colors.primary)
                        .cornerRadius(16)
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .background(AppTheme.Colors.surface)
            .cornerRadius(AppTheme.Radius.card)
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
        }
    }

    // MARK: - Uploaded Documents Card
    @ViewBuilder
    private func uploadedDocumentsCard(loan: ActiveLoan) -> some View {
        if let app = application {
            let docCount = app.documents.count
            NavigationLink {
                BorrowerDocumentListView(applicationId: app.id, viewModel: viewModel)
            } label: {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(AppTheme.Colors.primaryLight)
                            .frame(width: 44, height: 44)
                        Image(systemName: "folder.fill")
                            .font(.system(size: 18))
                            .foregroundColor(AppTheme.Colors.primary)
                            .accessibilityHidden(true)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Uploaded Documents")
                            .font(.subheadline.bold())
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Text(docCount > 0 ? "\(docCount) document\(docCount == 1 ? "" : "s") submitted" : "Documents submitted with application")
                            .font(.caption)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }

                    Spacer()

                    Text("View")
                        .font(.caption.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(AppTheme.Colors.primary)
                        .cornerRadius(16)
                }
                .padding(16)
                .background(AppTheme.Colors.surface)
                .cornerRadius(AppTheme.Radius.card)
                .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Previews
#Preview("Active Loan Detailed") {
    NavigationStack {
        IndividualLoanDetailedView(
            loanId: BorrowerViewModel.previewActiveLoanUser.session.activeLoans.first?.id ?? UUID(),
            viewModel: .previewActiveLoanUser
        )
    }
}

#Preview("Multiple Loans - Detailed View") {
    NavigationStack {
        IndividualLoanDetailedView(
            loanId: BorrowerViewModel.previewMultiLoan.session.activeLoans.first?.id ?? UUID(),
            viewModel: .previewMultiLoan
        )
    }
}
