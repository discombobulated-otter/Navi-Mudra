import SwiftUI

// MARK: - Pending Approvals View
// Full-screen list of loan applications awaiting the manager's decision.
// Has filter tabs (All, Escalated, High Risk), sort option, and scrollable cards.

struct PendingApprovalsView: View {
    // The shared view model with all pending approval data
    var viewModel: ManagerViewModel
    
    // API view model for real server data
    @State var apiViewModel = ManagerApplicationAPIViewModel()
    @State private var hasLoadedOnce = false
    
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
    
    // Custom toolbar filter state
    @State private var filterRiskLevel = "All"
    @State private var filterLoanType = "All"
    @State private var filterAmountRange = "All"
    @State private var showingFilterSheet = false
    
    private var isFilterActive: Bool {
        filterRiskLevel != "All" || filterLoanType != "All" || filterAmountRange != "All"
    }
    
    var body: some View {
        VStack(spacing: 0) {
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
					ScrollView {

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
                .refreshable {
                    await apiViewModel.loadEscalatedApplications()
                    await apiViewModel.loadAllApplications()
                }
            }
        }
        .background(
            // Light lavender background to match the home screen
            Color(red: 0.95, green: 0.93, blue: 0.99)
                .ignoresSafeArea()
        )
        .navigationTitle("Applications")
        .toolbarTitleDisplayMode(.inlineLarge)
        .task {
            guard !hasLoadedOnce else { return }
            await apiViewModel.loadEscalatedApplications()
            await apiViewModel.loadAllApplications()
            hasLoadedOnce = true
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: { showingFilterSheet = true }) {
                    Image(systemName: isFilterActive ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                        .font(.title3)
                        .foregroundStyle(isFilterActive ? AppTheme.Colors.primary : .primary)
                }
            }
        }
        .sheet(isPresented: $showingFilterSheet) {
            ApplicationFilterSheet(
                filterRiskLevel: $filterRiskLevel,
                filterLoanType: $filterLoanType,
                filterAmountRange: $filterAmountRange
            )
            .presentationDetents([.medium, .large])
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

        var items = baseItems
        
        // Apply custom toolbar filters
        if filterRiskLevel != "All" {
            if filterRiskLevel == "High / Very High" {
                items = items.filter { $0.riskLevel == "High" || $0.riskLevel == "Very High" || $0.isHighRisk }
            } else {
                items = items.filter { $0.riskLevel.localizedCaseInsensitiveCompare(filterRiskLevel) == .orderedSame }
            }
        }
        if filterLoanType != "All" {
            items = items.filter { $0.loanType.localizedCaseInsensitiveContains(filterLoanType) }
        }
        if filterAmountRange != "All" {
            switch filterAmountRange {
            case "Under ₹5L":
                items = items.filter { $0.requestedAmount < 500000 }
            case "₹5L - ₹25L":
                items = items.filter { $0.requestedAmount >= 500000 && $0.requestedAmount <= 2500000 }
            case "Above ₹25L":
                items = items.filter { $0.requestedAmount > 2500000 }
            default:
                break
            }
        }

        if searchText.isEmpty { return items }
        return items.filter { item in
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

// MARK: - Application Filter Sheet
struct ApplicationFilterSheet: View {
    @Binding var filterRiskLevel: String
    @Binding var filterLoanType: String
    @Binding var filterAmountRange: String
    
    @Environment(\.dismiss) private var dismiss
    
    let riskLevels = ["All", "Low", "Medium", "High / Very High"]
    let loanTypes = ["All", "Home", "Personal", "Business", "Vehicle", "Education", "Gold"]
    let amountRanges = ["All", "Under ₹5L", "₹5L - ₹25L", "Above ₹25L"]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    
                    // SECTION 1: Risk Assessment
                    VStack(alignment: .leading, spacing: 12) {
                        FilterSectionHeader(title: "Risk Assessment", icon: "exclamationmark.shield")
                        
                        let riskColumns = [
                            GridItem(.flexible(), spacing: 10),
                            GridItem(.flexible(), spacing: 10)
                        ]
                        LazyVGrid(columns: riskColumns, spacing: 10) {
                            ForEach(riskLevels, id: \.self) { level in
                                FilterButton(
                                    title: level,
                                    isSelected: filterRiskLevel == level,
                                    selectedColor: riskColor(for: level)
                                ) {
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                        filterRiskLevel = level
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    
                    Divider()
                        .padding(.horizontal, 16)
                    
                    // SECTION 2: Loan Product Type
                    VStack(alignment: .leading, spacing: 12) {
                        FilterSectionHeader(title: "Loan Product Type", icon: "doc.text.fill")
                        
                        let columns = [
                            GridItem(.flexible(), spacing: 10),
                            GridItem(.flexible(), spacing: 10)
                        ]
                        
                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(loanTypes, id: \.self) { type in
                                FilterCardButton(
                                    title: type == "All" ? "All Types" : "\(type) Loan",
                                    icon: loanIcon(for: type),
                                    isSelected: filterLoanType == type
                                ) {
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                        filterLoanType = type
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    
                    Divider()
                        .padding(.horizontal, 16)
                    
                    // SECTION 3: Requested Amount Range
                    VStack(alignment: .leading, spacing: 12) {
                        FilterSectionHeader(title: "Requested Amount", icon: "indianrupeesign.circle")
                        
                        let amountColumns = [
                            GridItem(.flexible(), spacing: 10),
                            GridItem(.flexible(), spacing: 10)
                        ]
                        
                        LazyVGrid(columns: amountColumns, spacing: 10) {
                            ForEach(amountRanges, id: \.self) { range in
                                FilterButton(
                                    title: range,
                                    isSelected: filterAmountRange == range,
                                    selectedColor: AppTheme.Colors.primary
                                ) {
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                        filterAmountRange = range
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    
                }
                .padding(.vertical, 20)
            }
            .background(Color(red: 0.97, green: 0.96, blue: 0.99))
            .navigationTitle("Filter Applications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.body.bold())
                    .foregroundStyle(AppTheme.Colors.primary)
                }
                
                ToolbarItem(placement: .topBarLeading) {
                    Button("Reset") {
                        withAnimation {
                            filterRiskLevel = "All"
                            filterLoanType = "All"
                            filterAmountRange = "All"
                        }
                    }
                    .foregroundStyle(.secondary)
                }
            }
        }
    }
    
    private func riskColor(for level: String) -> Color {
        switch level {
        case "Low": return .green
        case "Medium": return .orange
        case "High / Very High": return .red
        default: return AppTheme.Colors.primary
        }
    }
    
    private func loanIcon(for type: String) -> String {
        switch type {
        case "Home": return "house.fill"
        case "Personal": return "person.fill"
        case "Business": return "briefcase.fill"
        case "Vehicle": return "car.fill"
        case "Education": return "book.fill"
        case "Gold": return "sparkles"
        default: return "square.grid.2x2.fill"
        }
    }
}

// MARK: - Filter Section Header
struct FilterSectionHeader: View {
    let title: String
    let icon: String
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.footnote.bold())
                .foregroundColor(AppTheme.Colors.primary)
            Text(title.uppercased())
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.secondary)
                .kerning(1.0)
        }
    }
}

// MARK: - Filter Button
struct FilterButton: View {
    let title: String
    let isSelected: Bool
    let selectedColor: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .medium)
                .foregroundColor(isSelected ? .white : .primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(isSelected ? selectedColor : Color(uiColor: .systemBackground))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(isSelected ? Color.clear : Color(.systemGray4), lineWidth: 0.5)
                )
                .shadow(color: isSelected ? selectedColor.opacity(0.25) : Color.clear, radius: 4, y: 2)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Filter Card Button
struct FilterCardButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.body)
                    .foregroundColor(isSelected ? .white : AppTheme.Colors.primary)
                Text(title)
                    .font(.subheadline)
                    .fontWeight(isSelected ? .semibold : .medium)
                    .foregroundColor(isSelected ? .white : .primary)
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? AppTheme.Colors.primary : Color(uiColor: .systemBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? Color.clear : Color(.systemGray4), lineWidth: 0.5)
            )
            .shadow(color: isSelected ? AppTheme.Colors.primary.opacity(0.25) : Color.clear, radius: 4, y: 2)
        }
        .buttonStyle(.plain)
    }
}

