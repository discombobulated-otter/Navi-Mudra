import SwiftUI

// MARK: - Loan Officer Tab View
// The main tab-based navigation root for the Loan Officer.
// 4 tabs: Home, Applications, KYC, Profile.

struct LoanOfficerTabView: View {
    @State private var selectedTab = 0

    init(officer: BankEmployee) {
        // Find the injected global environment object or pass it?
        // Wait, lms_adminApp already sets .environment(dataStore) on the root view.
        // We can't access it in `init`, so we'll have to initialize it dynamically or via @Environment.
        // Let's change the init.
        // Actually, LoanOfficerTabView is called from `roleBasedRootView` where we CAN pass it!
        // We should just pass officer and let it pull dataStore from environment? 
        // Or in roleBasedRootView: `LoanOfficerTabView(officer: employee)`
        // Let's define the var officer and use @Environment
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
            LoanOfficerDashboardView(viewModel: computedViewModel)
                .tabItem {
                    Label("Dashboard", systemImage: "square.grid.2x2.fill")
                }
                .tag(0)
                .badge(computedViewModel.unreadNotificationCount > 0 ? computedViewModel.unreadNotificationCount : 0)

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
            
//            ChatSupportScreen()
//                .tabItem {
//                    Label("Chats", systemImage: "message.fill")
//                }
//                .tag(3)

        }
        .tint(AppTheme.Colors.primary)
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
