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
    
    // Segmented tab state
    @State private var activeReport = 0 // 0 = Portfolio Health, 1 = Officer Performance, 2 = Disbursement & Revenue
    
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
        if datePeriod == "Last Quarter" {
            return true
        }
        if datePeriod == "Custom" && startDate > endDate {
            return true
        }
        return false
    }
    
    private var exportCSVText: String {
        switch activeReport {
        case 0:
            return """
            Risk Grade,Last Month (%),This Month (%),Change (%)
            Grade A,45.0,42.5,-2.5
            Grade B,30.0,32.0,+2.0
            Grade C,15.0,16.5,+1.5
            Grade D,10.0,9.0,-1.0
            """
        case 1:
            var csv = "Officer Name,Handled Applications,Approval Rate (%),Total Disbursement (INR),Total Collection (INR),Status\n"
            for officer in viewModel.officersUnderManager {
                csv += "\"\(officer.fullName)\",\(officer.handledApplications),\(officer.approvalRate),\(officer.totalDisbursement),\(officer.totalCollection),\"\(officer.status.rawValue)\"\n"
            }
            return csv
        default:
            return """
            Month,Disbursement Amount (INR),Expected Interest Yield (INR)
            Dec 2025,12000000,1020000
            Jan 2026,14500000,1232500
            Feb 2026,18000000,1530000
            Mar 2026,22000000,1870000
            Apr 2026,28000000,2380000
            May 2026,34000000,2890000
            """
        }
    }
    
    @MainActor
    private func generatePDFSnapshot() -> URL? {
        let reportView = Group {
            switch activeReport {
            case 0:
                PortfolioHealthReportView(viewModel: viewModel)
            case 1:
                OfficerPerformanceReportView(viewModel: viewModel)
            default:
                DisbursementRevenueReportView(viewModel: viewModel)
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
        DispatchQueue.main.async {
            let url: URL?
            if format == .pdf {
                url = self.generatePDFSnapshot()
            } else {
                url = self.exportToCSV()
            }
            
            if let exportedURL = url {
                self.exportURL = exportedURL
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    withAnimation {
                        showExportSuccess = true
                    }
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        withAnimation {
                            isExporting = false
                        }
                        showingShareSheet = true
                    }
                }
            } else {
                withAnimation {
                    isExporting = false
                }
            }
        }
    }
    
    var body: some View {
        ZStack {
            VStack(spacing: 12) {
                // Main Report Selector (Segmented Control)
                Picker("Report Type", selection: $activeReport) {
                    Text("Health").tag(0)
                    Text("Performance").tag(1)
                    Text("Disbursement").tag(2)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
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
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(datePeriod != "This Month" ? AppTheme.Colors.primary.opacity(0.12) : Color(.systemGray6))
                            )
                            .foregroundStyle(datePeriod != "This Month" ? AppTheme.Colors.primary : .primary)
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
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(
                                    Capsule()
                                        .fill(selectedOfficerFilter != "All" ? AppTheme.Colors.primary.opacity(0.12) : Color(.systemGray6))
                                )
                                .foregroundStyle(selectedOfficerFilter != "All" ? AppTheme.Colors.primary : .primary)
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 4)
                
                // Custom Date Range Picker (shown below bubbles if "Custom" selected)
                if datePeriod == "Custom" {
                    HStack(spacing: 12) {
                        Text("Range:")
                            .font(.footnote)
                            .foregroundColor(.secondary)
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
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(uiColor: .systemBackground))
                            .shadow(color: .black.opacity(0.04), radius: 4, y: 1)
                    )
                    .padding(.horizontal)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Main Reports Content
                        if isFilterEmpty {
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
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .padding(.horizontal, 2)
                        } else {
                            Group {
                                switch activeReport {
                                case 0:
                                    PortfolioHealthReportView(viewModel: viewModel)
                                case 1:
                                    OfficerPerformanceReportView(viewModel: viewModel)
                                default:
                                    DisbursementRevenueReportView(viewModel: viewModel)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 30)
                }
            }
            .background(Color(uiColor: .systemGroupedBackground))
            
            // Modern premium HUD exporting loader overlay
            if isExporting {
                ZStack {
                    Color.black.opacity(0.35)
                        .ignoresSafeArea()
                    
                    VStack(spacing: 16) {
                        if showExportSuccess {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 48))
                                .foregroundColor(.green)
                                .transition(.scale)
                            Text("Export Ready!")
                                .font(.headline)
                                .foregroundColor(.primary)
                        } else {
                            ProgressView()
                                .scaleEffect(1.2)
                                .tint(AppTheme.Colors.primary)
                            Text(selectedExportFormat == .pdf ? "Generating PDF Snapshot..." : "Compiling CSV Data...")
                                .font(.headline)
                                .foregroundColor(.primary)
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
        .navigationTitle("Manager Reports")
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
                }
                .disabled(isExporting)
            }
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
