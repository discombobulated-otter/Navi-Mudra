// HistoryView.swift
// lms
//
// History tab — Payment history and Loan history segments.
// Reads from BorrowerSession exclusively — no local data or hardcoded values.
// Covers: completed EMIs, overdue EMIs, active + closed loans.

import SwiftUI
import UIKit
struct HistoryView: View {

    var viewModel: BorrowerViewModel
    @State private var selectedSegment: HistorySegment = .payment
    @State private var selectedApplication: LoanApplication?

    enum HistorySegment: String, CaseIterable {
        case payment = "Payments"
        case loan    = "Loans"
    }
    
    

    // All paid/overdue EMIs sorted by paid date descending
    private var allEMIHistory: [(emi: EMIEntry, loan: ActiveLoan, application: LoanApplication?)] {
        let allLoans = viewModel.session.activeLoans
        return allLoans.flatMap { loan -> [(emi: EMIEntry, loan: ActiveLoan, application: LoanApplication?)] in
            let app = viewModel.session.applications.first { $0.id == loan.applicationId }
            return loan.emiSchedule
                .filter { $0.status == .paid || $0.status == .overdue }
                .sorted { ($0.paidDate ?? $0.dueDate) > ($1.paidDate ?? $1.dueDate) }
                .map { (emi: $0, loan: loan, application: app) }
        }
    }

    // All applications that are disbursed/active/approved/closed/draft/submitted/rejected + active loans
    private var loanHistory: [(application: LoanApplication, activeLoan: ActiveLoan?)] {
        let relevantStatuses: Set<ApplicationStatus> = [.draft, .submitted, .disbursed, .active, .approved, .closed, .rejected]
        return viewModel.session.applications
            .filter { relevantStatuses.contains($0.status) }
            .sorted { $0.applicationDate > $1.applicationDate }
            .map { app in
                let loan = viewModel.session.activeLoans
                    .first { $0.applicationId == app.id }
                return (application: app, activeLoan: loan)
            }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // ── Segment control
                Picker("", selection: $selectedSegment) {
                    ForEach(HistorySegment.allCases, id: \.self) { seg in
                        Text(seg.rawValue).tag(seg)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 12)

                // ── Content
                List {
                    switch selectedSegment {
                    case .payment:
                        PaymentHistorySection(items: allEMIHistory, viewModel: viewModel)
                    case .loan:
                        LoanHistorySection(items: loanHistory, onSelectApp: { app in
                            selectedApplication = app
                        }, viewModel: viewModel)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .padding(.bottom, 32)
                .refreshable {
                    await viewModel.fetchActiveLoans()
                    await viewModel.fetchApplications()
                }
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle("History")
            .toolbarTitleDisplayMode(.inlineLarge)
            .navigationDestination(for: UUID.self) { loanId in
                IndividualLoanDetailedView(loanId: loanId, viewModel: viewModel)
            }
            .sheet(item: $selectedApplication) { app in
                ApplicationDetailsSheet(application: app) {
                    selectedApplication = nil
                }
            }
        }
    }
}

// MARK: - Payment History Section
private struct PaymentHistorySection: View {
    let items: [(emi: EMIEntry, loan: ActiveLoan, application: LoanApplication?)]
    let viewModel: BorrowerViewModel

    var body: some View {
        if items.isEmpty {
            EmptyHistoryView(
                icon: "indianrupeesign.circle",
                title: "No payments yet",
                subtitle: "Your EMI payment history will appear here."
            )
        } else {
            // Summary row
            let totalPaid = items.filter { $0.emi.status == .paid }.reduce(0.0) { $0 + $1.emi.amount }
            HistorySummaryRow(
                label: "Total Paid",
                value: "₹\(Int(totalPaid).formatted())",
                count: items.filter { $0.emi.status == .paid }.count,
                unit: "EMI"
            )
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 10, trailing: 16))

            ForEach(items, id: \.emi.id) { item in
                PaymentRow(emi: item.emi, application: item.application, viewModel: viewModel)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
            }
        }
    }
}

private struct PaymentRow: View {
    let emi: EMIEntry
    let application: LoanApplication?
    let viewModel: BorrowerViewModel
    
    @State private var isDownloading = false
    @State private var downloadedURL: URL? = nil
    @State private var showError = false

    private var loanTypeName: String {
        (application?.loanType.rawValue.capitalized ?? "Loan") + " EMI"
    }

    private var monthLabel: String {
        let f = DateFormatter(); f.dateFormat = "MMMM yyyy"
        return f.string(from: emi.dueDate)
    }

    private var paidLabel: String {
        guard let d = emi.paidDate else { return emi.status == .overdue ? "Overdue" : "—" }
        let f = DateFormatter()
        f.dateFormat = "MMM d, yyyy 'at' h:mm a"
        return "Paid on \(f.string(from: d))"
    }

    private var displayAmount: Double {
        emi.amount + emi.lateFee
    }

    private var isOverdue: Bool { emi.status == .overdue }

    var body: some View {
        HStack {
            // Status icon
            ZStack {
                Circle()
                    .fill(isOverdue ? AppTheme.Colors.warningLight : AppTheme.Colors.successLight)
                    .frame(width: 36, height: 36)
                Image(systemName: isOverdue ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                    .font(.system(size: 16))
                    .foregroundColor(isOverdue ? AppTheme.Colors.warning : AppTheme.Colors.success)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("\(loanTypeName) #\(emi.emiNumber) · \(monthLabel)")
                    .font(.footnote.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(paidLabel)
                    .font(.caption2)
                    .foregroundColor(isOverdue ? AppTheme.Colors.warning : AppTheme.Colors.textSecondary)
                if let txnId = emi.transactionId {
                    Text("Txn: \(txnId)")
                        .font(.caption2)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                if emi.lateFee > 0 {
                    Text("Penalty: ₹\(Int(emi.lateFee).formatted())")
                        .font(.caption2)
                        .foregroundColor(AppTheme.Colors.danger)
                }
            }
            .accessibilityElement(children: .combine)

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                VStack(alignment: .trailing, spacing: 3) {
                    Text("₹\(Int(displayAmount).formatted())")
                        .font(.subheadline.bold())
                        .foregroundColor(isOverdue ? AppTheme.Colors.danger : AppTheme.Colors.success)
                    // Principal / Interest breakdown
                    Text("P: ₹\(Int(emi.principalAmount).formatted())")
                        .font(.caption2)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                .accessibilityElement(children: .combine)
                
                if emi.status == .paid {
                    Button(action: {
                        downloadReceipt()
                    }) {
                        if isDownloading {
                            ProgressView()
                                .scaleEffect(0.7)
                        } else {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.down.doc")
                                    .accessibilityHidden(true)
                                Text("Receipt")
                            }
                            .font(.caption2.bold())
                            .foregroundColor(AppTheme.Colors.primary)
                        }
                    }
                    .padding(.top, 4)
                    .disabled(isDownloading)
                    .accessibilityLabel("Download Receipt")
                }
            }
        }
        .cardStyle()
        .sheet(item: Binding<URLWrapper?>(
            get: { downloadedURL.map { URLWrapper(url: $0) } },
            set: { downloadedURL = $0?.url }
        )) { wrapper in
            if #available(iOS 16.0, *) {
                // For simplicity we use standard ShareSheet to save/view PDF
                ShareSheet(items: [wrapper.url])
            } else {
                ShareSheet(items: [wrapper.url])
            }
        }
        .alert("Download Failed", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Failed to download the receipt. Please try again.")
        }
    }
    
    private func downloadReceipt() {
        let loanId = emi.loanId
        let emiId = emi.id
        isDownloading = true
        Task {
            do {
                let url = try await viewModel.downloadEmiReceipt(loanId: loanId, emiId: emiId)
                await MainActor.run {
                    self.downloadedURL = url
                    self.isDownloading = false
                }
            } catch {
                await MainActor.run {
                    self.isDownloading = false
                    self.showError = true
                }
            }
        }
    }
}

// Wrapper to make URL Identifiable for sheet
struct URLWrapper: Identifiable {
    let id = UUID()
    let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Loan History Section
private struct LoanHistorySection: View {
    let items: [(application: LoanApplication, activeLoan: ActiveLoan?)]
    let onSelectApp: (LoanApplication) -> Void
    var viewModel: BorrowerViewModel

    @State private var appToDelete: LoanApplication? = nil
    @State private var isDeletingDraft = false
    @State private var deleteError: String? = nil

    var body: some View {
        Group {
            if items.isEmpty {
                EmptyHistoryView(
                    icon: "doc.text",
                    title: "No loans yet",
                    subtitle: "Your loan applications and history will appear here."
                )
            } else {
                let borrowedItems = items.filter { $0.activeLoan != nil || $0.application.status == .disbursed || $0.application.status == .closed || $0.application.status == .active }
                HistorySummaryRow(
                    label: "Total Borrowed",
                    value: "₹\(Int(borrowedItems.reduce(0.0) { $0 + $1.application.requestedAmount }).formatted())",
                    count: borrowedItems.count,
                    unit: "Loan"
                )
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 10, trailing: 16))

                ForEach(items, id: \.application.id) { item in
                    Group {
                        if let activeLoan = item.activeLoan {
                            LoanRow(application: item.application, activeLoan: item.activeLoan)
                                .overlay {
                                    NavigationLink(value: activeLoan.id) {
                                        EmptyView()
                                    }
                                    .opacity(0)
                                }
                        } else {
                            Button {
                                onSelectApp(item.application)
                            } label: {
                                LoanRow(application: item.application, activeLoan: item.activeLoan)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        if item.application.status == .draft {
                            Button(role: .destructive) {
                                appToDelete = item.application
                            } label: {
                                Label("Delete", systemImage: "trash.fill")
                            }
                        }
                    }
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                }
            }
        }
        .alert("Delete Draft?", isPresented: Binding(
            get: { appToDelete != nil },
            set: { if !$0 { appToDelete = nil } }
        )) {
            Button("Cancel", role: .cancel) { appToDelete = nil }
            Button("Delete", role: .destructive) {
                guard let app = appToDelete else { return }
                appToDelete = nil
                Task {
                    do {
                        try await viewModel.deleteDraftApplication(app)
                    } catch {
                        deleteError = error.localizedDescription
                    }
                }
            }
        } message: {
            Text("This draft loan application will be permanently deleted. This cannot be undone.")
        }
        .alert("Deletion Failed", isPresented: Binding(
            get: { deleteError != nil },
            set: { if !$0 { deleteError = nil } }
        )) {
            Button("OK", role: .cancel) { deleteError = nil }
        } message: {
            Text(deleteError ?? "")
        }
    }
}

private struct LoanRow: View {
    let application: LoanApplication
    let activeLoan: ActiveLoan?

    private var disbursedDate: String {
        guard let d = application.disbursementDate else { return "—" }
        let f = DateFormatter(); f.dateFormat = "MMM yyyy"
        return f.string(from: d)
    }

    private var closedDate: String {
        guard let d = activeLoan?.actualClosureDate else { return "—" }
        let f = DateFormatter(); f.dateFormat = "MMM yyyy"
        return f.string(from: d)
    }

    private var statusColor: Color {
        switch application.status {
        case .disbursed, .active: return AppTheme.Colors.success
        case .approved:           return AppTheme.Colors.primary
        case .rejected:           return AppTheme.Colors.danger
        case .closed:             return AppTheme.Colors.textSecondary
        default:                  return AppTheme.Colors.warning
        }
    }

    private var statusLabel: String {
        if activeLoan?.loanStatus == .closed { return "Closed" }
        return application.status.rawValue.capitalized
    }

    private var emiProgress: String? {
        guard let loan = activeLoan, loan.loanStatus == .active else { return nil }
        return "\(loan.totalEMIsPaid)/\(loan.emiSchedule.count) EMIs paid"
    }

    var body: some View {
        HStack {
            // Loan type icon
            ZStack {
                Circle()
                    .fill(AppTheme.Colors.primaryLight)
                    .frame(width: 40, height: 40)
                Image(systemName: loanTypeIcon(application.loanType))
                    .font(.system(size: 16))
                    .foregroundColor(AppTheme.Colors.primary)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text("\(application.loanType.rawValue.capitalized) Loan")
                        .font(.footnote.bold())
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    // Status badge
                    Text(statusLabel)
                        .font(.caption2.bold())
                        .foregroundColor(statusColor)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(statusColor.opacity(0.12))
                        .cornerRadius(6)
                }
                Text("#LMS-\(application.id.uuidString.prefix(8).uppercased())")
                    .font(.caption2)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                if let progress = emiProgress {
                    Text(progress)
                        .font(.caption2)
                        .foregroundColor(AppTheme.Colors.primary)
                }
                if activeLoan?.loanStatus == .closed {
                    Text("Closed \(closedDate)")
                        .font(.caption2)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("₹\(Int(application.requestedAmount).formatted())")
                    .font(.subheadline.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(disbursedDate)
                    .font(.caption2)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                Text(String(format: "%.1f%% p.a.", application.interestRate ?? 11.5))
                    .font(.caption2)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    private func loanTypeIcon(_ type: LoanType) -> String {
        switch type {
        case .home:      return "house.fill"
        case .personal:  return "person.fill"
        case .vehicle:   return "car.fill"
        case .education: return "graduationcap.fill"
        case .business:  return "briefcase.fill"
        default:         return "indianrupeesign.circle"
        }
    }
}

// MARK: - Summary Row
private struct HistorySummaryRow: View {
    let label: String
    let value: String
    let count: Int
    let unit: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                Text(value)
                    .font(.title3.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
            }
            Spacer()
            Text("\(count) \(unit)\(count == 1 ? "" : "s")")
                .font(.caption.bold())
                .foregroundColor(AppTheme.Colors.primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(AppTheme.Colors.primaryLight)
                .cornerRadius(AppTheme.Radius.pill)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Empty State
private struct EmptyHistoryView: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 12) {
            Spacer(minLength: 80)
            Image(systemName: icon)
                .font(.system(size: 40))
                .foregroundColor(AppTheme.Colors.textSecondary.opacity(0.4))
                .accessibilityHidden(true)
            Text(title)
                .font(.subheadline.bold())
                .foregroundColor(AppTheme.Colors.textPrimary)
            Text(subtitle)
                .font(.footnote)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
            Spacer(minLength: 80)
        }
        .frame(maxWidth: .infinity)
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets())
    }
}

// MARK: - Previews
#Preview("Empty — New User") {
    HistoryView(viewModel: .previewNewUser)
}

#Preview("Active Loan — Payments") {
    HistoryView(viewModel: .previewActiveLoanUser)
}

#Preview("Multiple Loans — Full History") {
    HistoryView(viewModel: .previewMultiLoan)
}

#Preview("Loan Tab — Active Loan") {
    let vm = BorrowerViewModel.previewActiveLoanUser
    HistoryView(viewModel: vm)
        .onAppear { }
}
