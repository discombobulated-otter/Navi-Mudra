import SwiftUI

// MARK: - LO Applications List Screen
// Ported from the loan officer team's ApplicationsListScreen.swift.
// Full search, filter, and segmented control for all assigned applications.

struct LOApplicationsListScreen: View {
    var viewModel: LoanOfficerViewModel
    @State var apiViewModel = LOApplicationAPIViewModel()
    @State private var hasLoadedOnce = false

    @State private var searchText       = ""
    @State private var showFilterSheet  = false
    @State private var selectedStatuses = Set<String>()
    @State private var selectedLoanTypes = Set<String>()
    @State private var sortOrder: LOSortOrder? = nil
    @State private var selectedSegment  = 0  // 0: All, 1: Pending, 2: Escalated, 3: Approved, 4: Rejected, 5: Disbursed

    enum LOSortOrder: String, CaseIterable {
        case dateNewest = "Newest First"
        case dateOldest = "Oldest First"
        case amountHigh = "Amount: High → Low"
        case amountLow  = "Amount: Low → High"
    }

    var filteredApplications: [LOLoanApplication] {
        let isPreview = isRunningInPreview()
        let serverApps = apiViewModel.applications
        var results = (serverApps.isEmpty && isPreview) ? viewModel.applications : serverApps.map { $0.toDisplayModel() }

        switch selectedSegment {
        case 1: // Pending (submitted / under_review)
            let pendingIds = Set(serverApps.filter { $0.status == "submitted" || $0.status == "under_review" }.map { String($0.id.prefix(8)).uppercased() })
            results = results.filter { pendingIds.contains($0.id) }
        case 2: // Escalated
            let escalatedIds = Set(serverApps.filter { $0.status == "escalated" }.map { String($0.id.prefix(8)).uppercased() })
            results = results.filter { escalatedIds.contains($0.id) }
        case 3: // Approved / Disbursed
            let approvedIds = Set(serverApps.filter { $0.status == "approved" || $0.status == "disbursed" }.map { String($0.id.prefix(8)).uppercased() })
            results = results.filter { approvedIds.contains($0.id) }
        case 4: // Rejected
            let rejectedIds = Set(serverApps.filter { $0.status == "rejected" }.map { String($0.id.prefix(8)).uppercased() })
            results = results.filter { rejectedIds.contains($0.id) }
        default: // 0 = All
            break
        }

        if !searchText.isEmpty {
            let q = searchText.lowercased()
            results = results.filter {
                $0.borrower.name.lowercased().contains(q) ||
                $0.id.lowercased().contains(q)
            }
        }

        if !selectedStatuses.isEmpty {
            results = results.filter { selectedStatuses.contains($0.stage.rawValue) }
        }

        if !selectedLoanTypes.isEmpty {
            results = results.filter { selectedLoanTypes.contains($0.loanType.rawValue) }
        }

        switch sortOrder {
        case .dateNewest: results.sort { $0.submissionDate > $1.submissionDate }
        case .dateOldest: results.sort { $0.submissionDate < $1.submissionDate }
        case .amountHigh: results.sort { $0.amountValue > $1.amountValue }
        case .amountLow:  results.sort { $0.amountValue < $1.amountValue }
        case nil:         results.sort { $0.submissionDate > $1.submissionDate }
        }

        return results
    }

    var hasActiveFilters: Bool {
        !selectedStatuses.isEmpty || !selectedLoanTypes.isEmpty
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {

                // Search bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                    TextField("Search by name or ID", text: $searchText)
                        .font(AppTheme.Font.body)
                        
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                        }
                    }
                    
                    Button { showFilterSheet = true } label: {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "slider.horizontal.3")
                                .foregroundStyle(AppTheme.Colors.primary)
                            if hasActiveFilters {
                                Circle()
                                    .fill(AppTheme.Colors.danger)
                                    .frame(width: 8, height: 8)
                                    .offset(x: 4, y: -4)
                            }
                        }
                    }
                }
                .padding()
                .background(AppTheme.Colors.surface)
//                .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
                .clipShape(RoundedRectangle(cornerRadius: 50))
                .shadow(color: Color.black.opacity(0.01), radius: 4, x: 0, y: 2)

               
                // Segmented control
                Picker("Application Status", selection: $selectedSegment) {
                    Text("All").tag(0)
                    Text("Pending").tag(1)
                    Text("Escalated").tag(2)
                    Text("Approved").tag(3)
                    Text("Rejected").tag(4)
                }
                .pickerStyle(.segmented)

                // Filter chips
                if hasActiveFilters {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Array(selectedStatuses), id: \.self) { status in
                                LOFilterChip(label: status) { selectedStatuses.remove(status) }
                            }
                            ForEach(Array(selectedLoanTypes), id: \.self) { type in
                                LOFilterChip(label: type) { selectedLoanTypes.remove(type) }
                            }
                            Button {
                                selectedStatuses.removeAll()
                                selectedLoanTypes.removeAll()
                            } label: {
                                Text("Clear All")
                                    .font(AppTheme.Font.footnote.bold())
                                    .foregroundStyle(AppTheme.Colors.danger)
                            }
                        }
                    }
                }

                Text("\(filteredApplications.count) applications found")
                    .font(AppTheme.Font.subhead.bold())
                    .foregroundStyle(AppTheme.Colors.textSecondary)

                if filteredApplications.isEmpty {
                    LOEmptyStateView(
                        icon: "doc.text.magnifyingglass",
                        title: "No Results",
                        subtitle: "No applications match your search or filters."
                    )
                } else {
                    VStack(spacing: 14) {
                        ForEach(filteredApplications) { application in
                            NavigationLink {
                                LOApplicationDetailScreen(
                                    viewModel: viewModel,
                                    application: application,
                                    apiViewModel: apiViewModel,
                                    serverApplicationId: apiViewModel.applications.first(where: { $0.id.prefix(8).uppercased() == application.id })?.id
                                )
                            } label: {
                                LOApplicationCard(application: application)
                            }
                        }
                    }
                }
            }
            .padding()
            
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .navigationTitle("Applications")
        .toolbarTitleDisplayMode(.inlineLarge)
        .sheet(isPresented: $showFilterSheet) {
            LOFilterSheetView(
                selectedStatuses: $selectedStatuses,
                selectedLoanTypes: $selectedLoanTypes,
                sortOrder: $sortOrder
            )
        }
        .task {
            guard !hasLoadedOnce else { return }
            await apiViewModel.loadApplications()
            hasLoadedOnce = true
        }
        .refreshable {
            await apiViewModel.loadApplications()
        }
    }
}

// MARK: - LO Filter Sheet

//struct LOFilterSheetView: View {
//    @Binding var selectedStatuses:  Set<String>
//    @Binding var selectedLoanTypes: Set<String>
//    @Binding var sortOrder: LOApplicationsListScreen.LOSortOrder?
//    @Environment(\.dismiss) private var dismiss
//
//    var body: some View {
//        NavigationStack {
//            Form {
//                Section("Status") {
//                    ForEach(ApplicationStage.allCases) { stage in
//                        Toggle(stage.rawValue, isOn: Binding(
//                            get: { selectedStatuses.contains(stage.rawValue) },
//                            set: { on in
//                                if on { selectedStatuses.insert(stage.rawValue) }
//                                else  { selectedStatuses.remove(stage.rawValue) }
//                            }
//                        ))
//                        .tint(AppTheme.Colors.primary)
//                    }
//                }
//                Section("Loan Type") {
//                    ForEach(LOLoanType.allCases) { type in
//                        Toggle(type.rawValue, isOn: Binding(
//                            get: { selectedLoanTypes.contains(type.rawValue) },
//                            set: { on in
//                                if on { selectedLoanTypes.insert(type.rawValue) }
//                                else  { selectedLoanTypes.remove(type.rawValue) }
//                            }
//                        ))
//                        .tint(AppTheme.Colors.primary)
//                    }
//                }
//                Section("Sort") {
//                    ForEach(LOApplicationsListScreen.LOSortOrder.allCases, id: \.self) { order in
//                        Button {
//                            sortOrder = (sortOrder == order) ? nil : order
//                        } label: {
//                            HStack {
//                                Text(order.rawValue)
//                                    .foregroundStyle(AppTheme.Colors.textPrimary)
//                                Spacer()
//                                if sortOrder == order {
//                                    Image(systemName: "checkmark")
//                                        .foregroundStyle(AppTheme.Colors.primary)
//                                }
//                            }
//                        }
//                    }
//                }
//            }
//            .navigationTitle("Filter")
//            .navigationBarTitleDisplayMode(.inline)
//            .toolbar {
//                ToolbarItem(placement: .confirmationAction) {
//                    Button(action:{ dismiss() })
//                        {
//                            Image(systemName: "xmark")
//                                .font(.system(size: 15, weight: .bold))
//                                .foregroundStyle(AppTheme.Colors.textSecondary)
//                                .padding(8)
//                                .background(Color.black.opacity(0.04))
//                                .clipShape(Circle())
//                        }
//                        .buttonStyle(.plain)
//                    
//                }
//            }
//        }
//    }
//}


// MARK: - LO Filter Sheet

struct LOFilterSheetView: View {

    @Binding var selectedStatuses: Set<String>
    @Binding var selectedLoanTypes: Set<String>
    @Binding var sortOrder: LOApplicationsListScreen.LOSortOrder?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {

                        // STATUS FILTER SECTION
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .center) {
                                Text("Application Status")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(AppTheme.Colors.textPrimary)

                                Spacer()

                                if !selectedStatuses.isEmpty {

                                    Button(action: {
                                        selectedStatuses.removeAll()
                                    }) {

                                        Text("Clear All")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.red)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            // ACTIVE STATUS CHIPS
                            if !selectedStatuses.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 6) {

                                        ForEach(Array(selectedStatuses).sorted(), id: \.self) { status in

                                            HStack(spacing: 4) {

                                                Text(status)
                                                    .font(.system(size: 11, weight: .bold))
                                                    .foregroundStyle(AppTheme.Colors.primary)

                                                Button(action: {
                                                    selectedStatuses.remove(status)
                                                }) {

                                                    Image(systemName: "xmark")
                                                        .font(.system(size: 9, weight: .black))
                                                        .foregroundStyle(
                                                            AppTheme.Colors.primary.opacity(0.6)
                                                        )
                                                }
                                                .buttonStyle(.plain)
                                            }
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(
                                                AppTheme.Colors.primary.opacity(0.08)
                                            )
                                            .clipShape(Capsule())
                                        }
                                    }
                                }
                                .padding(.top, -2)
                                .padding(.bottom, 2)
                            }

                            LazyVGrid(
                                columns: [
                                    GridItem(.flexible(), spacing: 12),
                                    GridItem(.flexible(), spacing: 12)
                                ],
                                spacing: 12
                            ) {

                                ForEach(ApplicationStage.allCases, id: \.self) { stage in

                                    filterChip(
                                        label: stage.rawValue,
                                        isSelected: selectedStatuses.contains(stage.rawValue)
                                    ) {

                                        toggleSet(
                                            &selectedStatuses,
                                            stage.rawValue
                                        )
                                    }
                                }
                            }
                        }

                        // LOAN TYPE FILTER SECTION
                        VStack(alignment: .leading, spacing: 10) {

                            HStack(alignment: .center) {

                                Text("Loan Type")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(AppTheme.Colors.textPrimary)

                                Spacer()

                                if !selectedLoanTypes.isEmpty {

                                    Button(action: {
                                        selectedLoanTypes.removeAll()
                                    }) {

                                        Text("Clear All")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.red)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            // ACTIVE LOAN TYPE CHIPS
                            if !selectedLoanTypes.isEmpty {

                                ScrollView(.horizontal, showsIndicators: false) {

                                    HStack(spacing: 6) {

                                        ForEach(Array(selectedLoanTypes).sorted(), id: \.self) { type in

                                            HStack(spacing: 4) {

                                                Text(type)
                                                    .font(.system(size: 11, weight: .bold))
                                                    .foregroundStyle(AppTheme.Colors.primary)

                                                Button(action: {
                                                    selectedLoanTypes.remove(type)
                                                }) {

                                                    Image(systemName: "xmark")
                                                        .font(.system(size: 9, weight: .black))
                                                        .foregroundStyle(
                                                            AppTheme.Colors.primary.opacity(0.6)
                                                        )
                                                }
                                                .buttonStyle(.plain)
                                            }
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(
                                                AppTheme.Colors.primary.opacity(0.08)
                                            )
                                            .clipShape(Capsule())
                                        }
                                    }
                                }
                                .padding(.top, -2)
                                .padding(.bottom, 2)
                            }

                            LazyVGrid(
                                columns: [
                                    GridItem(.flexible(), spacing: 12),
                                    GridItem(.flexible(), spacing: 12)
                                ],
                                spacing: 12
                            ) {

                                // FIXED HERE
                                ForEach(LOLoanType.allCases, id: \.self) { type in

                                    filterChip(
                                        label: type.rawValue,
                                        isSelected: selectedLoanTypes.contains(type.rawValue)
                                    ) {

                                        toggleSet(
                                            &selectedLoanTypes,
                                            type.rawValue
                                        )
                                    }
                                }
                            }
                        }

                        // SORT ORDER SECTION
                        VStack(alignment: .leading, spacing: 10) {

                            HStack(alignment: .center) {

                                Text("Sort By")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(AppTheme.Colors.textPrimary)

                                Spacer()

                                if sortOrder != nil {

                                    Button(action: {
                                        sortOrder = nil
                                    }) {

                                        Text("Clear")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.red)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            // ACTIVE SORT CHIP
                            if let sort = sortOrder {
                                HStack(spacing: 4) {
                                    Text(sort.rawValue)
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(AppTheme.Colors.primary)

                                    Button(action: {
                                        sortOrder = nil
                                    }) {

                                        Image(systemName: "xmark")
                                            .font(.system(size: 9, weight: .black))
                                            .foregroundStyle(
                                                AppTheme.Colors.primary.opacity(0.6)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    AppTheme.Colors.primary.opacity(0.08)
                                )
                                .clipShape(Capsule())
                                .padding(.top, -2)
                                .padding(.bottom, 2)
                            }

                            LazyVGrid(
                                columns: [
                                    GridItem(.flexible(), spacing: 12),
                                    GridItem(.flexible(), spacing: 12)
                                ],
                                spacing: 12
                            ) {

                                // FIXED HERE
                                ForEach(
                                    LOApplicationsListScreen.LOSortOrder.allCases,
                                    id: \.self
                                ) { order in

                                    filterChip(
                                        label: order.rawValue,
                                        isSelected: sortOrder == order
                                    ) {

                                        if sortOrder == order {
                                            sortOrder = nil
                                        } else {
                                            sortOrder = order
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

                            selectedStatuses.removeAll()
                            selectedLoanTypes.removeAll()
                            sortOrder = nil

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

//            .toolbar {
//                ToolbarItem(placement: .cancellationAction) {
//                    Button(action: {
//                        dismiss()
//                    }) {
//                        Image(systemName: "xmark")
//                            .font(.system(size: 15, weight: .bold))
//                            .foregroundStyle(AppTheme.Colors.textSecondary)
//                            .padding(8)
//                            .background(Color.black.opacity(0.04))
//                            .clipShape(Circle())
//                    }
//                    .buttonStyle(.plain)
//                }
//
//                ToolbarItem(placement: .confirmationAction) {
//
//                    Button(action: {
//                        dismiss()
//                    }) {
//
//                        Image(systemName: "arrow.up")
//                            .font(.system(size: 15, weight: .bold))
//                            .foregroundStyle(.white)
//                            .padding(8)
//                            .background(.blue)
//                            .clipShape(Circle())
//                    }
//                    .buttonStyle(.plain)
//                }
//            }
            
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
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "checkmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(8)
//                            .background(.blue)
                            .background(AppTheme.Colors.primary)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    func filterChip(
        label: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {

        Button(action: action) {

            HStack(spacing: 6) {

                Text(label)
                    .font(
                        .system(
                            size: 13,
                            weight: isSelected ? .bold : .semibold
                        )
                    )
                    .foregroundStyle(
                        isSelected
                        ? .white
                        : AppTheme.Colors.textSecondary
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .padding(.horizontal, 10)
            .background(
                Group {

                    if isSelected {
                        AppTheme.Colors.primary
                    } else {
                        AppTheme.Colors.surface
                    }
                }
            )
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(
                        isSelected
                        ? AppTheme.Colors.primary
                        : Color.black.opacity(0.03),
                        lineWidth: 1
                    )
            )
            .shadow(
                color: Color.black.opacity(
                    isSelected ? 0.08 : 0.015
                ),
                radius: 3,
                x: 0,
                y: 1.5
            )
            .animation(.none, value: isSelected)
        }
        .buttonStyle(.plain)
    }

    func toggleSet(
        _ set: inout Set<String>,
        _ value: String
    ) {

        if set.contains(value) {
            set.remove(value)
        } else {
            set.insert(value)
        }
    }
}

#Preview {
    NavigationStack { LOApplicationsListScreen(viewModel: LoanOfficerViewModel(officer: BankEmployee(
        userId: UUID(),
        employeeCode: "LO-001",
        firstName: "Neha",
        lastName: "Sharma",
        email: "neha.sharma@bank.com",
        phoneNumber: "+91 98765 43210",
        branchName: "Mumbai HQ",
        branchId: "BR001",
        region: "West",
        role: .officer
    ), dataStore: BankDataStore())) }
}
