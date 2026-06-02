import SwiftUI
import Charts

struct OfficerPerformanceReportView: View {
    var viewModel: ManagerViewModel
    
    // Sort column keys
    enum SortColumn {
        case name, assigned, closed, tat, approval, sendBack
    }
    
    // Officer data structure
    struct OfficerPerfData: Identifiable {
        let id = UUID()
        let name: String
        let assigned: Int
        let closed: Int
        let avgTAT: Double
        let approvalRate: Double
        let sendBackRate: Double
        
        let approvedCount: Int
        let rejectedCount: Int
        let sentBackCount: Int
    }
    
    // Local state for table sorting
    @State private var sortColumn: SortColumn = .approval
    @State private var sortAscending: Bool = false
    
    // Hardcoded stats based on reporting officers
    let rawOfficers = [
        OfficerPerfData(name: "Rahul Mehta", assigned: 28, closed: 24, avgTAT: 3.8, approvalRate: 75.0, sendBackRate: 8.3, approvedCount: 18, rejectedCount: 4, sentBackCount: 2),
        OfficerPerfData(name: "Priya Singh", assigned: 22, closed: 18, avgTAT: 5.2, approvalRate: 68.5, sendBackRate: 22.2, approvedCount: 12, rejectedCount: 2, sentBackCount: 4),
        OfficerPerfData(name: "Vikram Desai", assigned: 15, closed: 12, avgTAT: 4.1, approvalRate: 80.0, sendBackRate: 0.0, approvedCount: 9, rejectedCount: 3, sentBackCount: 0),
        OfficerPerfData(name: "Neha Gupta", assigned: 8, closed: 8, avgTAT: 2.8, approvalRate: 87.5, sendBackRate: 12.5, approvedCount: 7, rejectedCount: 0, sentBackCount: 1)
    ]
    
    var sortedOfficers: [OfficerPerfData] {
        rawOfficers.sorted { a, b in
            let comparison: Bool
            switch sortColumn {
            case .name:
                comparison = a.name < b.name
            case .assigned:
                comparison = a.assigned < b.assigned
            case .closed:
                comparison = a.closed < b.closed
            case .tat:
                comparison = a.avgTAT < b.avgTAT
            case .approval:
                comparison = a.approvalRate < b.approvalRate
            case .sendBack:
                comparison = a.sendBackRate < b.sendBackRate
            }
            return sortAscending ? comparison : !comparison
        }
    }
    
    // Busiest officer chart data (sorted by total volume descending)
    var chartOfficers: [OfficerPerfData] {
        rawOfficers.sorted {
            ($0.approvedCount + $0.rejectedCount + $0.sentBackCount) > ($1.approvedCount + $1.rejectedCount + $1.sentBackCount)
        }
    }
    
    // Flattened data for stacked/grouped chart
    struct ChartDataPoint: Identifiable {
        let id = UUID()
        let name: String
        let status: String
        let count: Int
        let color: Color
    }
    
    var chartPoints: [ChartDataPoint] {
        var points: [ChartDataPoint] = []
        for officer in chartOfficers {
            points.append(ChartDataPoint(name: officer.name, status: "Approved", count: officer.approvedCount, color: .green))
            points.append(ChartDataPoint(name: officer.name, status: "Sent Back", count: officer.sentBackCount, color: .orange))
            points.append(ChartDataPoint(name: officer.name, status: "Rejected", count: officer.rejectedCount, color: .red))
        }
        return points
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // Row of 3 Stat Cards
            HStack(spacing: 8) {
                statCard(title: "Avg TAT", value: "4.0 Days", subtext: "Target: < 4 Days")
                statCard(title: "Apps Processed", value: "62", subtext: "This period")
                statCard(title: "Send-back Rate", value: "11.3%", subtext: "Avg across officers")
            }
            
            // Full Width Horizontal Grouped Bar Chart
            VStack(alignment: .leading, spacing: 10) {
                Text("Processed Applications Breakdown")
                    .font(.headline)
                
                Chart {
                    ForEach(chartPoints) { pt in
                        BarMark(
                            x: .value("Count", pt.count),
                            y: .value("Officer", pt.name)
                        )
                        .foregroundStyle(pt.color)
                    }
                }
                .frame(height: 180)
                
                // Custom legend
                HStack(spacing: 16) {
                    legendItem(label: "Approved", color: .green)
                    legendItem(label: "Sent Back", color: .orange)
                    legendItem(label: "Rejected", color: .red)
                }
                .padding(.top, 4)
            }
            .padding()
            .background(Color(uiColor: .systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            
            // Leaderboard Table (Wrapped in a horizontal ScrollView to prevent text truncation on iOS)
            VStack(alignment: .leading, spacing: 12) {
                Text("Officer Leaderboard")
                    .font(.headline)
                
                ScrollView(.horizontal, showsIndicators: true) {
                    VStack(alignment: .leading, spacing: 0) {
                        // Headers
                        HStack(spacing: 0) {
                            headerCell(text: "Officer Name", column: .name).frame(width: 110, alignment: .leading)
                            headerCell(text: "Assigned", column: .assigned).frame(width: 70, alignment: .trailing)
                            headerCell(text: "Closed", column: .closed).frame(width: 60, alignment: .trailing)
                            headerCell(text: "TAT (d)", column: .tat).frame(width: 65, alignment: .trailing)
                            headerCell(text: "Appr %", column: .approval).frame(width: 65, alignment: .trailing)
                            headerCell(text: "SB %", column: .sendBack).frame(width: 60, alignment: .trailing)
                            Text("Status")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundStyle(.secondary)
                                .frame(width: 70, alignment: .trailing)
                        }
                        .padding(.bottom, 8)
                        
                        Divider()
                        
                        ForEach(sortedOfficers) { off in
                            HStack(spacing: 0) {
                                Text(off.name)
                                    .font(.system(size: 12, weight: .medium))
                                    .frame(width: 110, alignment: .leading)
                                
                                Text("\(off.assigned)")
                                    .font(.system(size: 12))
                                    .frame(width: 70, alignment: .trailing)
                                
                                Text("\(off.closed)")
                                    .font(.system(size: 12))
                                    .frame(width: 60, alignment: .trailing)
                                
                                Text(String(format: "%.1f", off.avgTAT))
                                    .font(.system(size: 12))
                                    .frame(width: 65, alignment: .trailing)
                                
                                Text(String(format: "%.0f%%", off.approvalRate))
                                    .font(.system(size: 12, weight: .semibold))
                                    .frame(width: 65, alignment: .trailing)
                                
                                Text(String(format: "%.0f%%", off.sendBackRate))
                                    .font(.system(size: 12))
                                    .frame(width: 60, alignment: .trailing)
                                
                                // Badge Status
                                statusBadge(tat: off.avgTAT, sbRate: off.sendBackRate)
                                    .frame(width: 70, alignment: .trailing)
                            }
                            .padding(.vertical, 10)
                            
                            if off.name != sortedOfficers.last?.name {
                                Divider()
                            }
                        }
                    }
                    .frame(minWidth: 500) // Ensure headers and columns align perfectly with minimum width
                }
            }
            .padding()
            .background(Color(uiColor: .systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
    
    private func statCard(title: String, value: String, subtext: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 14, weight: .bold))
            Text(subtext)
                .font(.system(size: 8))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color(uiColor: .systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .shadow(color: .black.opacity(0.01), radius: 3, y: 1)
    }
    
    private func legendItem(label: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
    
    private func headerCell(text: String, column: SortColumn) -> some View {
        Button(action: {
            if sortColumn == column {
                sortAscending.toggle()
            } else {
                sortColumn = column
                sortAscending = false
            }
        }) {
            HStack(spacing: 2) {
                Text(text)
                if sortColumn == column {
                    Image(systemName: sortAscending ? "chevron.up" : "chevron.down")
                        .font(.system(size: 8))
                }
            }
            .font(.caption)
            .fontWeight(.bold)
            .foregroundStyle(.secondary)
        }
    }
    
    @ViewBuilder
    private func statusBadge(tat: Double, sbRate: Double) -> some View {
        if tat > 5.0 {
            badgeView(text: "Slow", bg: .orange)
        } else if sbRate > 20.0 {
            badgeView(text: "Review", bg: .red)
        } else {
            badgeView(text: "Good", bg: .green)
        }
    }
    
    private func badgeView(text: String, bg: Color) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .bold))
            .foregroundStyle(bg)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(bg.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}

#Preview {
    ScrollView {
        OfficerPerformanceReportView(viewModel: ManagerViewModel.preview())
            .padding()
            .background(Color(uiColor: .secondarySystemBackground))
    }
}
