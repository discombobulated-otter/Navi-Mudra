import SwiftUI

struct OfficerLoansView: View {
    @State var viewModel: ManagerViewModel
    @State var apiViewModel = ManagerApplicationAPIViewModel()
    var officer: BankEmployee
    
    @State private var selectedLoanForReassign: PendingApprovalItem?
    
    var officerLoans: [PendingApprovalItem] {
        let apps = apiViewModel.allApplications.filter { $0.assignedOfficerId?.lowercased() == officer.id.uuidString.lowercased() }
        return apps.map { $0.toPendingApprovalItem() }
    }
    
    var body: some View {
        Group {
            if officerLoans.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 48))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                    Text("No loans assigned to this officer.")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(officerLoans) { loan in
                        if let serverApp = apiViewModel.allApplications.first(where: { $0.id.lowercased() == loan.id.uuidString.lowercased() }) {
                            let detailItem = serverApp.toLoanDetailItem()
                            NavigationLink(destination: LoanDetailView(
                                detail: detailItem,
                                serverApplication: serverApp,
                                applicationStatus: serverApp.status,
                                apiViewModel: apiViewModel,
                                serverApplicationId: serverApp.id
                            )) {
                                loanRow(for: loan)
                            }
                            .swipeActions(edge: .leading) {
                                Button {
                                    selectedLoanForReassign = loan
                                } label: {
                                    Label("Reassign", systemImage: "person.2.badge.gearshape")
                                }
                                .tint(.blue)
                            }
                        } else {
                            loanRow(for: loan)
                                .swipeActions(edge: .leading) {
                                    Button {
                                        selectedLoanForReassign = loan
                                    } label: {
                                        Label("Reassign", systemImage: "person.2.badge.gearshape")
                                    }
                                    .tint(.blue)
                                }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle(officer.fullName)
        .navigationBarTitleDisplayMode(.inline)
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .scrollContentBackground(.hidden)
        .task {
            await apiViewModel.loadAllApplications()
        }
        .refreshable {
            await apiViewModel.loadAllApplications(forceRefresh: true)
        }
        .sheet(item: $selectedLoanForReassign) { loan in
            ReassignOfficerSheet(
                loan: loan,
                currentOfficerId: officer.id,
                viewModel: viewModel,
                apiViewModel: apiViewModel
            )
        }
    }
    
    private func loanRow(for loan: PendingApprovalItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(loan.borrowerName)
                .font(.headline)
                .foregroundStyle(.primary)
            
            HStack {
                Text(loan.loanType.replacingOccurrences(of: "_", with: " ").capitalized)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                Spacer()
                
                Text(ManagerViewModel.formatIndianAmount(loan.requestedAmount))
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
            }
            
            HStack {
                Text("Status: \(loan.status.replacingOccurrences(of: "_", with: " ").capitalized)")
                    .font(.caption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(statusColor(for: loan.status).opacity(0.1))
                    .foregroundStyle(statusColor(for: loan.status))
                    .clipShape(Capsule())
                
                Spacer()
                
                Text(loan.requestedDate, style: .date)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }
    
    private func statusColor(for status: String) -> Color {
        switch status.lowercased() {
        case "approved", "disbursed":
            return .green
        case "pending", "under_review":
            return .orange
        case "rejected":
            return .red
        default:
            return .blue
        }
    }
}

struct ReassignOfficerSheet: View {
    @Environment(\.dismiss) private var dismiss
    let loan: PendingApprovalItem
    let currentOfficerId: UUID
    var viewModel: ManagerViewModel
    var apiViewModel: ManagerApplicationAPIViewModel
    
    @State private var isSubmitting = false
    @State private var showError = false
    @State private var errorMessage = ""
    
    var availableOfficers: [BankEmployee] {
        viewModel.officersUnderManager.filter { $0.id != currentOfficerId && $0.role == .officer }
    }
    
    var body: some View {
        NavigationStack {
            List {
                Section(header: Text("Application Details")) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(loan.borrowerName)
                            .font(.headline)
                        Text(loan.applicationCode)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                
                Section(header: Text("Select New Officer")) {
                    if availableOfficers.isEmpty {
                        Text("No other officers available in your branch.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(availableOfficers) { officer in
                            Button {
                                Task { await reassign(to: officer) }
                            } label: {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(officer.fullName)
                                            .font(.body)
                                            .foregroundStyle(.primary)
                                        Text(officer.email)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if isSubmitting {
                                        ProgressView()
                                    }
                                }
                            }
                            .disabled(isSubmitting)
                        }
                    }
                }
            }
            .navigationTitle("Reassign Application")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .disabled(isSubmitting)
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }
    
    private func reassign(to officer: BankEmployee) async {
        isSubmitting = true
        let success = await apiViewModel.reassignOfficer(
            applicationId: loan.id.uuidString.lowercased(),
            newOfficerId: officer.id.uuidString.lowercased()
        )
        isSubmitting = false
        
        if success {
            dismiss()
        } else {
            errorMessage = apiViewModel.errorMessage ?? "An unknown error occurred."
            showError = true
        }
    }
}
