//
//  AdminTabView.swift
//  lms-admin
//
//  Root 4-tab navigation for the System Administrator.
//

import SwiftUI

struct AdminTabView: View {
    var dataStore: BankDataStore
    @State private var viewModel: AdminViewModel

    init(dataStore: BankDataStore) {
        self.dataStore = dataStore
        let name = dataStore.currentSession?.employee.fullName ?? "Admin"
        self._viewModel = State(wrappedValue: AdminViewModel(adminName: name))
    }

    var body: some View {
        TabView {
            // Tab 1 — Dashboard (owns its own NavigationStack, like ManagerHomeScreen)
            AdminDashboardView(viewModel: viewModel, dataStore: dataStore)
                .tabItem {
                    Label("Dashboard", systemImage: "square.grid.2x2.fill")
                }

            // Tab 2 — User Management
            NavigationStack {
                AdminUserManagementView(viewModel: viewModel)
            }
            .tabItem {
                Label("Users", systemImage: "person.3.fill")
            }

            // Tab 3 — Loan Configuration
            NavigationStack {
                AdminLoanConfigView(viewModel: viewModel)
            }
            .tabItem {
                Label("Loan Config", systemImage: "slider.horizontal.3")
            }

            // Tab 4 — Audit Logs
            NavigationStack {
                AdminAuditLogView(viewModel: viewModel)
            }
            .tabItem {
                Label("Audit Logs", systemImage: "list.clipboard.fill")
            }
        }
        .tint(AppTheme.Colors.primary)
    }
}

#Preview {
    AdminTabView(dataStore: BankDataStore())
}
