import SwiftUI

// MARK: - LO Applications List Screen
// Ported from the loan officer team's ApplicationsListScreen.swift.
// Full search, filter, and segmented control for all assigned applications.

struct LOApplicationsListScreen: View {
    var viewModel: LoanOfficerViewModel

    @State private var searchText       = ""
    @State private var showFilterSheet  = false
    @State private var selectedStatuses = Set<String>()
    @State private var selectedLoanTypes = Set<String>()
    @State private var sortOrder: LOSortOrder? = nil
    @State private var selectedSegment  = 0  // 0: Total, 1: Approved, 2: Rejected

    enum LOSortOrder: String, CaseIterable {
        case dateNewest = "Newest First"
        case dateOldest = "Oldest First"
        case amountHigh = "Amount: High → Low"
        case amountLow  = "Amount: Low → High"
    }

    var filteredApplications: [LOLoanApplication] {
        var results = viewModel.applications

        if selectedSegment == 1 {
            results = results.filter { $0.stage == .approved }
        } else if selectedSegment == 2 {
            results = results.filter { $0.stage == .rejected }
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
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    TextField("Search by name or ID", text: $searchText)
                        .font(AppTheme.Font.body)
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(AppTheme.Colors.textSecondary)
                        }
                    }
                    Button { showFilterSheet = true } label: {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "slider.horizontal.3")
                                .foregroundColor(AppTheme.Colors.primary)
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
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))

                // Segmented control
                Picker("Application Status", selection: $selectedSegment) {
                    Text("Total").tag(0)
                    Text("Approved").tag(1)
                    Text("Rejected").tag(2)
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
                                    .foregroundColor(AppTheme.Colors.danger)
                            }
                        }
                    }
                }

                Text("\(filteredApplications.count) applications found")
                    .font(AppTheme.Font.subhead.bold())
                    .foregroundColor(AppTheme.Colors.textSecondary)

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
                                LOApplicationDetailScreen(viewModel: viewModel, application: application)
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
        .withTopBarActions(officer: viewModel.officer)
        .sheet(isPresented: $showFilterSheet) {
            LOFilterSheetView(
                selectedStatuses: $selectedStatuses,
                selectedLoanTypes: $selectedLoanTypes,
                sortOrder: $sortOrder
            )
        }
    }
}

// MARK: - LO Filter Sheet

struct LOFilterSheetView: View {
    @Binding var selectedStatuses:  Set<String>
    @Binding var selectedLoanTypes: Set<String>
    @Binding var sortOrder: LOApplicationsListScreen.LOSortOrder?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Status") {
                    ForEach(ApplicationStage.allCases) { stage in
                        Toggle(stage.rawValue, isOn: Binding(
                            get: { selectedStatuses.contains(stage.rawValue) },
                            set: { on in
                                if on { selectedStatuses.insert(stage.rawValue) }
                                else  { selectedStatuses.remove(stage.rawValue) }
                            }
                        ))
                        .tint(AppTheme.Colors.primary)
                    }
                }
                Section("Loan Type") {
                    ForEach(LOLoanType.allCases) { type in
                        Toggle(type.rawValue, isOn: Binding(
                            get: { selectedLoanTypes.contains(type.rawValue) },
                            set: { on in
                                if on { selectedLoanTypes.insert(type.rawValue) }
                                else  { selectedLoanTypes.remove(type.rawValue) }
                            }
                        ))
                        .tint(AppTheme.Colors.primary)
                    }
                }
                Section("Sort") {
                    ForEach(LOApplicationsListScreen.LOSortOrder.allCases, id: \.self) { order in
                        Button {
                            sortOrder = (sortOrder == order) ? nil : order
                        } label: {
                            HStack {
                                Text(order.rawValue)
                                    .foregroundColor(AppTheme.Colors.textPrimary)
                                Spacer()
                                if sortOrder == order {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(AppTheme.Colors.primary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Filter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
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
