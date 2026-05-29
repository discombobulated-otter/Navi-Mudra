import SwiftUI

// MARK: - LO KYC Hub Screen
// Ported from the loan officer team's KYCHubScreen.swift.

struct LOKYCHubScreen: View {
    let officer: BankEmployee
    @State private var viewModel = LOKYCViewModel()
    @State private var selectedTab = 0

    var pendingApplications: [LOKYCProfileModel] {
        viewModel.pendingProfiles
    }

    var approvedApplications: [LOKYCProfileModel] {
        viewModel.approvedProfiles
    }

    var rejectedApplications: [LOKYCProfileModel] {
        viewModel.rejectedProfiles
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("KYC", selection: $selectedTab) {
                Text("Applications").tag(0)
                Text("Approved").tag(1)
                Text("Rejected").tag(2)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.vertical, 16)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 8) {
                    switch selectedTab {
                    case 0:
                        kycList(pendingApplications,
                                emptyIcon: "doc.text.viewfinder",
                                emptyTitle: "No Pending KYC",
                                emptySubtitle: "All applications have been reviewed.")
                    case 1:
                        kycList(approvedApplications,
                                emptyIcon: "checkmark.seal.fill",
                                emptyTitle: "No Approved KYC",
                                emptySubtitle: "No applications have been fully approved yet.")
                    case 2:
                        kycList(rejectedApplications,
                                emptyIcon: "xmark.seal.fill",
                                emptyTitle: "No Rejected KYC",
                                emptySubtitle: "No applications have rejected documents.")
                    default:
                        EmptyView()
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
        }
        .background(AppTheme.Colors.background)
        .navigationTitle("KYC")
        .toolbarTitleDisplayMode(.inlineLarge)
        .withTopBarActions(officer: officer)
        .task {
            await viewModel.loadAssignedKYC()
        }
    }

    @ViewBuilder
    func kycList(_ profiles: [LOKYCProfileModel],
                 emptyIcon: String, emptyTitle: String, emptySubtitle: String) -> some View {
        if viewModel.isLoading {
            ProgressView("Loading...")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(40)
        } else if profiles.isEmpty {
            LOEmptyStateView(icon: emptyIcon, title: emptyTitle, subtitle: emptySubtitle)
        } else {
            ForEach(profiles) { profile in
                NavigationLink {
                    LOKYCReviewScreen(profile: profile, viewModel: viewModel)
                } label: {
                    kycRow(profile)
                }
            }
        }
    }

    @ViewBuilder
    func kycRow(_ profile: LOKYCProfileModel) -> some View {
        let verified    = profile.documents.filter { $0.status == .verified }.count
        let total       = profile.documents.count
        let hasRejected = profile.documents.contains { $0.status == .rejected }

        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(hasRejected ? AppTheme.Colors.danger.opacity(0.1) : AppTheme.Colors.primaryLight)
                    .frame(width: 44, height: 44)
                Image(systemName: "person.fill")
                    .foregroundColor(hasRejected ? AppTheme.Colors.danger : AppTheme.Colors.primary)
                    .font(.system(size: 18))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(profile.borrowerName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(String(profile.id.prefix(8)))
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(verified)/\(total)")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(verified == total ? AppTheme.Colors.success : AppTheme.Colors.warning)
                Text(verified == total ? "Complete" : "Pending")
                    .font(.system(size: 11))
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 12))
                .foregroundColor(AppTheme.Colors.textSecondary)
        }
        .padding()
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
    }
}

#Preview {
    NavigationStack { LOKYCHubScreen(officer: BankEmployee(
        userId: UUID(),
        employeeCode: "LO-001",
        firstName: "Cockroach", lastName: "Employee",
        email: "secre3110@gmail.com",
        phoneNumber: "+91 98765 43210",
        branchName: "Mumbai HQ",
        branchId: "BR001",
        region: "West",
        role: .officer
    )) }
}
