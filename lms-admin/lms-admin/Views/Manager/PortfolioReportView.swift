import SwiftUI

// MARK: - Portfolio Report View
// Displays portfolio-level dashboards including total disbursements,
// collection efficiency, NPA ratio, and active loan metrics.

struct PortfolioReportView: View {
    @Environment(\.dismiss) private var dismiss
    
    // Uses the existing ManagerViewModel which already contains branch analytics
    @State var viewModel: ManagerViewModel
    
    var body: some View {
        VStack(spacing: 0) {
            
            // MARK: - Navigation Header
            headerBar
            
            ScrollView {
                VStack(spacing: 20) {
                    
                    // Main overview card (Disbursements & Active Loans)
                    overviewCard
                    
                    // Efficiency & Risk metrics
                    HStack(spacing: 16) {
                        metricCard(
                            title: "Collection Efficiency",
                            value: viewModel.collectionText,
                            subtitle: "Target: 95%",
                            icon: "chart.line.uptrend.xyaxis",
                            color: Color(red: 0.18, green: 0.75, blue: 0.35)
                        )
                        
                        metricCard(
                            title: "NPA Ratio",
                            value: viewModel.npaRatioText,
                            subtitle: "Limit: 5.0%",
                            icon: "exclamationmark.triangle.fill",
                            color: viewModel.npaStatus.color
                        )
                    }
                    
                    // Daily Operations summary
                    operationsCard
                    
                }
                .padding(18)
                .padding(.bottom, 30)
            }
        }
        .background(
            Color(red: 0.95, green: 0.93, blue: 0.99)
                .ignoresSafeArea()
        )
        .toolbar(.hidden, for: .navigationBar)
    }
    
    // MARK: - Header
    
    private var headerBar: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "chevron.left")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundStyle(.black)
            }
            
            Spacer()
            
            Text("Portfolio Report")
                .font(.title3)
                .fontWeight(.bold)
            
            Spacer()
            
            // Invisible placeholder for center alignment
            Image(systemName: "chevron.left").opacity(0)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
    }
    
    // MARK: - Overview Card
    
    private var overviewCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("TOTAL PORTFOLIO")
                .font(.caption)
                .fontWeight(.bold)
                .tracking(1.0)
                .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
            
            HStack {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Total Disbursements")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    Text(viewModel.disbursedAmountText)
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(.primary)
                }
                
                Spacer()
                
                ZStack {
                    Circle()
                        .fill(Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.1))
                        .frame(width: 60, height: 60)
                    
                    Image(systemName: "indianrupesign.circle.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                }
            }
            
            Divider()
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Active Loans")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(viewModel.activeLoansCount)")
                        .font(.headline)
                        .foregroundStyle(.primary)
                }
                
                Spacer()
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Overdue")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("\(viewModel.overdueLoansCount)")
                        .font(.headline)
                        .foregroundStyle(viewModel.hasOverdueLoans ? .red : .primary)
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 10, y: 3)
        )
    }
    
    // MARK: - Standard Metric Card
    
    private func metricCard(title: String, value: String, subtitle: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 40, height: 40)
                
                Image(systemName: icon)
                    .font(.body)
                    .foregroundStyle(color)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(.primary)
                
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 10, y: 3)
        )
    }
    
    // MARK: - Operations Card
    
    private var operationsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("DAILY OPERATIONS")
                .font(.caption)
                .fontWeight(.bold)
                .tracking(1.0)
                .foregroundStyle(.secondary)
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Due Today")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    Text(viewModel.dueTodayText)
                        .font(.headline)
                        .foregroundStyle(.primary)
                }
                
                Spacer()
                

            }
            
            Divider()
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Pending Approvals")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    Text("\(viewModel.pendingApprovalsCount)")
                        .font(.headline)
                        .foregroundStyle(.primary)
                }
                
                Spacer()
                

            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 10, y: 3)
        )
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        PortfolioReportView(viewModel: ManagerViewModel.preview())
    }
}
