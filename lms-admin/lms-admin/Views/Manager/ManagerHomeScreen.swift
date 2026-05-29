import SwiftUI
import Charts

// MARK: - Manager Home Screen
// The main dashboard screen for the Branch Manager.
// Composes all sub-views: header, portfolio card, KPI metrics, alert banner, action grid.
// Uses ManagerViewModel to get all display data.

struct ManagerHomeScreen: View {
    
    // The view model that provides all dashboard data
    @State var viewModel: ManagerViewModel
    
    @State private var showingNotifications = false
    @State private var showingProfile = false
    @State private var apiViewModel = ManagerApplicationAPIViewModel()

    // Dynamically computed Weekly Disbursals based on live backend applications
    private var weeklyDisbursals: [(day: String, loans: Int)] {
        let days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        var counts = [String: Int]()
        for day in days { counts[day] = 0 }
        
        let cal = Calendar.current
        for app in apiViewModel.escalatedApplications {
            if app.status.lowercased() == "disbursed" || app.status.lowercased() == "approved", let date = app.createdAt {
                let weekday = cal.component(.weekday, from: date)
                let dayStr: String
                switch weekday {
                case 1: dayStr = "Sun"
                case 2: dayStr = "Mon"
                case 3: dayStr = "Tue"
                case 4: dayStr = "Wed"
                case 5: dayStr = "Thu"
                case 6: dayStr = "Fri"
                case 7: dayStr = "Sat"
                default: dayStr = "Mon"
                }
                counts[dayStr, default: 0] += 1
            }
        }
        return days.map { ($0, counts[$0] ?? 0) }
    }
    
    var livePendingStatus: MetricStatus {
        let count = apiViewModel.escalatedApplications.count
        if count < 5 { return .stable }
        if count < 15 { return .warning }
        return .urgent
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    
                    // MARK: - Header Section
                    // Shows greeting, manager name, notification bell, and profile icon
                    headerSection
                    
                    // MARK: - Portfolio Overview Card
                    // Purple gradient card with branch stats
                    PortfolioOverviewCard(
                        branchName: viewModel.branchName,
                        disbursedAmount: viewModel.disbursedAmountText,
                        activeLoans: viewModel.activeLoansCount,
                        collectionPercentage: viewModel.collectionText
                    )
                    
                    // MARK: - KPI Metrics Row
                    // Three metric cards: NPA Ratio, Pending, Due Today
                    KPIMetricsRow(metrics: [
                        KPIMetric(
                            label: "NPA Ratio",
                            value: viewModel.npaRatioText,
                            status: viewModel.npaStatus
                        ),
                        KPIMetric(
                            label: "Pending",
                            value: "\(apiViewModel.escalatedApplications.count)",
                            status: livePendingStatus
                        ),
                        KPIMetric(
                            label: "Due Today",
                            value: viewModel.dueTodayText,
                            status: viewModel.dueTodayStatus
                        )
                    ])
                    

                    
//                    // MARK: - Quick Actions Section
//                    VStack(alignment: .leading, spacing: 12) {
//                        Text("Quick Actions")
//                            .font(.headline)
//                            .foregroundStyle(.primary)
//                        
//                        ActionGridView(viewModel: viewModel)
//                    }
//                    .padding(.top, 8)
                    
                    // MARK: - Weekly Disbursals Chart
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Weekly Disbursals")
                            .font(.headline)
                            .foregroundStyle(.primary)
                        
                        Chart {
                            let gradient = LinearGradient(
                                colors: [Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.4), Color.clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            
                            ForEach(weeklyDisbursals, id: \.day) { item in
                                AreaMark(
                                    x: .value("Day", item.day),
                                    y: .value("Loans", item.loans)
                                )
                                .interpolationMethod(.catmullRom)
                                .foregroundStyle(gradient)
                                
                                LineMark(
                                    x: .value("Day", item.day),
                                    y: .value("Loans", item.loans)
                                )
                                .interpolationMethod(.catmullRom)
                                .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                                .lineStyle(StrokeStyle(lineWidth: 3))
                                
                                PointMark(
                                    x: .value("Day", item.day),
                                    y: .value("Loans", item.loans)
                                )
                                .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                                .symbolSize(50)
                            }
                        }
                        .frame(height: 180)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color(uiColor: .systemBackground))
                                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
                        )
                    }
                    
                    // MARK: - Configuration Card
                    NavigationLink(destination: LoanProductsConfigView()) {
                        HStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .fill(Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.1))
                                    .frame(width: 44, height: 44)
                                
                                Image(systemName: "slider.horizontal.3")
                                    .font(.title3)
                                    .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Configure Loan Products")
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                
                                Text("Set interest rates, fees, and eligibility")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Spacer()
                            
                            Image(systemName: "chevron.right")
                                .font(.body)
                                .foregroundStyle(.secondary)
                        }
                        .padding(16)
                        .contentShape(RoundedRectangle(cornerRadius: 16))
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color(uiColor: .systemBackground))
                                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
                        )
                    }
                    .buttonStyle(.plain)
                    
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 30)
            }
            .task {
                await apiViewModel.loadEscalatedApplications()
            }
            .background(
                // Light lavender background to match the design
                Color(red: 0.95, green: 0.93, blue: 0.99)
                    .ignoresSafeArea()
            )
            .navigationTitle("Dashboard")
            .toolbarTitleDisplayMode(.inlineLarge)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    // Notification bell with badge
                    Button(action: {
                        showingNotifications = true
                    }) {
                        Image(systemName: "bell.fill")
                            .font(.body)
                            .foregroundStyle(.black)
                    }
                    
                    // Profile avatar circle
                    NavigationLink(destination: profileSheetView) {
                        ZStack {
                            Circle()
                                .stroke(.black, lineWidth: 1.5)
                                .frame(width: 32, height: 32)
                            
                            Image(systemName: "person.fill")
                                .font(.caption)
                                .foregroundStyle(.black)
                        }
                    }
                }
            }
            .sheet(isPresented: $showingNotifications) {
                NavigationStack {
                    VStack(spacing: 16) {
                        Image(systemName: "bell.slash.fill")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary)
                            .padding(.top, 40)
                        Text("No new notifications")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        Text("You are all caught up!")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    .navigationTitle("Notifications")
                    .navigationBarTitleDisplayMode(.inline)
                }
                .presentationDetents([.medium, .large])
            }
        }
    }
    
    // Custom Notification Row
    private func notificationRow(title: String, message: String, time: String, icon: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                
                Text(time)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .padding(.top, 2)
            }
        }
        .padding(.vertical, 4)
    }

    // Profile Sheet View
    private var profileSheetView: some View {
        List {
            Section {
                HStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(Color(red: 0.48, green: 0.18, blue: 0.95))
                            .frame(width: 60, height: 60)
                        
                        Text(viewModel.managerName.prefix(1))
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(viewModel.managerName)
                            .font(.headline)
                        Text("Branch Manager")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 8)
            }
            
            Section("Contact Information") {
                profileDetailRow(icon: "envelope.fill", label: "Email", value: viewModel.manager.email)
                profileDetailRow(icon: "phone.fill", label: "Phone", value: viewModel.manager.phoneNumber)
            }
            
            Section("Branch Details") {
                profileDetailRow(icon: "building.2.fill", label: "Branch", value: viewModel.manager.branchName)
                profileDetailRow(icon: "mappin.and.ellipse", label: "Region", value: viewModel.manager.region)
                profileDetailRow(icon: "number.circle.fill", label: "Employee Code", value: viewModel.manager.employeeCode)
            }
            
            Section {
                Button(action: {
                    viewModel.performLogout()
                }) {
                    HStack {
                        Spacer()
                        Text("Log Out")
                            .foregroundStyle(.red)
                            .fontWeight(.medium)
                        Spacer()
                    }
                }
            }
        }
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private func profileDetailRow(icon: String, label: String, value: String) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                .frame(width: 24)
            Text(label)
                .foregroundStyle(.primary)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Header Section
    // Custom header with greeting text on the left and icons on the right
    
    private var headerSection: some View {
        HStack(alignment: .top) {
            
            // Left side: Greeting and manager name
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.greetingText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                Text(viewModel.managerName)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(.primary)
            }
            
            Spacer()
        }
        .padding(.top, 8)
    }
}

// MARK: - Preview

#Preview {
    ManagerHomeScreen(viewModel: ManagerViewModel.preview())
}
