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
                    
                    // MARK: - Status Bar (count + sort)
                    statusBar
                    
                    // MARK: - Approval Cards List
                    ForEach(sortedItems) { item in
                        let isPreview = isRunningInPreview()
                        let detailItem = apiViewModel.escalatedApplications.first(where: { UUID(uuidString: $0.id) == item.id })?.toLoanDetailItem() ?? (isPreview ? viewModel.buildLoanDetail(for: item.id) : nil)
                        if let detailItem = detailItem {
                            NavigationLink(destination: LoanDetailView(
                                detail: detailItem,
                                onApprove: { viewModel.processApplication(id: item.id) },
                                onReject: { viewModel.processApplication(id: item.id) },
                                onSendBack: { viewModel.processApplication(id: item.id) },
                                apiViewModel: apiViewModel,
                                serverApplicationId: apiViewModel.escalatedApplications.first(where: { UUID(uuidString: $0.id) == item.id })?.id
                            )) {
                                ApprovalCardView(
                                    item: item,
                                    onApprove: {
                                        viewModel.processApplication(id: item.id)
                                    },
                                    onReject: {
                                        viewModel.processApplication(id: item.id)
                                    },
                                    onSendBack: {
                                        viewModel.processApplication(id: item.id)
                                    }
                                )
                            }
                            .buttonStyle(.plain) // Prevent the card from looking like a default button
                        } else {
                            // Fallback if data is somehow missing
                            ApprovalCardView(
                                item: item,
                                onApprove: {}, onReject: {}, onSendBack: {}
                            )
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
        }
    }
    

    // MARK: - Search Bar
    
    private var searchBar: some View {
        HStack(spacing: 12) {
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
            
            // Filter Menu
            Menu {
                Button(action: { selectedFilter = .all }) {
                    Label("All", systemImage: selectedFilter == .all ? "checkmark" : "")
                }
                Button(action: { selectedFilter = .pending }) {
                    Label("Pending", systemImage: selectedFilter == .pending ? "checkmark" : "")
                }
                Button(action: { selectedFilter = .inReview }) {
                    Label("In Review", systemImage: selectedFilter == .inReview ? "checkmark" : "")
                }
                Button(action: { selectedFilter = .approved }) {
                    Label("Approved", systemImage: selectedFilter == .approved ? "checkmark" : "")
                }
                Button(action: { selectedFilter = .rejected }) {
                    Label("Rejected", systemImage: selectedFilter == .rejected ? "checkmark" : "")
                }
            } label: {
                Image(systemName: "line.3.horizontal.decrease.circle")
                    .font(.title2)
                    .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
            }
        }
    }
    
    // MARK: - Status Bar
    // Shows "X awaiting your decision" and sort dropdown
    
    private var statusBar: some View {
        HStack {
            Text("\(filteredItems.count) awaiting your decision")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Spacer()
        }
    }
    
    // MARK: - Filtered Items
    // Returns the items based on selected filter and search text
    
    private var filteredItems: [PendingApprovalItem] {
        let isUsingAPI = !apiViewModel.escalatedApplications.isEmpty
        let isPreview = isRunningInPreview()
        let baseItems: [PendingApprovalItem]
        switch selectedFilter {
        case .all:
            baseItems = (isUsingAPI || !isPreview) ? apiViewModel.escalatedApplications.map { $0.toPendingApprovalItem() } : viewModel.pendingApprovalItems
        case .pending:
            baseItems = (isUsingAPI || !isPreview) ? apiViewModel.escalatedApplications.map { $0.toPendingApprovalItem() }.filter { $0.status == "submitted" || $0.status == "pending" } : viewModel.pendingApprovalItems.filter { $0.status == "submitted" || $0.status == "pending" }
        case .inReview:
            baseItems = (isUsingAPI || !isPreview) ? apiViewModel.escalatedApplications.map { $0.toPendingApprovalItem() }.filter { $0.status == "under_review" || $0.status == "escalated" } : viewModel.pendingApprovalItems.filter { $0.status == "under_review" || $0.status == "escalated" }
        case .approved:
            baseItems = (isUsingAPI || !isPreview) ? apiViewModel.escalatedApplications.map { $0.toPendingApprovalItem() }.filter { $0.status == "approved" || $0.status == "disbursed" } : viewModel.pendingApprovalItems.filter { $0.status == "approved" || $0.status == "disbursed" }
        case .rejected:
            baseItems = (isUsingAPI || !isPreview) ? apiViewModel.escalatedApplications.map { $0.toPendingApprovalItem() }.filter { $0.status == "rejected" } : viewModel.pendingApprovalItems.filter { $0.status == "rejected" }
        }
        
        if searchText.isEmpty {
            return baseItems
        } else {
            return baseItems.filter { item in
                item.borrowerName.localizedCaseInsensitiveContains(searchText) ||
                item.loanType.localizedCaseInsensitiveContains(searchText) ||
                item.applicationCode.localizedCaseInsensitiveContains(searchText)
            }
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
