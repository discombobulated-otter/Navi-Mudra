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

    private var session:    BorrowerSession  { viewModel.session }
    private var profile:    BorrowerProfile? { session.profile }
    private var activeLoan: ActiveLoan?      { session.activeLoans.first(where: { $0.loanStatus == .active }) }
    private var kycStatus:  KYCProfileStatus { session.kycProfile?.overallStatus ?? .pending }

    private var underReviewApplication: LoanApplication? {
        session.applications.first { $0.status == .underReview }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {

                    // Greeting Header
                    VStack(alignment: .leading, spacing: 1) {
                        Text(greetingText)
                            .font(.system(size: 13, weight: .regular))
                            .foregroundColor(AppTheme.Colors.textSecondary)
                        Text("\(profile?.firstName ?? "") \(profile?.lastName ?? "")")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(AppTheme.Colors.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    .padding(.top, 16)
                    .padding(.bottom, 4)

                    // ── Hero card — tappable, opens LoanDetailView
                    Button { showLoanDetail = true } label: {
                        HeroCard(session: session)
                    }
                    .buttonStyle(.plain)

                    // ── EMIPills progress section (overall)
                    if !session.activeLoans.filter({ $0.loanStatus == .active }).isEmpty {
                        let activeLoans = session.activeLoans.filter { $0.loanStatus == .active }
                        let totalPaid = activeLoans.reduce(0) { $0 + $1.totalEMIsPaid }
                        let totalSchedule = activeLoans.reduce(0) { $0 + $1.emiSchedule.count }
                        EMIPill(totalEMIsPaid: totalPaid, totalEMIs: totalSchedule)
                    }

                    // ── Horizontal loan cards (replaces Features section)
                    // Shows one card per active loan. Scrolls horizontally
                    // so multiple loans peek at the edge.
                    LoanSlidingCards(
                        session:   session,
                        onTapLoan: { _ in showLoanDetail = true }
                    )

                    // ── Next EMI due card (primary loan)
                    if let loan = activeLoan, let next = loan.nextDueEMI {
                        NextEMICard(emi: next)
                    }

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

                    // ── Application under review tracker
                    if let underReviewApp = underReviewApplication {
                        ApplicationTrackerCard(application: underReviewApp)
                    }

                    // ── Setup progress (new user, onboarding incomplete)
                    if !session.isOnboardingComplete {
                        Button { showKYCForm = true } label: {
                            SetupProgressCard(session: session)
                        }
                        .buttonStyle(.plain)
                    }

                    // ── KYC status banners
                    switch kycStatus {
                    case .pending, .submitted:
                        Button { showKYCForm = true } label: {
                            KYCStatusBanner(status: .pending)
                        }
                        .buttonStyle(.plain)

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

                    // ── In-progress application status card
                    if let app = session.currentApplication {
                        ApplicationStatusCard(application: app)
                    }

                    // NOTE: FeaturesGrid removed as requested.
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNotifications = true
                    } label: {
                        Image(systemName: "bell")
                            .font(.system(size: 18))
                            .foregroundColor(AppTheme.Colors.textPrimary)
                            .overlay(
                                Group {
                                    if session.unreadNotificationCount > 0 {
                                        Circle()
                                            .fill(Color.red)
                                            .frame(width: 8, height: 8)
                                            .offset(x: 4, y: -4)
                                    }
                                },
                                alignment: .topTrailing
                            )
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showProfile = true
                    } label: {
                        Image(systemName: "person.circle")
                            .font(.system(size: 20))
                            .foregroundColor(AppTheme.Colors.textPrimary)
                    }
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
            .navigationTitle("Dashboard")
            .toolbarTitleDisplayMode(.inlineLarge)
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

// MARK: - Previews
#Preview("New User — KYC Pending")   { HomeView(viewModel: .previewNewUser) }
#Preview("Active Loan User")         { HomeView(viewModel: .previewActiveLoanUser) }
#Preview("Application Under Review") { HomeView(viewModel: .previewUnderReview) }
#Preview("KYC Reupload Required")    { HomeView(viewModel: .previewKYCReupload) }
#Preview("Multiple Loans")           { HomeView(viewModel: .previewMultiLoan) }
