import SwiftUI

// MARK: - Activity View Controller Helper
#if os(iOS)
struct ActivityViewController: UIViewControllerRepresentable {
    var activityItems: [Any]
    var applicationActivities: [UIActivity]? = nil
    
    func makeUIViewController(context: UIViewControllerRepresentableContext<ActivityViewController>) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: activityItems, applicationActivities: applicationActivities)
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: UIViewControllerRepresentableContext<ActivityViewController>) {}
}
#endif

struct ReportsView: View {
    var viewModel: ManagerViewModel
    var isPresentedAsTab: Bool = false
    
    @Environment(\.dismiss) private var dismiss
    
    // API View Model
    @State private var apiViewModel = ManagerApplicationAPIViewModel()
    
    // Segmented tab state
    @State private var activeReport = 0 // 0 = Portfolio Health, 1 = Officer Performance, 2 = Disbursement & Revenue
    @State private var hasLoadedOnce = false
    
    // Global filter states
    @State private var datePeriod = "This Month"
    @State private var startDate = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
    @State private var endDate = Date()
    @State private var selectedOfficerFilter = "All"
    
    // Export/Share states
    @State private var isExporting = false
    @State private var showExportSuccess = false
    @State private var showingShareSheet = false
    @State private var exportURL: URL? = nil
    @State private var selectedExportFormat: ExportFormat = .pdf
    
    enum ExportFormat {
        case pdf
        case csv
    }
    
    let periods = ["This Month", "Last Month", "Last Quarter", "Custom"]
    
    // Computes whether current filter results in empty state
    var isFilterEmpty: Bool {
        if datePeriod == "Custom" && startDate > endDate {
            return true
        }
        return false
    }
    
    private var exportCSVText: String {
        guard let reportsData = apiViewModel.reportsData else {
            return "No reports data loaded."
        }
        
        switch activeReport {
        case 0:
            var csv = "Risk Grade,Last Month (INR),This Month (INR),Change (INR)\n"
            for row in reportsData.portfolioHealth.migrations {
                csv += "Grade \(row.grade),\(row.lastMonth),\(row.thisMonth),\(row.change)\n"
            }
            return csv
        case 1:
            var csv = "Officer Name,Handled Applications,Closed,Avg TAT (days),Approval Rate (%),Send Back Rate (%)\n"
            for row in reportsData.officerPerformance.leaderboard {
                csv += "\"\(row.name)\",\(row.assigned),\(row.closed),\(row.avgTAT),\(row.approvalRate),\(row.sendBackRate)\n"
            }
            return csv
        default:
            var csv = "Month,Disbursement Amount (INR),Expected Interest Yield (INR),Processing Fees (INR)\n"
            for row in reportsData.disbursementRevenue.monthlyTrends {
                csv += "\"\(row.month)\",\(row.amount),\(row.interest),\(row.fees)\n"
            }
            return csv
        }
    }
    
    @MainActor
    private func generatePDFSnapshot() -> URL? {
        guard let reportsData = apiViewModel.reportsData else { return nil }
        
        let reportView = Group {
            switch activeReport {
            case 0:
                PortfolioHealthReportView(data: reportsData.portfolioHealth)
            case 1:
                OfficerPerformanceReportView(data: reportsData.officerPerformance)
            default:
                DisbursementRevenueReportView(data: reportsData.disbursementRevenue)
            }
        }
        .frame(width: 375)
        .padding(.vertical, 20)
        .background(Color(uiColor: .systemGroupedBackground))
        
        let renderer = ImageRenderer(content: reportView)
        renderer.scale = 3.0
        
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("LMS_Report_Snapshot_\(Date().timeIntervalSince1970).pdf")
            
        renderer.render { size, context in
            var box = CGRect(origin: .zero, size: size)
            
            guard let pdfContext = CGContext(tempURL as CFURL, mediaBox: &box, nil) else {
                return
            }
            
            pdfContext.beginPDFPage(nil)
            context(pdfContext)
            pdfContext.endPDFPage()
            pdfContext.closePDF()
        }
        
        return tempURL
    }
    
    private func exportToCSV() -> URL? {
        let csvString = exportCSVText
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("LMS_Report_Data_\(Date().timeIntervalSince1970).csv")
        do {
            try csvString.write(to: tempURL, atomically: true, encoding: .utf8)
            return tempURL
        } catch {
            print("Failed to write CSV: \(error)")
            return nil
        }
    }
    
    private func triggerExport(format: ExportFormat) {
        selectedExportFormat = format
        withAnimation {
            isExporting = true
            showExportSuccess = false
        }
        
        // Render safely on the main actor
        Task { @MainActor in
            let url: URL?
            if format == .pdf {
                url = self.generatePDFSnapshot()
            } else {
                url = self.exportToCSV()
            }
            
            if let exportedURL = url {
                self.exportURL = exportedURL
                
                try? await Task.sleep(for: .seconds(1.0))
                withAnimation {
                    showExportSuccess = true
                }
                
                try? await Task.sleep(for: .seconds(0.6))
                withAnimation {
                    isExporting = false
                }
                showingShareSheet = true
            } else {
                withAnimation {
                    isExporting = false
                }
            }
        }
    }
    
    private func triggerLoad() {
        Task {
            await apiViewModel.loadReportsData(
                datePeriod: datePeriod,
                officerFilter: selectedOfficerFilter,
                startDate: startDate,
                endDate: endDate
            )
        }
    }
    
    var body: some View {
        ZStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    // Main Report Selector (Segmented Control)
                    Picker("Report Type", selection: $activeReport) {
                        Text("Health").tag(0)
                        Text("Performance").tag(1)
                        Text("Disbursement").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .padding(.top, 8)
                    
                    // Bubble Filters Scroll View
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            // Period Bubble
                            Menu {
                                ForEach(periods, id: \.self) { period in
                                    Button(action: {
                                        withAnimation {
                                            datePeriod = period
                                        }
                                    }) {
                                        HStack {
                                            Text(period)
                                            if datePeriod == period {
                                                Image(systemName: "checkmark")
                                            }
                                        }
                                    }
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "calendar")
                                        .font(.footnote)
                                    Text(datePeriod)
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 10))
                                        .foregroundStyle(.black)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(
                                    Capsule()
                                        .fill(AppTheme.Colors.primary.opacity(0.12))
                                )
                                .foregroundStyle(AppTheme.Colors.primary)
                            }
                            
                            // Officer Bubble (only shown for Officer Performance report)
                            if activeReport == 1 {
                                Menu {
                                    Button(action: {
                                        withAnimation {
                                            selectedOfficerFilter = "All"
                                        }
                                    }) {
                                        HStack {
                                            Text("All Officers")
                                            if selectedOfficerFilter == "All" {
                                                Image(systemName: "checkmark")
                                            }
                                        }
                                    }
                                    
                                    ForEach(viewModel.officersUnderManager) { officer in
                                        Button(action: {
                                            withAnimation {
                                                selectedOfficerFilter = officer.fullName
                                            }
                                        }) {
                                            HStack {
                                                Text(officer.fullName)
                                                if selectedOfficerFilter == officer.fullName {
                                                    Image(systemName: "checkmark")
                                                }
                                            }
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "person.circle")
                                            .font(.footnote)
                                        Text(selectedOfficerFilter == "All" ? "All Officers" : selectedOfficerFilter)
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                        Image(systemName: "chevron.down")
                                            .font(.system(size: 10))
                                            .foregroundStyle(.black)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(
                                        Capsule()
                                            .fill(AppTheme.Colors.primary.opacity(0.12))
                                    )
                                    .foregroundStyle(AppTheme.Colors.primary)
                                }
                            }
                        }
                    }
                    .padding(.bottom, 4)
                    
                    // Custom Date Range Picker (shown below bubbles if "Custom" selected)
                    if datePeriod == "Custom" {
                        HStack(spacing: 12) {
                            Text("Range:")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .fontWeight(.medium)
                            
                            DatePicker("Start", selection: $startDate, displayedComponents: .date)
                                .labelsHidden()
                                .tint(AppTheme.Colors.primary)
                                .controlSize(.small)
                            
                            Image(systemName: "arrow.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            
                            DatePicker("End", selection: $endDate, displayedComponents: .date)
                                .labelsHidden()
                                .tint(AppTheme.Colors.primary)
                                .controlSize(.small)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 20)
                                .fill(Color(uiColor: .systemBackground))
                                .shadow(color: .black.opacity(0.04), radius: 4, y: 1)
                        )
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    
                    VStack(spacing: 20) {
                        if apiViewModel.isReportsLoading && apiViewModel.reportsData == nil {
                            // Centered loading state
                            VStack(spacing: 16) {
                                ProgressView()
                                    .scaleEffect(1.2)
                                    .tint(AppTheme.Colors.primary)
                                Text("Loading Reports...")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 350)
                        } else if let error = apiViewModel.reportsErrorMessage {
                            // Centered error state
                            VStack(spacing: 16) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .font(.system(size: 48))
                                    .foregroundStyle(.red)
                                Text("Failed to Load Reports")
                                    .font(.headline)
                                Text(error)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 32)
                                
                                Button("Retry") {
                                    triggerLoad()
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(AppTheme.Colors.primary)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 350)
                        } else if isFilterEmpty {
                            // Centered empty state message (no broken charts)
                            VStack(spacing: 16) {
                                Image(systemName: "doc.text.magnifyingglass")
                                    .font(.system(size: 48))
                                    .foregroundStyle(.secondary)
                                Text("No Data Available")
                                    .font(.headline)
                                Text("There is no transaction record or application activity detected for the selected filters.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 32)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 350)
                            .background(Color(uiColor: .systemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .padding(.horizontal, 2)
                        } else if let reportsData = apiViewModel.reportsData {
                            Group {
                                switch activeReport {
                                case 0:
                                    PortfolioHealthReportView(data: reportsData.portfolioHealth)
                                case 1:
                                    OfficerPerformanceReportView(data: reportsData.officerPerformance)
                                default:
                                    DisbursementRevenueReportView(data: reportsData.disbursementRevenue)
                                }
                            }
                        } else {
                            VStack(spacing: 16) {
                                Image(systemName: "doc.text.magnifyingglass")
                                    .font(.system(size: 48))
                                    .foregroundStyle(.secondary)
                                Text("No Data Available")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 350)
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 30)
                .refreshable {
                    await viewModel.fetchOfficersFromAPI()
                    await apiViewModel.loadReportsData(
                        datePeriod: datePeriod,
                        officerFilter: selectedOfficerFilter,
                        startDate: startDate,
                        endDate: endDate
                    )
                }
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            
            // Modern premium HUD exporting loader overlay
            if isExporting {
                ZStack {
                    Color.black.opacity(0.35)
                        .ignoresSafeArea()
                    
                    VStack(spacing: 16) {
                        if showExportSuccess {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 48))
                                .foregroundStyle(.green)
                                .transition(.scale)
                            Text("Export Ready!")
                                .font(.headline)
                                .foregroundStyle(.primary)
                        } else {
                            ProgressView()
                                .scaleEffect(1.2)
                                .tint(AppTheme.Colors.primary)
                            Text(selectedExportFormat == .pdf ? "Generating PDF Snapshot..." : "Compiling CSV Data...")
                                .font(.headline)
                                .foregroundStyle(.primary)
                        }
                    }
                    .padding(24)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color(uiColor: .systemBackground))
                            .shadow(color: .black.opacity(0.15), radius: 15, y: 5)
                    )
                    .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .navigationTitle("Reports")
        .toolbarTitleDisplayMode(.inlineLarge)
        .toolbar {
            if !isPresentedAsTab {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
            
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(action: {
                        triggerExport(format: .pdf)
                    }) {
                        Label("Export PDF Snapshot", systemImage: "doc.richtext")
                    }
                    
                    Button(action: {
                        triggerExport(format: .csv)
                    }) {
                        Label("Export CSV Data", systemImage: "tablecells")
                    }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.body)
                        .foregroundStyle(.black)
                }
                .disabled(isExporting || apiViewModel.reportsData == nil)
            }
        }
        .task {
            guard !hasLoadedOnce else { return }
            await viewModel.fetchOfficersFromAPI()
            await apiViewModel.loadReportsData(
                datePeriod: datePeriod,
                officerFilter: selectedOfficerFilter,
                startDate: startDate,
                endDate: endDate
            )
            hasLoadedOnce = true
        }
        .onChange(of: datePeriod) {
            triggerLoad()
        }
        .onChange(of: selectedOfficerFilter) {
            triggerLoad()
        }
        .onChange(of: startDate) {
            triggerLoad()
        }
        .onChange(of: endDate) {
            triggerLoad()
        }
        #if os(iOS)
        .sheet(isPresented: $showingShareSheet) {
            if let exportURL = exportURL {
                ActivityViewController(activityItems: [exportURL])
            }
        }
        #endif
    }
}

#Preview {
    NavigationStack {
        ReportsView(viewModel: ManagerViewModel.preview())
    }
}
