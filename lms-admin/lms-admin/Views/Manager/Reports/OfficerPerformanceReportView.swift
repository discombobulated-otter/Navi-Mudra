import SwiftUI
import Charts

struct OfficerPerformanceReportView: View {
    let data: OfficerPerformanceData
    
    // Sort column keys
    enum SortColumn {
        case name, assigned, closed, tat, approval, sendBack
    }
    
    // Local state for table sorting
    @State private var sortColumn: SortColumn = .approval
    @State private var sortAscending: Bool = false
    
    var sortedOfficers: [OfficerLeaderboardRow] {
        data.leaderboard.sorted { a, b in
            let comparison: Bool
            switch sortColumn {
            case .name:
                comparison = a.name.localizedCompare(b.name) == .orderedAscending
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
    var chartOfficers: [OfficerLeaderboardRow] {
        data.leaderboard.sorted {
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
            // Row of Stat Cards (Adaptive layout to prevent truncation)
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    statCard(title: "Avg TAT", value: String(format: "%.1f Days", data.avgTAT), subtext: "Target: < 4 Days")
                    statCard(title: "Apps Processed", value: "\(data.totalAppsProcessed)", subtext: "This period")
                }
                statCard(title: "Send-back Rate", value: String(format: "%.1f%%", data.sendBackRate), subtext: "Avg across officers")
            }
            
            // Full Width Horizontal Grouped Bar Chart
            VStack(alignment: .leading, spacing: 8) {
                SectionLabel(text: "Processed Applications Breakdown")
                    .padding(.leading, 4)
                
                VStack(alignment: .leading, spacing: 10) {
                    if chartPoints.isEmpty {
                        Text("No processed applications recorded in this period.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 30)
                            .frame(maxWidth: .infinity, alignment: .center)
                    } else {
                        Chart {
                            ForEach(chartPoints) { pt in
                                BarMark(
                                    x: .value("Count", pt.count),
                                    y: .value("Officer", pt.name)
                                )
                                .foregroundStyle(pt.color)
                            }
                        }
                        .frame(height: max(120, CGFloat(chartOfficers.count * 45)))
                        
                        // Custom legend
                        HStack(spacing: 16) {
                            legendItem(label: "Approved", color: .green)
                            legendItem(label: "Sent Back", color: .orange)
                            legendItem(label: "Rejected", color: .red)
                        }
                        .padding(.top, 4)
                    }
                }
                .padding()
                .background(Color(uiColor: .systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            
            // Leaderboard Table (Wrapped in a horizontal ScrollView to prevent text truncation on iOS)
            VStack(alignment: .leading, spacing: 8) {
                SectionLabel(text: "Officer Leaderboard")
                    .padding(.leading, 4)
                
                VStack(alignment: .leading, spacing: 12) {
                    if sortedOfficers.isEmpty {
                        Text("No active officers found for this branch.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 30)
                            .frame(maxWidth: .infinity, alignment: .center)
                    } else {
                        ScrollView(.horizontal, showsIndicators: true) {
                            VStack(alignment: .leading, spacing: 0) {
                                // Headers
                                HStack(spacing: 0) {
                                    headerCell(text: "Officer Name", column: .name).frame(width: 130, alignment: .leading)
                                    headerCell(text: "Assigned", column: .assigned).frame(width: 85, alignment: .trailing)
                                    headerCell(text: "Closed", column: .closed).frame(width: 75, alignment: .trailing)
                                    headerCell(text: "TAT (d)", column: .tat).frame(width: 80, alignment: .trailing)
                                    headerCell(text: "Appr %", column: .approval).frame(width: 80, alignment: .trailing)
                                    headerCell(text: "SB %", column: .sendBack).frame(width: 75, alignment: .trailing)
                                    Text("Status")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(.secondary)
                                        .frame(width: 85, alignment: .trailing)
                                }
                                .padding(.bottom, 8)
                                
                                Divider()
                                
                                ForEach(sortedOfficers) { off in
                                    HStack(spacing: 0) {
                                        Text(off.name)
                                            .font(.system(size: 14, weight: .medium))
                                            .frame(width: 130, alignment: .leading)
                                        
                                        Text("\(off.assigned)")
                                            .font(.system(size: 14))
                                            .frame(width: 85, alignment: .trailing)
                                        
                                        Text("\(off.closed)")
                                            .font(.system(size: 14))
                                            .frame(width: 75, alignment: .trailing)
                                        
                                        Text(String(format: "%.1f", off.avgTAT))
                                            .font(.system(size: 14))
                                            .frame(width: 80, alignment: .trailing)
                                        
                                        Text(String(format: "%.0f%%", off.approvalRate))
                                            .font(.system(size: 14, weight: .semibold))
                                            .frame(width: 80, alignment: .trailing)
                                        
                                        Text(String(format: "%.0f%%", off.sendBackRate))
                                            .font(.system(size: 14))
                                            .frame(width: 75, alignment: .trailing)
                                        
                                        // Badge Status
                                        statusBadge(tat: off.avgTAT, sbRate: off.sendBackRate)
                                            .frame(width: 85, alignment: .trailing)
                                    }
                                    .padding(.vertical, 10)
                                    
                                    if off.name != sortedOfficers.last?.name {
                                        Divider()
                                    }
                                }
                            }
                            .frame(minWidth: 600) // Ensure headers and columns align perfectly with minimum width
                        }
                    }
                }
                .padding()
                .background(Color(uiColor: .systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }
    
    private func statCard(title: String, value: String, subtext: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .font(.system(size: 18, weight: .bold))
            Text(subtext)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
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
                        .foregroundStyle(.black)
                }
            }
            .font(.system(size: 13, weight: .bold))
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
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(bg)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(bg.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}

#Preview {
    ScrollView {
        OfficerPerformanceReportView(data: OfficerPerformanceData(
            avgTAT: 4.0,
            totalAppsProcessed: 62,
            sendBackRate: 11.3,
            leaderboard: [
                OfficerLeaderboardRow(name: "Rahul Mehta", assigned: 28, closed: 24, avgTAT: 3.8, approvalRate: 75.0, sendBackRate: 8.3, approvedCount: 18, rejectedCount: 4, sentBackCount: 2, totalAmount: 22000000),
                OfficerLeaderboardRow(name: "Priya Singh", assigned: 22, closed: 18, avgTAT: 5.2, approvalRate: 68.5, sendBackRate: 22.2, approvedCount: 12, rejectedCount: 2, sentBackCount: 4, totalAmount: 18000000),
                OfficerLeaderboardRow(name: "Vikram Desai", assigned: 15, closed: 12, avgTAT: 4.1, approvalRate: 80.0, sendBackRate: 0.0, approvedCount: 9, rejectedCount: 3, sentBackCount: 0, totalAmount: 11000000),
                OfficerLeaderboardRow(name: "Neha Gupta", assigned: 8, closed: 8, avgTAT: 2.8, approvalRate: 87.5, sendBackRate: 12.5, approvedCount: 7, rejectedCount: 0, sentBackCount: 1, totalAmount: 8000000)
            ]
        ))
        .padding()
        .background(Color(uiColor: .secondarySystemBackground))
    }
}
