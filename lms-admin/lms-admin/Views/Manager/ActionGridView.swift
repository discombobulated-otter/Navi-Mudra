//import SwiftUI
//
//// MARK: - Action Grid View
//// A 2×2 grid of action buttons for the manager's quick actions.
//// Each button has a colored icon circle and a label underneath.
//// The "Pending Approvals" card navigates to the PendingApprovalsView.
//
//struct ActionGridView: View {
//    
//    // The view model — needed to pass data to the Pending Approvals screen
//    @State var viewModel: ManagerViewModel
//    
//    var body: some View {
//        // Two rows, each with two action cards
//        VStack(spacing: 14) {
//            
//            // Row 1: Pending Approvals (navigable) and Portfolio Report
//            HStack(spacing: 14) {
//                
//                // Pending Approvals — tapping navigates to the approvals list
//                NavigationLink(destination: PendingApprovalsView(viewModel: viewModel)) {
//                    ActionCardLabel(
//                        title: "Pending\nApprovals",
//                        iconName: "doc.text.fill",
//                        iconColor: Color(red: 0.85, green: 0.55, blue: 0.0),     // Orange
//                        backgroundColor: Color(red: 0.85, green: 0.55, blue: 0.0).opacity(0.12)
//                    )
//                }
//                
//                // Portfolio Report — tapping navigates to the portfolio dashboard
//                NavigationLink(destination: PortfolioReportView(viewModel: viewModel)) {
//                    ActionCardLabel(
//                        title: "Portfolio\nReport",
//                        iconName: "chart.bar.fill",
//                        iconColor: Color(red: 0.18, green: 0.55, blue: 0.85),     // Blue
//                        backgroundColor: Color(red: 0.18, green: 0.55, blue: 0.85).opacity(0.12)
//                    )
//                }
//            }
//            
//            // Row 2: Officer View and Export Report
//            HStack(spacing: 14) {
//                // Officer View — tapping navigates to the officers list
//                NavigationLink(destination: OfficerView(viewModel: viewModel)) {
//                    ActionCardLabel(
//                        title: "Officer\nView",
//                        iconName: "person.2.fill",
//                        iconColor: Color(red: 0.18, green: 0.75, blue: 0.65),     // Teal
//                        backgroundColor: Color(red: 0.18, green: 0.75, blue: 0.65).opacity(0.12)
//                    )
//                }
//                
//                // Export Report — tapping navigates to the reports screen
//                NavigationLink(destination: ReportsView()) {
//                    ActionCardLabel(
//                        title: "Export\nReport",
//                        iconName: "square.and.arrow.up.fill",
//                        iconColor: Color(red: 0.85, green: 0.30, blue: 0.35),     // Red-pink
//                        backgroundColor: Color(red: 0.85, green: 0.30, blue: 0.35).opacity(0.12)
//                    )
//                }
//            }
//            
//            // Row 3: Simulate Borrower Submission (Testing Tool)
//            HStack(spacing: 14) {
//                Button(action: {
//                    if let officer = viewModel.officersUnderManager.first {
//                        viewModel.simulateBorrowerSubmission(for: officer.id)
//                    }
//                }) {
//                    ActionCardLabel(
//                        title: "Simulate\nBorrower",
//                        iconName: "plus.circle.fill",
//                        iconColor: Color(red: 0.18, green: 0.75, blue: 0.35),     // Green
//                        backgroundColor: Color(red: 0.18, green: 0.75, blue: 0.35).opacity(0.12)
//                    )
//                }
//                .buttonStyle(.plain)
//                
//                Spacer() // Keeps the button on the left side of the grid
//            }
//        }
//    }
//}
//
//// MARK: - Action Card Label
//// A non-interactive card layout used inside NavigationLink.
//// Same visual design as ActionCard but without the Button wrapper.
//
//struct ActionCardLabel: View {
//    
//    let title: String
//    let iconName: String
//    let iconColor: Color
//    let backgroundColor: Color
//    
//    var body: some View {
//        VStack(alignment: .leading, spacing: 14) {
//            
//            // Icon inside a colored rounded rectangle
//            ZStack {
//                RoundedRectangle(cornerRadius: 14)
//                    .fill(backgroundColor)
//                    .frame(width: 48, height: 48)
//                
//                Image(systemName: iconName)
//                    .font(.title3)
//                    .foregroundStyle(iconColor)
//            }
//            
//            // Card title text
//            Text(title)
//                .font(.subheadline)
//                .fontWeight(.semibold)
//                .foregroundStyle(.primary)
//                .multilineTextAlignment(.leading)
//                .lineLimit(2)
//                .fixedSize(horizontal: false, vertical: true)
//        }
//        .frame(maxWidth: .infinity, alignment: .leading)
//        .padding(18)
//        .background(
//            RoundedRectangle(cornerRadius: 20)
//                .fill(Color(uiColor: .systemBackground))
//                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
//        )
//        .overlay(
//            RoundedRectangle(cornerRadius: 20)
//                .stroke(Color(uiColor: .systemGray5), lineWidth: 1)
//        )
//    }
//}
//
//// MARK: - Single Action Card
//// One card in the 2×2 grid — has a colored icon circle and a label.
//// Used for cards that don't navigate yet (Portfolio Report, Officer View, Export Report).
//
//struct ActionCard: View {
//    
//    let title: String           // Card label, e.g. "Pending\nApprovals"
//    let iconName: String        // SF Symbol name for the icon
//    let iconColor: Color        // Color of the icon
//    let backgroundColor: Color  // Light tinted background for the icon circle
//    
//    var body: some View {
//        Button(action: {
//            // Action placeholder — will be connected later
//        }) {
//            VStack(alignment: .leading, spacing: 14) {
//                
//                // Icon inside a colored circle
//                ZStack {
//                    RoundedRectangle(cornerRadius: 14)
//                        .fill(backgroundColor)
//                        .frame(width: 48, height: 48)
//                    
//                    Image(systemName: iconName)
//                        .font(.title3)
//                        .foregroundStyle(iconColor)
//                }
//                
//                // Card title text
//                Text(title)
//                    .font(.subheadline)
//                    .fontWeight(.semibold)
//                    .foregroundStyle(.primary)
//                    .multilineTextAlignment(.leading)
//                    .lineLimit(2)
//                    .fixedSize(horizontal: false, vertical: true)
//            }
//            .frame(maxWidth: .infinity, alignment: .leading)
//            .padding(18)
//            .background(
//                RoundedRectangle(cornerRadius: 20)
//                    .fill(Color(uiColor: .systemBackground))
//                    .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
//            )
//            .overlay(
//                RoundedRectangle(cornerRadius: 20)
//                    .stroke(Color(uiColor: .systemGray5), lineWidth: 1)
//            )
//        }
//        .buttonStyle(.plain) // Remove default button highlight
//    }
//}
//
//// MARK: - Preview
//
//#Preview {
//    NavigationStack {
//        ActionGridView(viewModel: ManagerViewModel.preview())
//            .padding()
//            .background(Color(uiColor: .systemGroupedBackground))
//    }
//}
