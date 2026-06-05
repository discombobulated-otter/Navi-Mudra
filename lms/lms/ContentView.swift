//
//  ContentView.swift
//  lms
//
//  Created by Kartik Kaushik on 19/05/26.
//


import SwiftUI

struct ContentView: View {

    @State var viewModel: BorrowerViewModel

    var body: some View {
        TabView {
            HomeView(viewModel: viewModel)
                .tabItem {
                    Label("Dashboard", systemImage: "square.grid.2x2")
                }
                .accessibilityHint("Goes to the main dashboard")
                .badge(viewModel.session.unreadNotificationCount)

            LoanView(viewModel: viewModel)
                .tabItem {
                    Label("Loan", systemImage: "indianrupeesign.circle.fill")
                }
                .accessibilityHint("Views your loan details and applications")

            HistoryView(viewModel: viewModel)
                .tabItem {
                    Label("History", systemImage: "clock.fill")
                }
                .accessibilityHint("Shows your past transactions and loan history")
        }
        .tint(AppTheme.Colors.primary)
    }
}

// MARK: - Previews
#Preview("Active Loan User") {
    ContentView(viewModel: .previewActiveLoanUser)
}

#Preview("New User — KYC Pending") {
    ContentView(viewModel: .previewNewUser)
}

#Preview("Application Under Review") {
    ContentView(viewModel: .previewUnderReview)
}

#Preview("KYC Reupload Required") {
    ContentView(viewModel: .previewKYCReupload)
}

#Preview("Multiple Loans — Full History") {
    ContentView(viewModel: .previewMultiLoan)
}
