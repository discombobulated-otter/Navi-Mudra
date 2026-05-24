import SwiftUI

// MARK: - LO Officer Profile Screen
// Ported from the loan officer team's OfficerProfileScreen.swift.
// Shows officer info, settings links, and logout.

struct LOOfficerProfileScreen: View {
    let officer: BankEmployee
    @Environment(BankDataStore.self) private var dataStore
    @Environment(\.dismiss) private var dismiss
    @State private var showLogoutAlert = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {

                // Officer info card
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(AppTheme.Colors.primaryLight)
                            .frame(width: 80, height: 80)
                        Image(systemName: "person.crop.circle.fill.badge.checkmark")
                            .font(.system(size: 48))
                            .foregroundColor(AppTheme.Colors.primary)
                    }
                    VStack(spacing: 4) {
                        Text(officer.fullName)
                            .font(AppTheme.Font.title3)
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Text("Employee ID: \(officer.employeeCode)")
                            .font(AppTheme.Font.footnote)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                        LOStatusBadge(text: "Loan Officer", color: AppTheme.Colors.success)
                            .padding(.top, 4)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(AppTheme.Colors.surface)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))

                // Navigation list
                VStack(spacing: 0) {
                    NavigationLink {
                        LOPersonalDetailsView(officer: officer)
                    } label: {
                        optionRow(icon: "person.fill", title: "Personal Details")
                    }
                    Divider().padding(.leading, 50)
                    NavigationLink {
                        LOWorkspaceSettingsView()
                    } label: {
                        optionRow(icon: "briefcase.fill", title: "Workspace Settings")
                    }
                    Divider().padding(.leading, 50)
                    NavigationLink {
                        LOPrivacyConsentView()
                    } label: {
                        optionRow(icon: "lock.shield.fill", title: "Privacy & Consent")
                    }
                    Divider().padding(.leading, 50)
                    NavigationLink {
                        LOHelpSupportView()
                    } label: {
                        optionRow(icon: "questionmark.circle.fill", title: "Help & Support")
                    }
                }
                .background(AppTheme.Colors.surface)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))

                // Logout
                Button { showLogoutAlert = true } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                            .foregroundColor(AppTheme.Colors.danger)
                        Text("Logout")
                            .font(AppTheme.Font.body.bold())
                            .foregroundColor(AppTheme.Colors.danger)
                        Spacer()
                    }
                    .padding()
                    .background(AppTheme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
                }
            }
            .padding()
        }
        .background(AppTheme.Colors.background)
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Logout", isPresented: $showLogoutAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Logout", role: .destructive) {
                performSignOut()
            }
        } message: {
            Text("Are you sure you want to logout of your workspace?")
        }
    }

    private func performSignOut() {
        withAnimation(.easeInOut(duration: 0.4)) {
            dataStore.endSession()
        }
        let token = TokenManager.shared.accessToken
        TokenManager.shared.clearTokens()
        
        if let token = token, !token.hasPrefix("dummy-") {
            Task {
                do {
                    let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                        path: "auth/logout",
                        method: "POST",
                        requiresAuth: true
                    )
                } catch {
                    print("Backend logout failed: \(error)")
                }
            }
        }
    }

    func optionRow(icon: String, title: String) -> some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(AppTheme.Colors.primaryLight)
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .foregroundColor(AppTheme.Colors.primary)
                    .font(.footnote)
            }
            Text(title)
                .font(AppTheme.Font.body)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundColor(AppTheme.Colors.textSecondary)
        }
        .padding()
    }
}

// MARK: - Personal Details

struct LOPersonalDetailsView: View {
    let officer: BankEmployee

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                VStack(spacing: 12) {
                    Circle()
                        .fill(AppTheme.Colors.primaryLight)
                        .frame(width: 90, height: 90)
                        .overlay(
                            Image(systemName: "person.crop.circle.fill")
                                .font(.system(size: 80))
                                .foregroundColor(AppTheme.Colors.primary)
                        )
                    Text(officer.fullName)
                        .font(.title2.bold())
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Text("Senior Loan Officer")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(AppTheme.Colors.surface)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))

                VStack(alignment: .leading, spacing: 16) {
                    SectionLabel(text: "Contact Information")
                    LOInfoRow(label: "Official Email",  value: officer.email)
                    LOInfoRow(label: "Phone Number",    value: officer.phoneNumber)
                    LOInfoRow(label: "Office Location", value: "\(officer.branchName), \(officer.region)")
                }
                .cardStyle()

                VStack(alignment: .leading, spacing: 16) {
                    SectionLabel(text: "Employment Details")
                    LOInfoRow(label: "Employee ID",       value: officer.employeeCode)
                    LOInfoRow(label: "Department",        value: "Retail Lending")
                    LOInfoRow(label: "Branch",            value: officer.branchName)
                    LOInfoRow(label: "Region",            value: officer.region)
                }
                .cardStyle()
            }
            .padding()
        }
        .background(AppTheme.Colors.background)
        .navigationTitle("Personal Details")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Workspace Settings

struct LOWorkspaceSettingsView: View {
    @AppStorage("loDarkMode")           private var isDarkMode      = false
    @State private var pushNotifications = true
    @State private var biometricLock     = true
    @State private var autoRefresh       = true
    @State private var offlineMode       = false

    var body: some View {
        Form {
            Section("Preferences") {
                Toggle(isOn: $isDarkMode) {
                    Label("Dark Mode", systemImage: "moon.fill")
                }
                .tint(AppTheme.Colors.primary)
                Toggle(isOn: $pushNotifications) {
                    Label("Push Notifications", systemImage: "bell.fill")
                }
                .tint(AppTheme.Colors.primary)
            }
            Section("Security") {
                Toggle(isOn: $biometricLock) {
                    Label("Face ID Lock", systemImage: "faceid")
                }
                .tint(AppTheme.Colors.primary)
            }
            Section("Data Sync") {
                Toggle(isOn: $autoRefresh) {
                    Label("Auto-Refresh Queue", systemImage: "arrow.clockwise")
                }
                .tint(AppTheme.Colors.primary)
                Toggle(isOn: $offlineMode) {
                    Label("Offline Storage", systemImage: "icloud.and.arrow.down.fill")
                }
                .tint(AppTheme.Colors.primary)
            }
        }
        .navigationTitle("Workspace Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Privacy & Consent

struct LOPrivacyConsentView: View {
    @State private var shareLogs       = true
    @State private var trackingAllowed = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 14) {
                    SectionLabel(text: "Data Sharing Preferences")
                    Toggle(isOn: $shareLogs) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Share Diagnostic Logs").font(.system(size: 15, weight: .semibold))
                            Text("Helps our IT team debug dashboard crashes automatically.")
                                .font(.caption).foregroundColor(AppTheme.Colors.textSecondary)
                        }
                    }
                    .tint(AppTheme.Colors.primary)
                    Divider()
                    Toggle(isOn: $trackingAllowed) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Usage Analytics").font(.system(size: 15, weight: .semibold))
                            Text("Share anonymized usage patterns to improve efficiency.")
                                .font(.caption).foregroundColor(AppTheme.Colors.textSecondary)
                        }
                    }
                    .tint(AppTheme.Colors.primary)
                }
                .cardStyle()

                VStack(alignment: .leading, spacing: 14) {
                    SectionLabel(text: "Consent Agreement")
                    Text("Your work session, audit trail, and customer interactions are securely logged in accordance with the Indian Banking Privacy Regulation Act.")
                        .font(.footnote)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .lineSpacing(4)
                }
                .cardStyle()
            }
            .padding()
        }
        .background(AppTheme.Colors.background)
        .navigationTitle("Privacy & Consent")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Help & Support

struct LOHelpSupportView: View {
    @State private var expandedFaq: Int? = nil

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 16) {
                    SectionLabel(text: "Need Immediate Help?")
                    HStack(spacing: 12) {
                        loSupportAction(title: "IT Support Desk", subtitle: "Ext. 4402",
                                        icon: "phone.fill", color: .blue) {
                            if let url = URL(string: "tel:1800-IT-HELP") {
                                UIApplication.shared.open(url)
                            }
                        }
                        loSupportAction(title: "Email Helpdesk", subtitle: "Response <1hr",
                                        icon: "envelope.fill", color: .purple) {
                            if let url = URL(string: "mailto:support@bank.in?subject=Dashboard Assistance") {
                                UIApplication.shared.open(url)
                            }
                        }
                    }
                }
                .cardStyle()

                VStack(alignment: .leading, spacing: 14) {
                    SectionLabel(text: "Frequently Asked Questions")

                    faqRow(id: 0, question: "How to update recommended rates?",
                           answer: "Go to the 'Risk' tab of any active application. Input your recommendation in the 'Recommended Rate' text field.")
                    Divider()
                    faqRow(id: 1, question: "Why is KYC status 'Pending'?",
                           answer: "KYC will show 'Pending' until every individual document is marked as 'Verified' in the KYC review panel.")
                    Divider()
                    faqRow(id: 2, question: "How to issue a Sanction Letter?",
                           answer: "Once an application has been approved, the 'Generate Sanction Letter' button will appear at the bottom of the details screen.")
                }
                .cardStyle()
            }
            .padding()
        }
        .background(AppTheme.Colors.background)
        .navigationTitle("Help & Support")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    func loSupportAction(title: String, subtitle: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.title2).foregroundColor(color)
                Text(title).font(.caption.bold()).foregroundColor(AppTheme.Colors.textPrimary)
                Text(subtitle).font(.system(size: 10)).foregroundColor(AppTheme.Colors.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(color.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    @ViewBuilder
    func faqRow(id: Int, question: String, answer: String) -> some View {
        Button {
            withAnimation(.spring()) {
                expandedFaq = (expandedFaq == id) ? nil : id
            }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(question)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(AppTheme.Colors.textPrimary)
                        .multilineTextAlignment(.leading)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .rotationEffect(.degrees(expandedFaq == id ? 90 : 0))
                        .font(.caption)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                if expandedFaq == id {
                    Text(answer)
                        .font(.system(size: 13))
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .multilineTextAlignment(.leading)
                        .padding(.top, 4)
                        .transition(.opacity)
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        LOOfficerProfileScreen(officer: BankEmployee(
            userId: UUID(),
            employeeCode: "LO-001",
            firstName: "Neha", lastName: "Sharma",
            email: "neha.sharma@bank.com",
            phoneNumber: "+91 98765 43210",
            branchName: "Mumbai HQ",
            branchId: "BR001",
            region: "West",
            role: .officer
        ))
        .environment(BankDataStore())
    }
}
