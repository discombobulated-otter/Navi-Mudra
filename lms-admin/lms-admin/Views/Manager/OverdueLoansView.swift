import SwiftUI

// MARK: - Local Overdue Loan Model (UI Only)
// A local struct used purely for UI display without modifying BankDataStore.

struct LocalOverdueLoan: Identifiable {
    var id = UUID()
    var borrowerName: String
    var loanType: String
    var amount: Double
    var emiAmount: Double
    var daysOverdue: Int
}

// MARK: - Overdue Loans View

struct OverdueLoansView: View {
    @Environment(\.dismiss) private var dismiss
    
    // Local state to simulate backend data
    @State private var overdueLoans: [LocalOverdueLoan] = [
        LocalOverdueLoan(borrowerName: "Rajesh Kumar", loanType: "Home Loan", amount: 2500000, emiAmount: 21500, daysOverdue: 45),
        LocalOverdueLoan(borrowerName: "Anita Sharma", loanType: "Auto Loan", amount: 800000, emiAmount: 18200, daysOverdue: 15),
        LocalOverdueLoan(borrowerName: "Sanjay Gupta", loanType: "Personal Loan", amount: 300000, emiAmount: 12400, daysOverdue: 5)
    ]
    
    var body: some View {
        ZStack {
            Color(red: 0.95, green: 0.93, blue: 0.99)
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 16) {
                    Text("These accounts have missed their scheduled EMI payments. Immediate follow-up is recommended.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                        .padding(.bottom, 10)
                        .padding(.top, 10)
                    
                    ForEach(overdueLoans) { loan in
                        overdueCard(for: loan)
                    }
                }
                .padding(.vertical)
            }
        }
        .navigationTitle("Overdue Loans")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    // MARK: - Overdue Card UI
    
    private func overdueCard(for loan: LocalOverdueLoan) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(loan.borrowerName)
                        .font(.title3)
                        .fontWeight(.bold)
                    Text(loan.loanType)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Spacer()
                
                // Overdue Badge
                HStack(spacing: 4) {
                    Image(systemName: "clock.fill")
                        .accessibilityHidden(true)
                    Text("\(loan.daysOverdue) Days")
                }
                .font(.caption)
                .fontWeight(.bold)
                .foregroundStyle(Color(red: 0.90, green: 0.20, blue: 0.15))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color(red: 0.90, green: 0.20, blue: 0.15).opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            
            Divider()
            
            HStack(spacing: 20) {
                metricColumn(
                    title: "Total Loan",
                    value: "₹\(formatAmount(loan.amount))"
                )
                
                metricColumn(
                    title: "Missed EMI",
                    value: "₹\(formatAmount(loan.emiAmount))"
                )
            }
            
            Button(action: {
                // Assign to officer action placeholder
            }) {
                HStack {
                    Image(systemName: "person.badge.plus")
                        .accessibilityHidden(true)
                    Text("Assign to Officer")
                }
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
        )
        .padding(.horizontal, 18)
    }
    
    private func metricColumn(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func formatAmount(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: amount)) ?? "\(Int(amount))"
    }
}

#Preview {
    OverdueLoansView()
}
