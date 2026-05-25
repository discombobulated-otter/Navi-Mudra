// HomeView.swift
// lms

import SwiftUI

struct HomeView: View {

    var viewModel: BorrowerViewModel

    @State private var showNotifications = false
    @State private var showProfile       = false
    @State private var showLoanDetail    = false
    @State private var showKYCForm       = false

    private var session:    BorrowerSession    { viewModel.session }
    private var profile:    BorrowerProfile?   { session.profile }
    private var activeLoan: ActiveLoan?        { session.activeLoans.first(where: { $0.loanStatus == .active }) }
    private var kycStatus:  KYCProfileStatus   { session.kycProfile?.overallStatus ?? .pending }
    private var underReviewApplication: LoanApplication? {
        session.applications.first { $0.status == .underReview }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {

                    HomeTopBar(
                        greeting:    greetingText,
                        firstName:   profile?.firstName ?? "",
                        lastName:    profile?.lastName  ?? "",
                        unreadCount: session.unreadNotificationCount,
                        onBell:      { showNotifications = true },
                        onProfile:   { showProfile = true }
                    )

                    // ── Hero card — tappable, opens LoanDetailView
                    Button { showLoanDetail = true } label: {
                        HeroCard(session: session)
                    }
                    .buttonStyle(.plain)

                    if let loan = activeLoan {
                        EMIPill(loan: loan)
                        if let next = loan.nextDueEMI {
                            NextEMICard(emi: next)
                        }
                        let overdueEMIs = loan.emiSchedule.filter { $0.status == .overdue }
                        if !overdueEMIs.isEmpty {
                            OverdueEMIBanner(
                                count:       overdueEMIs.count,
                                totalAmount: overdueEMIs.reduce(0) { $0 + $1.amount + $1.lateFee }
                            )
                        }
                    }

                    if let underReviewApp = underReviewApplication {
                        ApplicationTrackerCard(application: underReviewApp)
                    }

                    if !session.isOnboardingComplete {
                        Button {
                            showKYCForm = true
                        } label: {
                            SetupProgressCard(session: session)
                        }
                        .buttonStyle(.plain)
                    }

                    switch kycStatus {
                    case .pending, .submitted:
                        Button {
                            showKYCForm = true
                        } label: {
                            KYCStatusBanner(status: .pending)
                        }
                        .buttonStyle(.plain)
                    case .reuploadRequired:
                        Button {
                            showKYCForm = true
                        } label: {
                            KYCStatusBanner(status: .reuploadRequired)
                        }
                        .buttonStyle(.plain)
                    case .rejected:
                        Button {
                            showKYCForm = true
                        } label: {
                            KYCStatusBanner(status: .rejected)
                        }
                        .buttonStyle(.plain)
                    default:
                        EmptyView()
                    }

                    if let app = session.currentApplication {
                        ApplicationStatusCard(application: app)
                    }

                    SectionLabel(text: "Features")
                    FeaturesGrid(session: session)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationBarHidden(true)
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
#Preview("New User — KYC Pending")    { HomeView(viewModel: .previewNewUser) }
#Preview("Active Loan User")          { HomeView(viewModel: .previewActiveLoanUser) }
#Preview("Application Under Review")  { HomeView(viewModel: .previewUnderReview) }
#Preview("KYC Reupload Required")     { HomeView(viewModel: .previewKYCReupload) }
#Preview("Multiple Loans")            { HomeView(viewModel: .previewMultiLoan) }
