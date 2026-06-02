import SwiftUI

// MARK: - Loan Officer Tab View
// The main tab-based navigation root for the Loan Officer.
// 4 tabs: Home, Applications, KYC, Chats.

struct LoanOfficerTabView: View {
    @State private var selectedTab = 0
    @State private var notificationViewModel = LONotificationAPIViewModel()

    init(officer: BankEmployee) {
        self.officer = officer
    }
    
    var officer: BankEmployee
    @Environment(BankDataStore.self) private var dataStore
    
    // We can compute a view model on the fly, but it's better to store it if we can.
    // For simplicity, let's just create it here:
    var computedViewModel: LoanOfficerViewModel {
        LoanOfficerViewModel(officer: officer, dataStore: dataStore)
    }

    var body: some View {
        TabView(selection: $selectedTab) {

            // Tab 1: Home Dashboard
            LoanOfficerDashboardView(viewModel: computedViewModel, notificationViewModel: notificationViewModel)
                .tabItem {
                    Label("Dashboard", systemImage: "square.grid.2x2.fill")
                }
                .tag(0)
                .badge(notificationViewModel.unreadCount > 0 ? notificationViewModel.unreadCount : 0)

            // Tab 2: Applications
            NavigationStack {
                LOApplicationsListScreen(viewModel: computedViewModel)
            }
            .tabItem {
                Label("Applications", systemImage: "doc.text.fill")
            }
            .tag(1)

            // Tab 3: KYC
            NavigationStack {
                LOKYCHubScreen(officer: officer)
            }
            .tabItem {
                Label("KYC", systemImage: "checkmark.shield.fill")
            }
            .tag(2)

            // Tab 4: Chats
            NavigationStack {
                ChatSupportScreen()
            }
            .tabItem {
                Label("Chats", systemImage: "message.fill")
            }
            .tag(3)

        }
        .tint(AppTheme.Colors.primary)
        .task {
            // Fetch unread count on launch
            await notificationViewModel.refreshUnreadCount()
        }
    }
}

#Preview {
    LoanOfficerTabView(officer: BankEmployee(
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
    ))
    .environment(BankDataStore())
}
