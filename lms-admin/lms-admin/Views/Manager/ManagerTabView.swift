import SwiftUI

// MARK: - Manager Tab View
// The main tab-based navigation for the Branch Manager.
// Contains 4 tabs: Dashboard, Applications, Officers, Reports.

struct ManagerTabView: View {
    @State var viewModel: ManagerViewModel
    @State private var notificationViewModel = LONotificationAPIViewModel()
    
    var body: some View {
        TabView {
            // Tab 1: Dashboard
            ManagerHomeScreen(viewModel: viewModel, notificationViewModel: notificationViewModel)
                .tabItem {
                    Label("Dashboard", systemImage: "square.grid.2x2.fill")
                }
                .badge(notificationViewModel.unreadCount > 0 ? notificationViewModel.unreadCount : 0)
            // Tab 2: Applications (Pending Approvals)
            NavigationStack {
                PendingApprovalsView(viewModel: viewModel, isPresentedAsTab: true)
            }
            .tabItem {
                Label("Applications", systemImage: "doc.text.fill")
            }
            
            // Tab 3: Officers
            NavigationStack {
                OfficerView(viewModel: viewModel, isPresentedAsTab: true)
            }
            .tabItem {
                Label("Officers", systemImage: "person.2.fill")
            }
            
            // Tab 4: Reports
            NavigationStack {
                ReportsView(viewModel: viewModel, isPresentedAsTab: true)
            }
            .tabItem {
                Label("Reports", systemImage: "chart.bar.doc.horizontal")
            }
        }
        .tint(Color(red: 0.48, green: 0.18, blue: 0.95)) // Purple tint for active tab
        .task {
            await notificationViewModel.refreshUnreadCount()
            notificationViewModel.setupWebSocket()
        }
    }
}

#Preview {
    ManagerTabView(viewModel: ManagerViewModel.preview())
}
