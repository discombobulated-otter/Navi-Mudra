import SwiftUI

struct OfficerLoansView: View {
    @State var viewModel: ManagerViewModel
    @State var apiViewModel = ManagerApplicationAPIViewModel()
    var officer: BankEmployee
    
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
                        } else {
                            loanRow(for: loan)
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
