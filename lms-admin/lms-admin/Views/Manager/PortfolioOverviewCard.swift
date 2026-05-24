import SwiftUI

// MARK: - Portfolio Overview Card
// The purple gradient card at the top of the Manager HomeScreen.
// Shows branch name, total disbursed amount, active loan count, and collection efficiency.

struct PortfolioOverviewCard: View {
    
    // Data values passed from the parent view
    let branchName: String
    let disbursedAmount: String
    let activeLoans: Int
    let collectionPercentage: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            
            // Top row: "PORTFOLIO OVERVIEW" label and bank icon
            HStack {
                Text("PORTFOLIO OVERVIEW")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .tracking(1.2) // Letter spacing for uppercase label
                    .foregroundStyle(.white.opacity(0.85))
                
                Spacer()
                
                // Bank building icon in top-right corner
                Image(systemName: "building.columns.fill")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.6))
            }
            
            // Branch name below the label
            Text("Branch: \(branchName)")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))
            
            // Bottom row: Three stat columns side by side
            HStack(spacing: 0) {
                
                // Stat 1: Disbursed Amount
                statColumn(value: disbursedAmount, label: "Disbursed")
                
                Spacer()
                
                // Stat 2: Active Loans count
                statColumn(value: "\(activeLoans)", label: "Active Loans")
                
                Spacer()
                
                // Stat 3: Collection efficiency percentage
                statColumn(value: collectionPercentage, label: "Collection")
            }
        }
        .padding(20)
        .background(
            // Purple gradient background matching the design
            LinearGradient(
                colors: [
                    Color(red: 0.48, green: 0.18, blue: 0.95),  // Deep purple
                    Color(red: 0.60, green: 0.35, blue: 0.98)   // Lighter purple
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.3), radius: 10, y: 5)
    }
    
    // MARK: - Stat Column Helper
    // Creates a vertical stack with a big value on top and a small label below
    
    private func statColumn(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(.white)
            
            Text(label)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.7))
        }
    }
}

// MARK: - Preview

#Preview {
    PortfolioOverviewCard(
        branchName: "Mumbai Central",
        disbursedAmount: "₹48.2L",
        activeLoans: 142,
        collectionPercentage: "94.3%"
    )
    .padding()
    .background(Color(uiColor: .systemGroupedBackground))
}
