import SwiftUI

// MARK: - Pending Approvals View
// Full-screen list of loan applications awaiting the manager's decision.
// Has filter tabs (All, Escalated, High Risk), sort option, and scrollable cards.

struct PendingApprovalsView: View {
    
    // The shared view model with all pending approval data
    @State var viewModel: ManagerViewModel
    
    // The search text for filtering by borrower name
    @State private var searchText = ""
    
    // The selected status tab
    @State private var selectedTab: ApplicationStatusTab = .pending
    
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
                        
                    // MARK: - Segmented Tab
                    Picker("Status", selection: $selectedTab) {
                        ForEach(ApplicationStatusTab.allCases, id: \.self) { tab in
                            Text(tab.rawValue).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    // MARK: - Status Bar (count + sort)
                    statusBar
                    
                    // MARK: - Approval Cards List
                    ForEach(sortedItems) { item in
                        if let detailItem = viewModel.buildLoanDetail(for: item.id) {
                            NavigationLink(destination: LoanDetailView(
                                detail: detailItem,
                                onApprove: { viewModel.processApplication(id: item.id, newStatus: "approved") },
                                onReject: { viewModel.processApplication(id: item.id, newStatus: "rejected") },
                                onSendBack: { viewModel.processApplication(id: item.id, newStatus: "under_review") }
                            )) {
                                ApprovalCardView(
                                    item: item,
                                    showActions: selectedTab == .pending,
                                    onApprove: {
                                        viewModel.processApplication(id: item.id, newStatus: "approved")
                                    },
                                    onReject: {
                                        viewModel.processApplication(id: item.id, newStatus: "rejected")
                                    },
                                    onSendBack: {
                                        viewModel.processApplication(id: item.id, newStatus: "under_review")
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
    
    // MARK: - Base Items
    // Returns items based on the selected tab
    private var baseItems: [PendingApprovalItem] {
        switch selectedTab {
        case .pending:
            return viewModel.approvalItems(for: "under_review")
        case .approved:
            return viewModel.approvalItems(for: "approved")
        case .rejected:
            return viewModel.approvalItems(for: "rejected")
        }
    }
    
    // MARK: - Filtered Items
    // Returns the items based on search text
    
    private var filteredItems: [PendingApprovalItem] {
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
    case all        // Show all pending approvals
    case escalated  // Show only escalated by officer
    case highRisk   // Show only high/very-high risk
}

enum ApplicationStatusTab: String, CaseIterable {
    case pending = "Pending"
    case approved = "Approved"
    case rejected = "Rejected"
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
