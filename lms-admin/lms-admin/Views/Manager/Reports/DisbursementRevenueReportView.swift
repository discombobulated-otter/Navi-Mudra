import SwiftUI
import Charts

struct DisbursementRevenueReportView: View {
    let data: DisbursementRevenueData
    
    // Revenue Data Model
    struct RevenuePoint: Identifiable {
        let id = UUID()
        let month: String
        let type: String
        let amount: Double
    }
    
    // Flattened revenue data points computed dynamically from trends
    var revenuePoints: [RevenuePoint] {
        var points: [RevenuePoint] = []
        for trend in data.monthlyTrends {
            points.append(RevenuePoint(month: trend.month, type: "Interest", amount: trend.interest))
            points.append(RevenuePoint(month: trend.month, type: "Proc Fee", amount: trend.fees))
        }
        return points
    }
    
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
                statCard(title: "Total Disbursed", value: formatCompactAmount(data.disbursedThisMonth), color: .primary)
                statCard(title: "MTD Target Achieved", value: String(format: "%.0f%%", data.targetAchievementMTD), color: data.targetAchievementMTD >= 80 ? .green : .orange)
                statCard(title: "Interest Yield MTD", value: formatCompactAmount(data.expectedInterestRevenue), color: .primary)
                statCard(title: "MoM Growth", value: String(format: "%@%.1f%%", data.momGrowth >= 0 ? "+" : "", data.momGrowth), color: data.momGrowth >= 0 ? .green : .red)
            }
            
            // 1. Line Area Trend Chart
            VStack(alignment: .leading, spacing: 8) {
                SectionLabel(text: "Monthly Disbursement Trend")
                    .padding(.leading, 4)
                
                VStack {
                    if data.monthlyTrends.isEmpty {
                        Text("No trends available.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 30)
                            .frame(maxWidth: .infinity, alignment: .center)
                    } else {
                        Chart {
                            ForEach(data.monthlyTrends) { item in
                                AreaMark(
                                    x: .value("Month", item.month),
                                    y: .value("Amount", item.amount)
                                )
                                .foregroundStyle(Color(red: 0.18, green: 0.75, blue: 0.35).opacity(0.15))
                                
                                LineMark(
                                    x: .value("Month", item.month),
                                    y: .value("Amount", item.amount)
                                )
                                .foregroundStyle(Color(red: 0.18, green: 0.75, blue: 0.35))
                            }
                        }
                        .chartLegend(.hidden)
                        .frame(height: 160)
                    }
                }
                .padding()
                .background(Color(uiColor: .systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 20))
            }
            
            // 2. Disbursement by Loan Type (Vertical Bar Chart)
            VStack(alignment: .leading, spacing: 8) {
                SectionLabel(text: "Disbursement by Loan Type")
                    .padding(.leading, 4)
                
                VStack {
                    if data.typeBreakdown.isEmpty {
                        Text("No product breakdowns available.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 30)
                            .frame(maxWidth: .infinity, alignment: .center)
                    } else {
                        Chart(data.typeBreakdown) { item in
                            BarMark(
                                x: .value("Type", item.type),
                                y: .value("Amount", item.amount)
                            )
                            .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                        }
                        .frame(height: 160)
                    }
                }
                .padding()
                .background(Color(uiColor: .systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 20))
            }
            
            // 3. Stacked Monthly Revenue Breakdown
            VStack(alignment: .leading, spacing: 8) {
                SectionLabel(text: "Monthly Revenue Breakdown")
                    .padding(.leading, 4)
                
                VStack {
                    if revenuePoints.isEmpty {
                        Text("No monthly revenue available.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 30)
                            .frame(maxWidth: .infinity, alignment: .center)
                    } else {
                        Chart(revenuePoints) { item in
                            BarMark(
                                x: .value("Month", item.month),
                                y: .value("Revenue", item.amount)
                            )
                            .foregroundStyle(by: .value("Type", item.type))
                        }
                        .frame(height: 180)
                        .chartForegroundStyleScale([
                            "Interest": Color(red: 0.48, green: 0.18, blue: 0.95),
                            "Proc Fee": Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.4)
                        ])
                    }
                }
                .padding()
                .background(Color(uiColor: .systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 20))
            }
        }
    }
    
    private func statCard(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(uiColor: .systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.02), radius: 3, y: 1)
    }
}

#Preview {
    ScrollView {
        DisbursementRevenueReportView(data: DisbursementRevenueData(
            disbursedThisMonth: 4820000,
            targetAchievementMTD: 76.0,
            expectedInterestRevenue: 362000,
            momGrowth: 14.2,
            monthlyTrends: [
                MonthlyTrendRow(month: "Dec", amount: 3200000, interest: 240000, fees: 32000),
                MonthlyTrendRow(month: "Jan", amount: 3800000, interest: 285000, fees: 38000),
                MonthlyTrendRow(month: "Feb", amount: 3500000, interest: 260000, fees: 35000),
                MonthlyTrendRow(month: "Mar", amount: 4200000, interest: 315000, fees: 42000),
                MonthlyTrendRow(month: "Apr", amount: 4500000, interest: 338000, fees: 45000),
                MonthlyTrendRow(month: "May", amount: 4820000, interest: 362000, fees: 48200)
            ],
            typeBreakdown: [
                TypeBreakdownRow(type: "HOME LOAN", amount: 2800000),
                TypeBreakdownRow(type: "BUSINESS LOAN", amount: 1200000),
                TypeBreakdownRow(type: "VEHICLE LOAN", amount: 500000),
                TypeBreakdownRow(type: "PERSONAL LOAN", amount: 320000)
            ]
        ))
        .padding()
        .background(Color(uiColor: .secondarySystemBackground))
    }
}
