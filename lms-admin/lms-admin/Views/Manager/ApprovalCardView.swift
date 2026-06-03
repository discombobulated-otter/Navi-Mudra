import SwiftUI

// MARK: - Approval Card View
// Displays one pending approval application as a card.
// Shows borrower info, loan details, officer recommendation,
// risk level, and action buttons (Reject, Approve, Send Back).

struct ApprovalCardView: View {
    
    // The approval item data to display
    let item: PendingApprovalItem
    
    // Whether to show the action buttons
    var showActions: Bool = true
    
    // Action callbacks — connected by the parent view
    var onApprove: () -> Void = {}
    var onReject: () -> Void = {}
    var onSendBack: () -> Void = {}
    
    @State private var showingApproveAlert = false
    @State private var showingRejectAlert = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            
            // MARK: - Top Section: Borrower info + loan type badge
            topSection
                .padding(.horizontal, 18)
                .padding(.top, 18)
                .padding(.bottom, 14)
            
            // MARK: - Amount Section: Big INR amount
            Text(ManagerViewModel.formatIndianAmount(item.requestedAmount))
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(.primary)
                .padding(.horizontal, 18)
                .padding(.bottom, 10)
            
            // MARK: - Officer + Date Row
            officerDateRow
                .padding(.horizontal, 18)
                .padding(.bottom, 14)
            
            if showActions {
                // Thin divider line
                Divider()
                    .padding(.horizontal, 18)
                
                // MARK: - Action Buttons: Reject, Approve
                actionButtons
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                    .padding(.bottom, 16)
            } else {
                Spacer()
                    .frame(height: 16)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.05), radius: 10, y: 3)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color(uiColor: .systemGray5), lineWidth: 1)
        )
    }
    
    // MARK: - Top Section
    // Avatar with initials, name, application code, and loan type badge
    
    private var topSection: some View {
        HStack(alignment: .top) {
            
            // Purple avatar circle with borrower initials
            ZStack {
                Circle()
                    .fill(Color(red: 0.48, green: 0.18, blue: 0.95))
                    .frame(width: 44, height: 44)
                
                Text(item.borrowerInitials)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
            }
            
            // Name and application code
            VStack(alignment: .leading, spacing: 3) {
                Text(item.borrowerName)
                    .font(.headline)
                    .foregroundStyle(.primary)
                
                Text(item.applicationCode)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            // Loan type badge (e.g. "HOME LOAN")
            Text(item.loanType)
                .font(.system(size: 10, weight: .bold))
                .tracking(0.3)
                .foregroundStyle(Color(red: 0.18, green: 0.55, blue: 0.25))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color(red: 0.18, green: 0.55, blue: 0.25).opacity(0.4), lineWidth: 1)
                )
        }
    }
    
    // MARK: - Officer + Date Row
    
    private var officerDateRow: some View {
        HStack {
            let label = (item.status == "disbursed" || item.status == "approved") 
                ? "Approved by" 
                : "Officer"
            
            Text("\(label): \(item.officerName)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Spacer()
            
            Text("Requested: \(formattedDate)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
    
    // MARK: - Action Buttons
    // Reject (outlined) and Approve (filled) buttons side by side
    
    private var actionButtons: some View {
        Group {
            if item.status == "disbursed" || item.status == "approved" {
                // Disbursed/Approved — green badge
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Approved")
                        .fontWeight(.semibold)
                }
                .font(.subheadline)
                .foregroundStyle(Color(red: 0.13, green: 0.7, blue: 0.45))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 25)
                        .fill(Color(red: 0.13, green: 0.7, blue: 0.45).opacity(0.1))
                )

            } else if item.status == "rejected" {
                // Rejected — red badge
                HStack {
                    Image(systemName: "xmark.circle.fill")
                    Text("Rejected")
                        .fontWeight(.semibold)
                }
                .font(.subheadline)
                .foregroundStyle(Color.red)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 25)
                        .fill(Color.red.opacity(0.08))
                )

            } else {
                // Pending / submitted / escalated / under_review — show Reject + Approve
                HStack(spacing: 14) {
                    Button(action: { showingRejectAlert = true }) {
                        Text("Reject")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 25)
                                    .stroke(Color(red: 0.48, green: 0.18, blue: 0.95), lineWidth: 1.5)
                            )
                    }
                    .alert("Reject Application", isPresented: $showingRejectAlert) {
                        Button("Cancel", role: .cancel) { }
                        Button("Reject", role: .destructive) { onReject() }
                    } message: {
                        Text("Are you sure you want to reject this application? This action cannot be undone.")
                    }

                    Button(action: { showingApproveAlert = true }) {
                        Text("Approve")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 25)
                                    .fill(Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.1))
                            )
                    }
                    .alert("Approve Application", isPresented: $showingApproveAlert) {
                        Button("Cancel", role: .cancel) { }
                        Button("Approve") { onApprove() }
                    } message: {
                        Text("Are you sure you want to approve this application?")
                    }
                }
            }
        }
    }

    
    // MARK: - Helpers
    
    // Format the date as "24 Oct"
    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM"
        return formatter.string(from: item.requestedDate)
    }
    
    // Pick color based on risk level
    private var riskColor: Color {
        switch item.riskLevel {
        case "Low":
            return Color(red: 0.18, green: 0.75, blue: 0.35)  // Green
        case "Medium":
            return Color(red: 0.85, green: 0.55, blue: 0.0)   // Orange
        case "High", "Very High":
            return Color(red: 0.90, green: 0.20, blue: 0.15)  // Red
        default:
            return .secondary
        }
    }
}

// MARK: - Preview

#Preview {
    ApprovalCardView(item: PendingApprovalItem(
        id: UUID(),
        borrowerName: "Sanjay Kumar",
        borrowerInitials: "SK",
        applicationCode: "LMS-2024-0841",
        loanType: "HOME LOAN",
        requestedAmount: 1_250_000,
        officerName: "Rahul Mehta",
        isRecommended: true,
        requestedDate: Date(),
        riskLevel: "Medium",
        isEscalated: false,
        isHighRisk: false,
        isRejected: false,
        status: "completed"
    ))
    .padding()
    .background(Color(red: 0.95, green: 0.93, blue: 0.99))
}
