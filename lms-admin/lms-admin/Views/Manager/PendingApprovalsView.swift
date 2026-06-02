import SwiftUI

// MARK: - Pending Approvals View
// Full-screen list of loan applications awaiting the manager's decision.
// Has filter tabs (All, Escalated, High Risk), sort option, and scrollable cards.

struct PendingApprovalsView: View {
    // The shared view model with all pending approval data
    var viewModel: ManagerViewModel
    
    // API view model for real server data
    @State var apiViewModel = ManagerApplicationAPIViewModel()
    
    // The search text for filtering by borrower name
    @State private var searchText = ""
    
    // Which filter tab is active
    @State private var selectedFilter: ApprovalFilter = .all
    
    // Which sort order is active
    @State private var selectedSort: ApprovalSort = .newest
    
    // Whether the sort menu is showing
    @State private var showSortMenu = false
    
    // Access the dismiss action to go back
    @Environment(\.dismiss) private var dismiss
    
    // Check if presented inside a tab to hide back button
    var isPresentedAsTab: Bool = false
    
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 18) {

                    // MARK: - Search Bar
                    searchBar
                        .padding(.top, 4)

                    // MARK: - Segmented Filter
                    Picker("Filter", selection: $selectedFilter) {
                        Text("All").tag(ApprovalFilter.all)
                        Text("Escalated").tag(ApprovalFilter.inReview)
                        Text("Disbursed").tag(ApprovalFilter.approved)
                        Text("Rejected").tag(ApprovalFilter.rejected)
                    }
                    .pickerStyle(.segmented)

                    // MARK: - Status Bar
                    statusBar

                    // MARK: - Approval Cards List
                    ForEach(sortedItems) { item in
                        let isPreview = isRunningInPreview()
                        // Look in both escalated and all-applications lists
                        let serverApp = apiViewModel.escalatedApplications.first(where: { UUID(uuidString: $0.id) == item.id })
                            ?? apiViewModel.allApplications.first(where: { UUID(uuidString: $0.id) == item.id })
                        let detailItem = serverApp?.toLoanDetailItem() ?? (isPreview ? viewModel.buildLoanDetail(for: item.id) : nil)
                        if let detailItem = detailItem {
                            let appStatus = serverApp?.status ?? item.status
                            NavigationLink(destination: LoanDetailView(
                                detail: detailItem,
                                serverApplication: serverApp,
                                applicationStatus: appStatus,
                                onApprove: { viewModel.processApplication(id: item.id) },
                                onReject:  { viewModel.processApplication(id: item.id) },
                                onSendBack: { viewModel.processApplication(id: item.id) },
                                apiViewModel: apiViewModel,
                                serverApplicationId: serverApp?.id
                            )) {
                                ApprovalCardView(
                                    item: item,
                                    showActions: selectedFilter == .all,
                                    onApprove:  { viewModel.processApplication(id: item.id) },
                                    onReject:   { viewModel.processApplication(id: item.id) },
                                    onSendBack: { viewModel.processApplication(id: item.id) }
                                )
                            }
                            .buttonStyle(.plain)
                        } else {
                            ApprovalCardView(item: item, showActions: selectedFilter == .all, onApprove: {}, onReject: {}, onSendBack: {})
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 30)
            }
        }
        .background(
            // Light lavender background to match the home screen
            Color(red: 0.95, green: 0.93, blue: 0.99)
                .ignoresSafeArea()
        )
        .navigationTitle("Applications")
        .navigationBarTitleDisplayMode(.large)
        .task {
            await apiViewModel.loadEscalatedApplications()
            await apiViewModel.loadAllApplications()
        }
    }
    

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)

            TextField("Search borrower or loan...", text: $searchText)
                .font(.subheadline)

            if !searchText.isEmpty {
                Button(action: { searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
    }
    
    // MARK: - Status Bar

    private var statusBar: some View {
        HStack {
            let label: String = {
                switch selectedFilter {
                case .all:      return "\(filteredItems.count) total applications"
                case .inReview: return "\(filteredItems.count) awaiting decision"
                case .approved: return "\(filteredItems.count) disbursed"
                case .rejected: return "\(filteredItems.count) rejected"
                case .pending:  return "\(filteredItems.count) pending"
                }
            }()
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
        }
    }
    
    // MARK: - Filtered Items
    // Returns the items based on selected filter and search text
    
    private var filteredItems: [PendingApprovalItem] {
        let isUsingAPI = !apiViewModel.escalatedApplications.isEmpty || !apiViewModel.allApplications.isEmpty
        let isPreview = isRunningInPreview()

        let allItems: [PendingApprovalItem] = (isUsingAPI || !isPreview)
            ? apiViewModel.allApplications.map { $0.toPendingApprovalItem() }
            : viewModel.pendingApprovalItems

        let escalatedItems: [PendingApprovalItem] = (isUsingAPI || !isPreview)
            ? apiViewModel.escalatedApplications.map { $0.toPendingApprovalItem() }
            : viewModel.escalatedApprovalItems

        let baseItems: [PendingApprovalItem]
        switch selectedFilter {
        case .all:
            // Show all non-draft applications the manager is involved with
            baseItems = allItems
        case .pending:
            // Escalated = awaiting manager decision
            baseItems = escalatedItems
        case .inReview:
            // Escalated = awaiting manager decision
            baseItems = escalatedItems
        case .approved:
            // Disbursed loans
            baseItems = allItems.filter { $0.status == "disbursed" || $0.status == "approved" }
        case .rejected:
            // Rejected or sent back to officer
            baseItems = allItems.filter { $0.status == "rejected" || $0.status == "under_review" }
        }

        if searchText.isEmpty { return baseItems }
        return baseItems.filter { item in
            item.borrowerName.localizedCaseInsensitiveContains(searchText) ||
            item.loanType.localizedCaseInsensitiveContains(searchText) ||
            item.applicationCode.localizedCaseInsensitiveContains(searchText)
        }
    }
    

    
    // MARK: - Sorted Items
    // Applies the selected sort order to the filtered items
    
    private var sortedItems: [PendingApprovalItem] {
        switch selectedSort {
        case .newest:
            return filteredItems.sorted { $0.requestedDate > $1.requestedDate }
        case .oldest:
            return filteredItems.sorted { $0.requestedDate < $1.requestedDate }
        case .amountHighest:
            return filteredItems.sorted { $0.requestedAmount > $1.requestedAmount }
        case .riskHighest:
            // Sort by risk level priority: Very High > High > Medium > Low
            return filteredItems.sorted { riskPriority($0.riskLevel) > riskPriority($1.riskLevel) }
        }
    }
    
    // Helper to assign a numeric priority to risk levels for sorting
    private func riskPriority(_ level: String) -> Int {
        switch level {
        case "Very High": return 4
        case "High":      return 3
        case "Medium":    return 2
        case "Low":       return 1
        default:          return 0
        }
    }
}

// MARK: - Filter Options
// The three filter tabs on the screen

enum ApprovalFilter {
    case all
    case pending
    case inReview
    case approved
    case rejected
}

// MARK: - Sort Options
// Available sort orders for the approval list

enum ApprovalSort {
    case newest        // Most recent first
    case oldest        // Oldest first
    case amountHighest // Highest amount first
    case riskHighest   // Highest risk first
    
    // Display label for the sort button
    var label: String {
        switch self {
        case .newest:        return "Newest"
        case .oldest:        return "Oldest"
        case .amountHighest: return "Amount"
        case .riskHighest:   return "Risk"
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        PendingApprovalsView(viewModel: ManagerViewModel.preview())
    }
}
