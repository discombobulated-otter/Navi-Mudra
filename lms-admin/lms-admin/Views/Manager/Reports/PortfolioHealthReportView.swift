import SwiftUI
import Charts

struct PortfolioHealthReportView: View {
    var viewModel: ManagerViewModel
    
    // Donut chart data model
    struct RiskSegment: Identifiable {
        let id = UUID()
        let type: String
        let count: Int
        let amount: Double
        let color: Color
    }
    
    // Delinquency chart data model
    struct DelinquencyBucket: Identifiable {
        let id = UUID()
        let bucket: String
        let count: Int
        let amount: Double
        let color: Color
    }
    
    // Migration table data model
    struct MigrationRow: Identifiable {
        let id = UUID()
        let grade: String
        let lastMonth: Double
        let thisMonth: Double
        let change: Double
    }
    
    // Calculated values
    var activeLoansCount: Int {
        viewModel.activeLoansCount > 0 ? viewModel.activeLoansCount : 142
    }
    var totalOutstanding: Double {
        viewModel.totalDisbursedAmount > 0 ? viewModel.totalDisbursedAmount : 48200000
    }
    var npaRate: Double {
        viewModel.npaRatio > 0 ? viewModel.npaRatio : 2.4
    }
    var loansAtRisk: Int {
        viewModel.overdueLoansCount > 0 ? viewModel.overdueLoansCount : 5
    }
    
    let riskSegments = [
        RiskSegment(type: "Low Risk", count: 98, amount: 32000000, color: .green),
        RiskSegment(type: "Medium Risk", count: 34, amount: 12200000, color: .yellow),
        RiskSegment(type: "High Risk", count: 10, amount: 4000000, color: .red)
    ]
    
    let delinquencyBuckets = [
        DelinquencyBucket(bucket: "Current", count: 132, amount: 43200000, color: .green),
        DelinquencyBucket(bucket: "1-30 Days", count: 6, amount: 2400000, color: .yellow),
        DelinquencyBucket(bucket: "31-60 Days", count: 2, amount: 1500000, color: .orange),
        DelinquencyBucket(bucket: "61-90 Days", count: 1, amount: 700000, color: .red),
        DelinquencyBucket(bucket: "90+ Days", count: 1, amount: 400000, color: Color(red: 0.5, green: 0, blue: 0))
    ]
    
    let migrations = [
        MigrationRow(grade: "A", lastMonth: 34000000, thisMonth: 32000000, change: -2000000),
        MigrationRow(grade: "B", lastMonth: 10000000, thisMonth: 12200000, change: 2200000),
        MigrationRow(grade: "C", lastMonth: 3000000, thisMonth: 3200000, change: 200000),
        MigrationRow(grade: "D", lastMonth: 1200000, thisMonth: 800000, change: -400000)
    ]
    
    // Formatting helper
    private func formatCompactAmount(_ amount: Double) -> String {
        let absAmount = abs(amount)
        let sign = amount < 0 ? "-" : ""
        if absAmount >= 10_000_000 {
            return String(format: "%@₹%.2f Cr", sign, absAmount / 10_000_000)
        } else if absAmount >= 100_000 {
            return String(format: "%@₹%.2f L", sign, absAmount / 100_000)
        } else {
            return String(format: "%@₹%.0f", sign, absAmount)
        }
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // 2x2 Grid of Stat Cards
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                statCard(title: "Active Loans", value: "\(activeLoansCount)", color: .primary)
                statCard(title: "Outstanding", value: formatCompactAmount(totalOutstanding), color: .primary)
                statCard(title: "NPA Rate", value: String(format: "%.1f%%", npaRate), color: npaRate > 5.0 ? .red : .primary)
                statCard(title: "Loans at Risk", value: "\(loansAtRisk)", color: .orange)
            }
            
            // Vertical Stack of Charts (Portrait optimized)
            VStack(spacing: 20) {
                // 1. Delinquency Aging (Full Width)
                VStack(alignment: .leading, spacing: 12) {
                    Text("Delinquency Aging")
                        .font(.headline)
                    
                    Chart {
                        ForEach(delinquencyBuckets) { item in
                            BarMark(
                                x: .value("Count", item.count),
                                y: .value("Bucket", item.bucket)
                            )
                            .foregroundStyle(item.color)
                            .annotation(position: .trailing) {
                                Text("\(item.count)")
                                    .font(.caption2)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .chartXAxis(.hidden)
                    .chartYAxis {
                        AxisMarks(stroke: StrokeStyle(lineWidth: 0))
                    }
                    .frame(height: 160)
                }
                .padding()
                .background(Color(uiColor: .systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                
                // 2. Risk Distribution (Full Width - Donut Left, Legend Right)
				VStack(alignment: .leading, spacing: 12) {
                    Text("Risk Distribution")
                        .font(.headline)
                    
                    HStack(spacing: 100) {
                        ZStack {
                            Chart(riskSegments) { segment in
                                SectorMark(
                                    angle: .value("Amount", segment.amount),
                                    innerRadius: .ratio(0.65),
                                    angularInset: 2
                                )
                                .foregroundStyle(segment.color)
                            }
                            .frame(width: 120, height: 120)
                            
                            VStack(spacing: 2) {
                                Text("Portfolio")
                                    .font(.system(size: 8))
                                    .foregroundStyle(.secondary)
                                Text(formatCompactAmount(totalOutstanding))
                                    .font(.system(size: 10, weight: .bold))
								
                            }
                        }
//						.padding()
                        
                        // Legend List
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(riskSegments) { segment in
                                HStack(spacing: 8) {
                                    Circle()
                                        .fill(segment.color)
                                        .frame(width: 8, height: 8)
                                    
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(segment.type)
                                            .font(.caption)
                                            .fontWeight(.medium)
                                        Text("\(segment.count) Loans • \(String(format: "%.1f%%", (segment.amount / totalOutstanding) * 100))")
                                            .font(.system(size: 10))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
//						.padding()
                    }
                }
				.padding()
                .background(Color(uiColor: .systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
			}
			.frame(width: .infinity, height: 520)
            
            // Risk Migration Table (Compactly formatted)
            VStack(alignment: .leading, spacing: 12) {
                Text("Risk Migration Table")
                    .font(.headline)
                
                VStack(spacing: 0) {
                    // Header Row
                    HStack {
                        Text("Grade").frame(width: 50, alignment: .leading)
                        Spacer()
                        Text("Last Month").frame(width: 80, alignment: .trailing)
                        Spacer()
                        Text("This Month").frame(width: 80, alignment: .trailing)
                        Spacer()
                        Text("Change").frame(width: 80, alignment: .trailing)
                    }
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 8)
                    
                    Divider()
                    
                    ForEach(migrations) { row in
                        HStack {
                            Text("Grade \(row.grade)")
                                .font(.system(size: 12, weight: .medium))
                                .frame(width: 50, alignment: .leading)
                            
                            Spacer()
                            
                            Text(formatCompactAmount(row.lastMonth))
                                .font(.system(size: 12))
                                .frame(width: 80, alignment: .trailing)
                            
                            Spacer()
                            
                            Text(formatCompactAmount(row.thisMonth))
                                .font(.system(size: 12))
                                .frame(width: 80, alignment: .trailing)
                            
                            Spacer()
                            
                            Text(row.change > 0 ? "+\(formatCompactAmount(row.change))" : formatCompactAmount(row.change))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(row.change > 0 ? .red : .green)
                                .frame(width: 80, alignment: .trailing)
                        }
                        .padding(.vertical, 10)
                        
                        if row.grade != "D" {
                            Divider()
                        }
                    }
                }
            }
            .padding()
            .background(Color(uiColor: .systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
    
    private func statCard(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(uiColor: .systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.02), radius: 3, y: 1)
    }
}

#Preview {
    ScrollView {
        PortfolioHealthReportView(viewModel: ManagerViewModel.preview())
            .padding()
            .background(Color(uiColor: .secondarySystemBackground))
    }
}
