import SwiftUI
import Charts

struct DisbursementRevenueReportView: View {
    var viewModel: ManagerViewModel
    
    // Trend Data Model
    struct MonthlyTrend: Identifiable {
        let id = UUID()
        let month: String
        let amount: Double
    }
    
    // Loan Type Data Model
    struct ProductDisbursement: Identifiable {
        let id = UUID()
        let type: String
        let amount: Double
    }
    
    // Revenue Data Model
    struct RevenuePoint: Identifiable {
        let id = UUID()
        let month: String
        let type: String
        let amount: Double
    }
    
    // MTD metrics matching viewModel
    var totalDisbursedMTD: Double {
        viewModel.totalDisbursedAmount > 0 ? viewModel.totalDisbursedAmount : 4820000
    }
    
    // Realistic monthly trends (last 6 months)
    let monthlyTrends = [
        MonthlyTrend(month: "Dec", amount: 3200000),
        MonthlyTrend(month: "Jan", amount: 3800000),
        MonthlyTrend(month: "Feb", amount: 3500000),
        MonthlyTrend(month: "Mar", amount: 4200000),
        MonthlyTrend(month: "Apr", amount: 4500000),
        MonthlyTrend(month: "May", amount: 4820000)
    ]
    
    // Disbursement by product
    let productDisbursements = [
        ProductDisbursement(type: "Home", amount: 2800000),
        ProductDisbursement(type: "Business", amount: 1200000),
        ProductDisbursement(type: "Vehicle", amount: 500000),
        ProductDisbursement(type: "Personal", amount: 320000)
    ]
    
    // Revenue points (last 6 months, interest vs processing fees)
    let revenueData = [
        RevenuePoint(month: "Dec", type: "Interest", amount: 240000),
        RevenuePoint(month: "Dec", type: "Proc Fee", amount: 32000),
        RevenuePoint(month: "Jan", type: "Interest", amount: 285000),
        RevenuePoint(month: "Jan", type: "Proc Fee", amount: 38000),
        RevenuePoint(month: "Feb", type: "Interest", amount: 260000),
        RevenuePoint(month: "Feb", type: "Proc Fee", amount: 35000),
        RevenuePoint(month: "Mar", type: "Interest", amount: 315000),
        RevenuePoint(month: "Mar", type: "Proc Fee", amount: 42000),
        RevenuePoint(month: "Apr", type: "Interest", amount: 338000),
        RevenuePoint(month: "Apr", type: "Proc Fee", amount: 45000),
        RevenuePoint(month: "May", type: "Interest", amount: 362000),
        RevenuePoint(month: "May", type: "Proc Fee", amount: 48200)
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
                statCard(title: "Total Disbursed", value: formatCompactAmount(totalDisbursedMTD), color: .primary)
                statCard(title: "Pending", value: "3 • ₹12.5L", color: .orange)
                statCard(title: "Interest Rev", value: formatCompactAmount(362000), color: .primary)
                statCard(title: "MoM Growth", value: "+14.2%", color: .green)
            }
            
            // Vertical stack of full width charts
            VStack(spacing: 20) {
                // 1. Line Area Trend Chart
                VStack(alignment: .leading, spacing: 12) {
                    Text("Monthly Disbursement Trend")
                        .font(.headline)
                    
                    Chart {
                        ForEach(monthlyTrends) { item in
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
                .padding()
                .background(Color(uiColor: .systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                
                // 2. Disbursement by Loan Type (Vertical Bar Chart)
                VStack(alignment: .leading, spacing: 12) {
                    Text("Disbursement by Loan Type")
                        .font(.headline)
                    
                    Chart(productDisbursements) { item in
                        BarMark(
                            x: .value("Type", item.type),
                            y: .value("Amount", item.amount)
                        )
                        .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                    }
                    .frame(height: 160)
                }
                .padding()
                .background(Color(uiColor: .systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                
                // 3. Stacked Monthly Revenue Breakdown
                VStack(alignment: .leading, spacing: 12) {
                    Text("Monthly Revenue Breakdown")
                        .font(.headline)
                    
                    Chart(revenueData) { item in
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
                .padding()
                .background(Color(uiColor: .systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }
    
    private func statCard(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 15, weight: .bold))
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
        DisbursementRevenueReportView(viewModel: ManagerViewModel.preview())
            .padding()
            .background(Color(uiColor: .secondarySystemBackground))
    }
}
