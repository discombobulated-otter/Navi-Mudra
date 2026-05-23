import SwiftUI

// MARK: - Reports View
// Allows the manager to generate new reports and view recent ones.
// Accessible from the "Export Report" quick action.

struct ReportsView: View {
    @Environment(\.dismiss) private var dismiss
    
    // Form state
    @State private var selectedReportType = "Portfolio Summary"
    @State private var startDate = Calendar.current.date(from: DateComponents(year: 2023, month: 10, day: 1)) ?? Date()
    @State private var endDate = Calendar.current.date(from: DateComponents(year: 2023, month: 10, day: 31)) ?? Date()
    @State private var selectedFormat = "PDF"
    
    var isPresentedAsTab: Bool = false
    
    let reportTypes = ["Portfolio Summary", "Disbursement", "Repayment"]
    let formats = ["PDF", "CSV"]
    
    var body: some View {
        VStack(spacing: 0) {
            
            
            ScrollView {
                VStack(spacing: 20) {
                    
                    // Generate Report Card
                    generateReportCard
                    
                    // Recent Reports Card
                    recentReportsCard
                    
                }
                .padding(18)
            }
        }
        .background(
            Color(red: 0.95, green: 0.93, blue: 0.99)
                .ignoresSafeArea()
        )
        .navigationTitle("Reports")
        .navigationBarTitleDisplayMode(.large)
    }
    

    
    // MARK: - Generate Report Card
    
    private var generateReportCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("GENERATE REPORT")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
            
            // Report Type Scroll
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(reportTypes, id: \.self) { type in
                        Button(action: { selectedReportType = type }) {
                            Text(type)
                                .font(.subheadline)
                                .fontWeight(selectedReportType == type ? .semibold : .medium)
                                .foregroundStyle(selectedReportType == type ? Color(red: 0.48, green: 0.18, blue: 0.95) : .secondary)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(
                                    Capsule()
                                        .fill(selectedReportType == type ? Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.15) : Color(uiColor: .systemGray6))
                                )
                        }
                    }
                }
            }
            
            // Date Pickers
            HStack(spacing: 12) {
                datePickerButton(date: $startDate)
                
                Image(systemName: "arrow.right")
                    .foregroundStyle(.secondary)
                
                datePickerButton(date: $endDate)
            }
            
            // Format Picker
            HStack(spacing: 0) {
                ForEach(formats, id: \.self) { format in
                    Button(action: { selectedFormat = format }) {
                        Text(format)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(selectedFormat == format ? Color(red: 0.48, green: 0.18, blue: 0.95) : .secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                selectedFormat == format ? Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.15) : Color(uiColor: .systemGray6)
                            )
                    }
                }
            }
            .clipShape(Capsule())
            
            // Generate Button
            Button(action: {
                // Generate action placeholder
            }) {
                HStack {
                    Image(systemName: "doc.text.fill")
                    Text("Generate Report")
                }
                .font(.headline)
                .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.1))
                )
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 10, y: 3)
        )
    }
    
    // Helper for date picker buttons
    private func datePickerButton(date: Binding<Date>) -> some View {
        Button(action: {
            // Usually shows a date picker sheet
        }) {
            Text(formattedDate(date.wrappedValue))
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    Capsule()
                        .stroke(Color(uiColor: .systemGray4), lineWidth: 1)
                )
        }
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM dd, yyyy"
        return formatter.string(from: date)
    }
    
    // MARK: - Recent Reports Card
    
    private var recentReportsCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("RECENT REPORTS")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundStyle(.secondary)
            
            VStack(spacing: 0) {
                recentReportRow(
                    title: "Monthly_Summary_Oct.pdf",
                    date: "24 Oct 2023",
                    size: "2.4 MB",
                    type: .pdf
                )
                Divider().padding(.vertical, 14)
                
                recentReportRow(
                    title: "Disbursement_Log.csv",
                    date: "22 Oct 2023",
                    size: "840 KB",
                    type: .csv
                )
                Divider().padding(.vertical, 14)
                
                recentReportRow(
                    title: "NPA_Analytics_Q3.pdf",
                    date: "18 Oct 2023",
                    size: "5.1 MB",
                    type: .pdf
                )
                Divider().padding(.vertical, 14)
                
                recentReportRow(
                    title: "Repayment_Trends.pdf",
                    date: "15 Oct 2023",
                    size: "1.2 MB",
                    type: .pdf
                )
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 10, y: 3)
        )
    }
    
    enum ReportType { case pdf, csv }
    
    private func recentReportRow(title: String, date: String, size: String, type: ReportType) -> some View {
        HStack(spacing: 16) {
            
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(type == .pdf ? Color.red.opacity(0.1) : Color.green.opacity(0.1))
                    .frame(width: 48, height: 48)
                if type == .pdf {
                    ZStack {
                        Image(systemName: "doc.fill")
                            .font(.title2)
                            .foregroundStyle(.red)
                        Text("PDF")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.white)
                            .offset(y: 2)
                    }
                } else {
                    Image(systemName: "chart.bar.doc.horizontal")
                        .font(.title3)
                        .foregroundStyle(.green)
                }
            }
            
            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text("\(date) • \(size)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            // Actions
            HStack(spacing: 16) {
                Button(action: {}) {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                }
                Button(action: {}) {
                    Image(systemName: "square.and.arrow.down")
                        .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                }
            }
        }
    }
}

#Preview {
    ReportsView()
}
