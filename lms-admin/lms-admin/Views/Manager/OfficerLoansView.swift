import SwiftUI

struct OfficerLoansView: View {
    @State var viewModel: ManagerViewModel
    var officer: BankEmployee
    
    var officerLoans: [ApplicationSummary] {
        viewModel.applications(forOfficer: officer.id)
    }
    
    var body: some View {
        Group {
            if officerLoans.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 48))
                        .foregroundStyle(.tertiary)
                    Text("No loans assigned to this officer.")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(officerLoans) { loan in
                        if let detailItem = viewModel.buildLoanDetail(for: loan.id) {
                            NavigationLink(destination: LoanDetailView(
                                detail: detailItem,
                                onApprove: { viewModel.processApplication(id: loan.id) },
                                onReject: { viewModel.processApplication(id: loan.id) },
                                onSendBack: { viewModel.processApplication(id: loan.id) }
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
    }
    
    private func loanRow(for loan: ApplicationSummary) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(loan.borrowerName)
                .font(.headline)
                .foregroundStyle(.primary)
            
            HStack {
                Text(loan.loanType.replacingOccurrences(of: "_", with: " ").capitalized + " Loan")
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
                
                Text(loan.submittedDate, style: .date)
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
