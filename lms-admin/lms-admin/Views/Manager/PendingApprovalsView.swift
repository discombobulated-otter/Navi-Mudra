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
                    
                    // MARK: - Filter Tabs
                    filterTabs
                    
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
    // Shows "X awaiting your decision" and sort dropdown
    
    private var statusBar: some View {
        HStack {
            Text("\(filteredItems.count) awaiting your decision")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Spacer()
            
            // Sort dropdown button
            Menu {
                // Sort by newest first
                Button(action: { selectedSort = .newest }) {
                    Label("Newest", systemImage: selectedSort == .newest ? "checkmark" : "")
                }
                
                // Sort by oldest first
                Button(action: { selectedSort = .oldest }) {
                    Label("Oldest", systemImage: selectedSort == .oldest ? "checkmark" : "")
                }
                
                // Sort by highest amount first
                Button(action: { selectedSort = .amountHighest }) {
                    Label("Amount: High to Low", systemImage: selectedSort == .amountHighest ? "checkmark" : "")
                }
                
                // Sort by risk level (high risk first)
                Button(action: { selectedSort = .riskHighest }) {
                    Label("Risk: High to Low", systemImage: selectedSort == .riskHighest ? "checkmark" : "")
                }
            } label: {
                HStack(spacing: 4) {
                    Text("Sort: \(selectedSort.label)")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                    
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.primary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(Color(uiColor: .systemGray6))
                )
            }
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
        case .escalated:
            baseItems = (isUsingAPI || !isPreview) ? apiViewModel.escalatedApplications.map { $0.toPendingApprovalItem() }.filter { $0.isEscalated } : viewModel.escalatedApprovalItems
        case .highRisk:
            baseItems = (isUsingAPI || !isPreview) ? apiViewModel.escalatedApplications.map { $0.toPendingApprovalItem() }.filter { $0.isHighRisk } : viewModel.highRiskApprovalItems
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
    
    // MARK: - Filter Tabs View
    
    private var filterTabs: some View {
        let isUsingAPI = !apiViewModel.escalatedApplications.isEmpty
        let isPreview = isRunningInPreview()
        
        let allCount = (isUsingAPI || !isPreview) 
            ? apiViewModel.escalatedApplications.count 
            : viewModel.pendingApprovalItems.count
            
        let escalatedCount = (isUsingAPI || !isPreview) 
            ? apiViewModel.escalatedApplications.map { $0.toPendingApprovalItem() }.filter { $0.isEscalated }.count 
            : viewModel.escalatedApprovalItems.count
            
        let highRiskCount = (isUsingAPI || !isPreview) 
            ? apiViewModel.escalatedApplications.map { $0.toPendingApprovalItem() }.filter { $0.isHighRisk }.count 
            : viewModel.highRiskApprovalItems.count
            
        return HStack(spacing: 8) {
            filterTabButton(title: "All", filter: .all, count: allCount)
            filterTabButton(title: "Escalated", filter: .escalated, count: escalatedCount)
            filterTabButton(title: "High Risk", filter: .highRisk, count: highRiskCount)
        }
        .padding(4)
        .background(Color(uiColor: .systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    private func filterTabButton(title: String, filter: ApprovalFilter, count: Int) -> some View {
        let isSelected = selectedFilter == filter
        return Button(action: {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                selectedFilter = filter
            }
        }) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(isSelected ? .bold : .medium)
                
                Text("\(count)")
                    .font(.caption2)
                    .fontWeight(.bold)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(isSelected ? Color(red: 0.48, green: 0.18, blue: 0.95) : Color(uiColor: .systemGray4))
                    .foregroundStyle(isSelected ? .white : .secondary)
                    .clipShape(Capsule())
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color(uiColor: .systemBackground) : Color.clear)
                    .shadow(color: isSelected ? .black.opacity(0.06) : .clear, radius: 4, y: 1)
            )
            .foregroundStyle(isSelected ? Color(red: 0.48, green: 0.18, blue: 0.95) : .secondary)
        }
        .buttonStyle(.plain)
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
    case all        // Show all pending approvals
    case escalated  // Show only escalated by officer
    case highRisk   // Show only high/very-high risk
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
