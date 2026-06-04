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
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {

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
            .padding(.horizontal, 16)
            .padding(.bottom, 30)
        }
        .refreshable {
            await apiViewModel.loadEscalatedApplications()
            await apiViewModel.loadAllApplications()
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
        .sheet(isPresented: $showingFilterSheet) {
            ApplicationFilterSheet(
                filterRiskLevel: $filterRiskLevel,
                filterLoanType: $filterLoanType,
                filterAmountRange: $filterAmountRange
            )
        }
    }
    

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .accessibilityHidden(true)

            TextField("Search borrower or loan...", text: $searchText)
                .font(AppTheme.Font.body)

            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                }
                .accessibilityLabel("Clear search")
            }

            Button { showingFilterSheet = true } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "slider.horizontal.3")
                        .foregroundStyle(AppTheme.Colors.primary)
                    if isFilterActive {
                        Circle()
                            .fill(AppTheme.Colors.danger)
                            .frame(width: 8, height: 8)
                            .offset(x: 4, y: -4)
                    }
                }
            }
            .accessibilityLabel("Filter")
        }
        .padding()
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 50))
        .shadow(color: Color.black.opacity(0.01), radius: 4, x: 0, y: 2)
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
    
    let riskLevels = ["Low", "Medium", "High / Very High"]
    let loanTypes = ["Home", "Personal", "Business", "Vehicle", "Education", "Gold"]
    let amountRanges = ["Under ₹5L", "₹5L - ₹25L", "Above ₹25L"]
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        
                        // SECTION 1: Risk Assessment
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .center) {
                                Text("Risk Assessment")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(AppTheme.Colors.textPrimary)
                                
                                Spacer()
                                
                                if filterRiskLevel != "All" {
                                    Button(action: {
                                        filterRiskLevel = "All"
                                    }) {
                                        Text("Clear")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.red)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            
                            // ACTIVE RISK CHIPS
                            if filterRiskLevel != "All" {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 6) {
                                        HStack(spacing: 4) {
                                            Text(filterRiskLevel)
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundStyle(AppTheme.Colors.primary)
                                            Button(action: {
                                                filterRiskLevel = "All"
                                            }) {
                                                Image(systemName: "xmark")
                                                    .font(.system(size: 9, weight: .black))
                                                    .foregroundStyle(
                                                        AppTheme.Colors.primary.opacity(0.6)
                                                    )
                                            }
                                            .buttonStyle(.plain)
                                            .accessibilityLabel("Remove filter")
                                        }
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(
                                            AppTheme.Colors.primary.opacity(0.08)
                                        )
                                        .clipShape(Capsule())
                                    }
                                }
                                .padding(.top, -2)
                                .padding(.bottom, 2)
                            }
                            
                            let riskColumns = [
                                GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12)
                            ]
                            LazyVGrid(columns: riskColumns, spacing: 12) {
                                ForEach(riskLevels, id: \.self) { level in
                                    FilterButton(
                                        title: level,
                                        isSelected: filterRiskLevel == level,
                                        selectedColor: AppTheme.Colors.primary
                                    ) {
                                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                            if filterRiskLevel == level {
                                                filterRiskLevel = "All"
                                            } else {
                                                filterRiskLevel = level
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        
                        Divider()
                        
                        // SECTION 2: Loan Type
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .center) {
                                Text("Loan Type")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(AppTheme.Colors.textPrimary)
                                
                                Spacer()
                                
                                if filterLoanType != "All" {
                                    Button(action: {
                                        filterLoanType = "All"
                                    }) {
                                        Text("Clear")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.red)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            
                            // ACTIVE LOAN TYPE CHIPS
                            if filterLoanType != "All" {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 6) {
                                        HStack(spacing: 4) {
                                            Text("\(filterLoanType) Loan")
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundStyle(AppTheme.Colors.primary)
                                            Button(action: {
                                                filterLoanType = "All"
                                            }) {
                                                Image(systemName: "xmark")
                                                    .font(.system(size: 9, weight: .black))
                                                    .foregroundStyle(
                                                        AppTheme.Colors.primary.opacity(0.6)
                                                    )
                                            }
                                            .buttonStyle(.plain)
                                            .accessibilityLabel("Remove filter")
                                        }
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(
                                            AppTheme.Colors.primary.opacity(0.08)
                                        )
                                        .clipShape(Capsule())
                                    }
                                }
                                .padding(.top, -2)
                                .padding(.bottom, 2)
                            }
                            
                            let columns = [
                                GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12)
                            ]
                            
                            LazyVGrid(columns: columns, spacing: 12) {
                                ForEach(loanTypes, id: \.self) { type in
                                    FilterButton(
                                        title: "\(type) Loan",
                                        isSelected: filterLoanType == type,
                                        selectedColor: AppTheme.Colors.primary
                                    ) {
                                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                            if filterLoanType == type {
                                                filterLoanType = "All"
                                            } else {
                                                filterLoanType = type
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        
                        Divider()
                        
                        // SECTION 3: Requested Amount Range
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .center) {
                                Text("Requested Amount")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(AppTheme.Colors.textPrimary)
                                
                                Spacer()
                                
                                if filterAmountRange != "All" {
                                    Button(action: {
                                        filterAmountRange = "All"
                                    }) {
                                        Text("Clear")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.red)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            
                            // ACTIVE AMOUNT CHIPS
                            if filterAmountRange != "All" {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 6) {
                                        HStack(spacing: 4) {
                                            Text(filterAmountRange)
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundStyle(AppTheme.Colors.primary)
                                            Button(action: {
                                                filterAmountRange = "All"
                                            }) {
                                                Image(systemName: "xmark")
                                                    .font(.system(size: 9, weight: .black))
                                                    .foregroundStyle(
                                                        AppTheme.Colors.primary.opacity(0.6)
                                                    )
                                            }
                                            .buttonStyle(.plain)
                                            .accessibilityLabel("Remove filter")
                                        }
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(
                                            AppTheme.Colors.primary.opacity(0.08)
                                        )
                                        .clipShape(Capsule())
                                    }
                                }
                                .padding(.top, -2)
                                .padding(.bottom, 2)
                            }
                            
                            let amountColumns = [
                                GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12)
                            ]
                            
                            LazyVGrid(columns: amountColumns, spacing: 12) {
                                ForEach(amountRanges, id: \.self) { range in
                                    FilterButton(
                                        title: range,
                                        isSelected: filterAmountRange == range,
                                        selectedColor: AppTheme.Colors.primary
                                    ) {
                                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                            if filterAmountRange == range {
                                                filterAmountRange = "All"
                                            } else {
                                                filterAmountRange = range
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                }
                
                // BOTTOM BUTTONS
                VStack(spacing: 0) {
                    HStack(spacing: 12) {
                        Button(action: {
                            withAnimation {
                                filterRiskLevel = "All"
                                filterLoanType = "All"
                                filterAmountRange = "All"
                            }
                        }) {
                            Text("Clear All")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(AppTheme.Colors.primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(
                                    AppTheme.Colors.primary.opacity(0.08)
                                )
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        
                        Button(action: {
                            dismiss()
                        }) {
                            Text("Apply Filters")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(AppTheme.Colors.primary)
                                .clipShape(Capsule())
                                .shadow(
                                    color: AppTheme.Colors.primary.opacity(0.18),
                                    radius: 8,
                                    x: 0,
                                    y: 4
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle("Filter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            .padding(8)
                            .background(Color.black.opacity(0.04))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close")
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "checkmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(8)
                            .background(AppTheme.Colors.primary)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Apply")
                }
            }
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
                .font(.system(size: 13, weight: isSelected ? .bold : .semibold))
                .foregroundStyle(isSelected ? .white : AppTheme.Colors.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .padding(.horizontal, 10)
                .background(
                    isSelected ? selectedColor : AppTheme.Colors.surface
                )
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .stroke(
                            isSelected ? selectedColor : Color.black.opacity(0.03),
                            lineWidth: 1
                        )
                )
                .shadow(
                    color: Color.black.opacity(isSelected ? 0.08 : 0.015),
                    radius: 3,
                    x: 0,
                    y: 1.5
                )
                .animation(.none, value: isSelected)
        }
        .buttonStyle(.plain)
    }
}



