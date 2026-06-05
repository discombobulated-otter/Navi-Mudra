// HomeView.swift
// lms
//
// Changes vs previous version:
//   1. FeaturesGrid section removed entirely.
//   2. LoanSlidingCards added directly below the Hero card — horizontal
//      scrolling cards, one per active loan, referencing the design from
//      the escalated-for-sign-off card pattern.

import SwiftUI

struct HomeView: View {

    var viewModel: BorrowerViewModel

    @State private var showNotifications = false
    @State private var showProfile       = false
    @State private var showLoanDetail    = false
    @State private var showKYCForm       = false
    @State private var selectedAppToCorrect: LoanApplication? = nil

    private var session:    BorrowerSession  { viewModel.session }
    private var profile:    BorrowerProfile? { session.profile }
    private var activeLoan: ActiveLoan?      { session.activeLoans.first(where: { $0.loanStatus == .active }) }
    private var kycStatus:  KYCProfileStatus { session.kycProfile?.overallStatus ?? .pending }

    private var underReviewApplication: LoanApplication? {
        session.applications.first {
            if $0.status == .rejected && ($0.remarks ?? "").contains("[DISMISSED]") {
                return false
            }
            return $0.status == .underReview ||
            $0.status == .submitted ||
            $0.status == .escalated ||
            $0.status == .approved ||
            $0.status == .rejected ||
            ($0.status == .draft && !($0.officerRemarks ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {

                    // Greeting Header
                    VStack(alignment: .leading, spacing: 1) {
                        Text(greetingText)
                            .font(.footnote)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                        Text("\(profile?.firstName ?? "") \(profile?.lastName ?? "")")
                            .font(.title2.bold())
                            .foregroundColor(AppTheme.Colors.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    .padding(.top, 16)
                    .padding(.bottom, 4)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(greetingText) \(profile?.firstName ?? "") \(profile?.lastName ?? "")")

                    // ── Hero card
                    HeroCard(session: session)

                    // ── Consolidated EMI & Payments Section
                    if !session.activeLoans.filter({ $0.loanStatus == .active }).isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionLabel(text: "EMI & Payments")
                            
                            // ── Overdue EMI warning banner
                            if let loan = activeLoan {
                                let overdueEMIs = loan.emiSchedule.filter { $0.status == .overdue }
                                if !overdueEMIs.isEmpty {
                                    OverdueEMIBanner(
                                        count:       overdueEMIs.count,
                                        totalAmount: overdueEMIs.reduce(0) { $0 + $1.amount + $1.lateFee }
                                    )
                                }
                            }
                            
                            // ── Next EMI due card (primary loan)
                            if let loan = activeLoan, let next = loan.nextDueEMI {
                                NextEMICard(emi: next, loanId: loan.id, viewModel: viewModel)
                            }
                            
                            // ── EMIPills progress section (overall)
                            let activeLoans = session.activeLoans.filter { $0.loanStatus == .active }
                            let totalPaid = activeLoans.reduce(0) { $0 + $1.totalEMIsPaid }
                            let totalSchedule = activeLoans.reduce(0) { $0 + $1.emiSchedule.count }
                            EMIPill(totalEMIsPaid: totalPaid, totalEMIs: totalSchedule)
                        }
                    }

                    // ── Horizontal loan cards (replaces Features section)
                    // Shows one card per active loan. Scrolls horizontally
                    // so multiple loans peek at the edge.
                    LoanSlidingCards(
                        session:   session,
                        onTapLoan: { _ in showLoanDetail = true }
                    )

                    // ── Application under review tracker
                    if let underReviewApp = underReviewApplication {
                        ApplicationTrackerCard(application: underReviewApp, viewModel: viewModel) {
                            selectedAppToCorrect = underReviewApp
                        }
                    }

                    // ── Setup progress (new user, onboarding incomplete)
                    if !session.isOnboardingComplete {
                        if kycStatus == .submitted {
                            SetupProgressCard(session: session)
                        } else {
                            Button { showKYCForm = true } label: {
                                SetupProgressCard(session: session)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // ── KYC status banners
                    switch kycStatus {
                    case .pending:
                        Button { showKYCForm = true } label: {
                            KYCStatusBanner(status: .pending)
                        }
                        .buttonStyle(.plain)

                    case .submitted:
                        // Static banner, no Button wrapper to prevent reopening KYCFormView
                        KYCStatusBanner(status: .submitted)

                    case .reuploadRequired:
                        Button { showKYCForm = true } label: {
                            KYCStatusBanner(status: .reuploadRequired)
                        }
                        .buttonStyle(.plain)

                    case .rejected:
                        Button { showKYCForm = true } label: {
                            KYCStatusBanner(status: .rejected)
                        }
                        .buttonStyle(.plain)

                    default:
                        EmptyView()
                    }

                    // ── In-progress application status cards
                    VStack(spacing: 12) {
                        ForEach(session.currentApplications.filter { $0.id != underReviewApplication?.id }) { app in
                            if app.status == .draft {
                                Button {
                                    selectedAppToCorrect = app
                                } label: {
                                    ApplicationStatusCard(application: app)
                                }
                                .buttonStyle(.plain)
                            } else {
                                ApplicationStatusCard(application: app)
                            }
                        }
                    }

                    // NOTE: FeaturesGrid removed as requested.
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 16) {
                        Button {
                            showNotifications = true
                        } label: {
                            Image(systemName: "bell.fill")
                                .foregroundColor(AppTheme.Colors.textPrimary)
                        }
                        .accessibilityLabel("Notifications")
                        
                        Button {
                            showProfile = true
                        } label: {
                            Image(systemName: "person.circle")
                                .font(.system(size: 20))
                                .foregroundColor(AppTheme.Colors.textPrimary)
                        }
                        .accessibilityLabel("Profile")
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(AppTheme.Colors.surface)
                    .clipShape(Capsule())
                }
            }
            .navigationDestination(isPresented: $showLoanDetail) {
                LoanDetailView(viewModel: viewModel)
            }
            .navigationDestination(isPresented: $showNotifications) {
                NotificationsView(viewModel: viewModel)
            }
            .navigationDestination(isPresented: $showProfile) {
                ProfileView(viewModel: viewModel)
            }
            .navigationDestination(isPresented: $showKYCForm) {
                KYCFormView(viewModel: viewModel)
            }
            .navigationDestination(for: UUID.self) { loanId in
                IndividualLoanDetailedView(loanId: loanId, viewModel: viewModel)
            }
            .fullScreenCover(item: $selectedAppToCorrect) { app in
                // Look in both the network-fetched list and the datastore
                let product = viewModel.loanProducts.first(where: { $0.id == app.loanProductId })
                    ?? viewModel.dataStore.products.first(where: { $0.id == app.loanProductId })
                if let product = product {
                    NavigationStack {
                        LoanApplicationFlowView(product: product, existingApplication: app)
                    }
                    .environment(viewModel)
                } else {
                    // Product not loaded yet — show a loading state and fetch
                    LoadingApplicationCover(viewModel: viewModel)
                }
            }
            .navigationTitle("Dashboard")
            .toolbarTitleDisplayMode(.inlineLarge)
            .task {
                guard !viewModel.hasLoadedHome else { return }
                await viewModel.refreshHome()
            }
            .refreshable {
                await viewModel.refreshHome()
            }
        }
    }

    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:  return "Good Morning,"
        case 12..<17: return "Good Afternoon,"
        default:      return "Good Evening,"
        }
    }
}

//// MARK: - Previews
//#Preview("New User — KYC Pending")   { HomeView(viewModel: .previewNewUser) }
//#Preview("Active Loan User")         { HomeView(viewModel: .previewActiveLoanUser) }
//#Preview("Application Under Review") { HomeView(viewModel: .previewUnderReview) }
//#Preview("KYC Reupload Required")    { HomeView(viewModel: .previewKYCReupload) }
//#Preview("Multiple Loans")           { HomeView(viewModel: .previewMultiLoan) }

// MARK: - Loading cover shown when the loan product hasn't been fetched yet
private struct LoadingApplicationCover: View {
    var viewModel: BorrowerViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            AppTheme.Colors.background.ignoresSafeArea()
            VStack(spacing: 20) {
                ProgressView()
                    .scaleEffect(1.4)
                Text("Loading your application…")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                Button("Cancel") { dismiss() }
                    .font(.footnote.bold())
                    .foregroundStyle(AppTheme.Colors.danger)
            }
        }
        .task { await viewModel.fetchLoanProducts() }
    }
}
