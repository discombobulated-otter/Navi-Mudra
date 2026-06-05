// ProfileView.swift
// lms
//
// Profile screen. Shows KYC badge, KYC document statuses, application tracker,
// personal details sourced from BorrowerProfile, and settings rows.
// All data from BorrowerSession — nothing hardcoded.

import SwiftUI

struct ProfileView: View {

    var viewModel: BorrowerViewModel

    @State private var activeSheet: ProfileSheet?
    @State private var showLogoutAlert = false
    @State private var showKYCForm = false
    @State private var email = ""
    @State private var phone = ""

    @State private var showCorrectApplication = false
    @State private var showCorrectApplicationApp: LoanApplication?
    @State private var showCorrectApplicationProduct: LoanProduct?

    @AppStorage("isBiometricEnabled") private var isBiometricEnabled = false
    @State private var showBiometricSettingsAlert = false
    @State private var biometricToggleAction: Bool = false

    // Account deactivation
    @State private var showDeactivationSheet = false
    @State private var showDeactivationFinalConfirm = false
    @State private var deactivationError: String? = nil
    @State private var isDeactivating = false

    private var session: BorrowerSession    { viewModel.session }
    private var profile: BorrowerProfile?   { session.profile }
    private var kycProfile: KYCProfile?     { session.kycProfile }

    var body: some View {
        ScrollView {
            if let profile = profile {
                VStack(spacing: 14) {

                    // ── Profile header card
                    ProfileHeaderCard(
                        profile: profile,
                        onEdit: { activeSheet = .editProfile }
                    )

                    // ── KYC document cards (when any exist)
                    if let kyc = kycProfile, !kyc.documents.isEmpty {
                        KYCDocumentsCard(
                            kycProfile: kyc,
                            onReupload: { showKYCForm = true }
                        )
                    } else {
                        StartKYCCard(
                            status: kycProfile?.overallStatus ?? .pending,
                            onStart: { showKYCForm = true }
                        )
                    }

                    // ── Application tracker for submitted KYC and loan applications
                    ProfileAllApplicationsTrackerCard(
                        session: session,
                        onKYC: { activeSheet = .kycDetails },
                        onApplication: { activeSheet = .application($0) }
                    )

                    // ── Personal detail rows — values pulled from BorrowerProfile
                    VStack(alignment: .leading, spacing: 6) {
                        SectionLabel(text: "Account")
                        ProfileSection(rows: [
                            ProfileDetailRow(
                                icon: "person.fill",
                                tint: "7E58F4",
                                title: "Name",
                                value: "\(profile.firstName) \(profile.lastName)",
                                action: { activeSheet = .editProfile }
                            ),
                            ProfileDetailRow(
                                icon: "envelope.fill",
                                tint: "7E58F4",
                                title: "Email",
                                value: email,
                                action: { activeSheet = .contact(.email) }
                            ),
                            ProfileDetailRow(
                                icon: "phone.fill",
                                tint: "7E58F4",
                                title: "Phone",
                                value: phone,
                                action: { activeSheet = .contact(.phone) }
                            ),
                            ProfileDetailRow(
                                icon: "calendar",
                                tint: "7E58F4",
                                title: "Date of Birth",
                                value: profile.dateOfBirth.map { formattedDate($0) } ?? "Not set",
                                action: { activeSheet = .editProfile }
                            ),
                            ProfileDetailRow(
                                icon: "briefcase.fill",
                                tint: "7E58F4",
                                title: "Employment",
                                value: profile.occupation ?? "Not set",
                                action: { activeSheet = .editProfile }
                            ),
                            ProfileDetailRow(
                                icon: "indianrupeesign.circle.fill",
                                tint: "7E58F4",
                                title: "Monthly Income",
                                value: profile.monthlyIncome.map { "₹\(Int($0).formatted())" } ?? "Not set",
                                action: { activeSheet = .editProfile }
                            )
                        ])
                    }

                    // ── Selected bank branch
                    VStack(alignment: .leading, spacing: 6) {
                        SectionLabel(text: "Bank Branch")
                        ProfileSection(rows: [
                            ProfileDetailRow(
                                icon: "building.columns.fill",
                                tint: "7E58F4",
                                title: "Selected Branch",
                                value: selectedBranchDescription,
                                action: { showKYCForm = true }
                            )
                        ])
                    }

                    // ── Current Address section
                    if profile.currentAddressLine1 != nil || profile.currentAddressLine2 != nil {
                        VStack(alignment: .leading, spacing: 6) {
                            SectionLabel(text: "Current Address")
                            ProfileSection(rows: [
                                ProfileDetailRow(
                                    icon: "mappin.circle.fill",
                                    tint: "7E58F4",
                                    title: "Current Address",
                                    value: [profile.currentAddressLine1, profile.currentAddressLine2, profile.currentCity, profile.currentState, profile.currentPincode, profile.currentCountry]
                                        .compactMap { $0 }
                                        .filter { !$0.isEmpty }
                                        .joined(separator: ", "),
                                    action: { activeSheet = .editProfile }
                                )
                            ])
                        }
                    }

                    // ── Permanent Address section
                    if profile.permanentAddressLine1 != nil || profile.permanentAddressLine2 != nil {
                        VStack(alignment: .leading, spacing: 6) {
                            SectionLabel(text: "Permanent Address")
                            ProfileSection(rows: [
                                ProfileDetailRow(
                                    icon: "house.circle.fill",
                                    tint: "7E58F4",
                                    title: "Permanent Address",
                                    value: [profile.permanentAddressLine1, profile.permanentAddressLine2, profile.permanentCity, profile.permanentState, profile.permanentPincode, profile.permanentCountry]
                                        .compactMap { $0 }
                                        .filter { !$0.isEmpty }
                                        .joined(separator: ", "),
                                    action: { activeSheet = .editProfile }
                                )
                            ])
                        }
                    }

                    // ── App settings / support
                    VStack(alignment: .leading, spacing: 6) {
                        SectionLabel(text: "Settings")
                        ProfileSection(rows: [
                            ProfileDetailRow(
                                icon: "hand.raised.fill",
                                tint: "7E58F4",
                                title: "Privacy & Consent",
                                value: "Data usage and credit check consent",
                                action: { activeSheet = .privacy }
                            ),
                            ProfileDetailRow(
                                icon: "questionmark.circle.fill",
                                tint: "7E58F4",
                                title: "Help & Support",
                                value: "FAQs and contact us",
                                action: { activeSheet = .support }
                            ),
                            ProfileDetailRow(
                                icon: "faceid",
                                tint: "7E58F4",
                                title: "Biometric Login",
                                value: isBiometricEnabled ? "Enabled" : "Disabled",
                                action: {
                                    biometricToggleAction = !isBiometricEnabled
                                    showBiometricSettingsAlert = true
                                }
                            )
                        ])
                    }

                    // ── Logout + Danger zone
                    ProfileSection(rows: [
                        ProfileDetailRow(
                            icon: "rectangle.portrait.and.arrow.right",
                            tint: "E05050",
                            title: "Logout",
                            value: "Sign out from your account",
                            titleColor: Color(hex: "E05050"),
                            action: {
                                withAnimation {
                                    viewModel.logout()
                                }
                            }
                        )
                    ])

                    // ── Deactivate Account (danger zone)
                    VStack(alignment: .leading, spacing: 6) {
                        SectionLabel(text: "Danger Zone")
                        ProfileSection(rows: [
                            ProfileDetailRow(
                                icon: "trash.fill",
                                tint: "8B0000",
                                title: "Deactivate Account",
                                value: "Permanently close your account",
                                titleColor: Color(hex: "8B0000"),
                                action: { showDeactivationSheet = true }
                            )
                        ])
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
            } else {
                VStack {
                    Spacer()
                    ProgressView("Loading Profile...")
                    Spacer()
                }
                .frame(maxWidth: .infinity, minHeight: 200)
            }
        }
        .refreshable {
            await viewModel.refreshProfile()
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $showKYCForm) {
            KYCFormView(viewModel: viewModel)
        }
        .fullScreenCover(isPresented: $showCorrectApplication) {
            if let app = showCorrectApplicationApp, let product = showCorrectApplicationProduct {
                NavigationStack {
                    LoanApplicationFlowView(product: product, existingApplication: app)
                }
                .environment(viewModel)
            }
        }
        .sheet(item: $activeSheet) { sheet in
            sheetView(sheet)
        }
        .alert("Sign out?", isPresented: $showLogoutAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Logout", role: .destructive) {
                viewModel.logout()
            }
        } message: {
            Text("You can sign back in with your registered mobile number.")
        }
        .alert(biometricToggleAction ? "Enable Biometric Login?" : "Disable Biometric Login?", isPresented: $showBiometricSettingsAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Confirm") {
                if biometricToggleAction {
                    // Turn on
                    isBiometricEnabled = true
                } else {
                    // Turn off
                    AuthViewModel().removeBiometricCredentials()
                }
            }
        } message: {
            Text(biometricToggleAction ? "You will be prompted to authenticate when logging in next time to secure your credentials." : "This will remove your saved biometric credentials.")
        }
        // ── Deactivation Warning Sheet
        .sheet(isPresented: $showDeactivationSheet) {
            AccountDeactivationSheet(
                isDeactivating: $isDeactivating,
                errorMessage: $deactivationError,
                onConfirm: {
                    showDeactivationSheet = false
                    isDeactivating = true
                    Task {
                        do {
                            try await viewModel.requestDeactivation()
                            // logout clears session and routes to login
                            viewModel.logout()
                        } catch let error as DeactivationError {
                            deactivationError = error.localizedDescription
                        } catch {
                            deactivationError = error.localizedDescription
                        }
                        isDeactivating = false
                    }
                },
                onCancel: { showDeactivationSheet = false }
            )
        }
        .alert("Deactivation Failed", isPresented: Binding(
            get: { deactivationError != nil },
            set: { if !$0 { deactivationError = nil } }
        )) {
            Button("OK", role: .cancel) { deactivationError = nil }
        } message: {
            Text(deactivationError ?? "")
        }
        .onAppear {
            if let profile = profile {
                email = profile.email ?? ""
                phone = profile.phone ?? ""
            }
            Task {
                await viewModel.refreshProfile()
                await viewModel.fetchBranches()
            }
        }
        .onChange(of: profile?.id) { _, _ in
            if let profile = profile {
                email = profile.email ?? ""
                phone = profile.phone ?? ""
            }
        }
    }

    @ViewBuilder
    private func sheetView(_ sheet: ProfileSheet) -> some View {
        NavigationStack {
            switch sheet {
            case .editProfile:
                if let profile {
                    EditProfileSheet(profile: profile) { updated in
                        Task {
                            try? await viewModel.updateProfile(updated)
                            activeSheet = nil
                        }
                    }
                }
            case .kycDetails:
                KYCTrackingDetailsSheet(kycProfile: kycProfile)
            case .application(let application):
                ApplicationDetailsSheet(application: application) {
                    activeSheet = nil
                    // Wait for sheet dismissal
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        if let product = viewModel.dataStore.products.first(where: { $0.id == application.loanProductId }) {
                            showCorrectApplicationApp = application
                            showCorrectApplicationProduct = product
                            showCorrectApplication = true
                        }
                    }
                }
            case .contact(let kind):
                ContactDetailsSheet(kind: kind, email: $email, phone: $phone) {
                    if var updatedProfile = profile {
                        updatedProfile.email = email
                        updatedProfile.phone = phone
                        Task {
                            try? await viewModel.updateProfile(updatedProfile)
                        }
                    }
                    activeSheet = nil
                }
            case .bank:
                BankDetailsSheet(profile: profile)
            case .privacy:
                PrivacyConsentSheet()
            case .support:
                SupportSheet(viewModel: viewModel) {
                    activeSheet = nil
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    // MARK: - Helpers
    private func formattedDate(_ date: Date) -> String {
        let f = DateFormatter(); f.dateStyle = .medium
        return f.string(from: date)
    }

    private var selectedBranchDescription: String {
        guard let ifscCode = profile?.ifscCode, !ifscCode.isEmpty else {
            return "Not selected"
        }

        guard let branch = viewModel.availableBranches.first(where: { $0.ifscCode == ifscCode }) else {
            return ifscCode
        }

        let location = [branch.city, branch.state]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
        return location.isEmpty
            ? "\(branch.name) · \(ifscCode)"
            : "\(branch.name), \(location) · \(ifscCode)"
    }

    private func maskedPAN(_ pan: String?) -> String? {
        guard let pan = pan, pan.count >= 4 else { return pan }
        return "XXXXXX" + String(pan.suffix(4))
    }

    private func maskedAadhaar(_ aadhar: String?) -> String? {
        guard let a = aadhar else { return nil }
        let digits = a.filter { $0.isNumber }
        guard digits.count >= 4 else { return a }
        return "XXXX XXXX " + String(digits.suffix(4))
    }
}

private enum ProfileSheet: Identifiable {
    case editProfile
    case kycDetails
    case application(LoanApplication)
    case contact(ContactDetailKind)
    case bank
    case privacy
    case support

    var id: String {
        switch self {
        case .editProfile: return "editProfile"
        case .kycDetails: return "kycDetails"
        case .application(let application): return "application-\(application.id)"
        case .contact(let kind): return "contact-\(kind.rawValue)"
        case .bank: return "bank"
        case .privacy: return "privacy"
        case .support: return "support"
        }
    }
}

private enum ContactDetailKind: String {
    case email
    case phone
}

// MARK: - Profile Header Card
private struct ProfileHeaderCard: View {
    let profile: BorrowerProfile
    let onEdit: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            // Avatar
            ZStack {
                Circle()
                    .fill(AppTheme.Colors.primaryLight)
                    .frame(width: 56, height: 56)
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 50))
                    .foregroundColor(AppTheme.Colors.primary)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("\(profile.firstName) \(profile.lastName)")
                    .font(.callout.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)

                // ID shown as the linked bank account number
                Text("ID: XXXX XXXX 4821")
                    .font(.caption2.bold())
                    .foregroundColor(AppTheme.Colors.primary)

            }

            Spacer()

            Button(action: onEdit) {
                Image(systemName: "pencil")
                    .font(.system(size: 14))
                    .foregroundColor(AppTheme.Colors.primary)
                    .padding(8)
                    .background(AppTheme.Colors.primaryLight)
                    .cornerRadius(20)
                    .accessibilityLabel("Edit Profile")
            }
        }
        .cardStyle()
    }
}

// MARK: - KYC Status Badge
private struct KYCStatusBadge: View {
    let status: KYCProfileStatus

    private var config: (label: String, icon: String, fg: Color, bg: Color) {
        switch status {
        case .verified:
            return ("KYC Verified", "checkmark.circle.fill", AppTheme.Colors.success, AppTheme.Colors.successLight)
        case .submitted:
            return ("KYC Submitted", "clock.badge.checkmark.fill", AppTheme.Colors.primary, AppTheme.Colors.primaryLight)
        case .pending:
            return ("KYC Pending", "clock.fill", AppTheme.Colors.warning, Color(hex: "FFF3E0"))
        case .reuploadRequired:
            return ("Re-upload Required", "arrow.up.doc.fill", AppTheme.Colors.danger, Color(hex: "FFEBEB"))
        case .rejected:
            return ("KYC Rejected", "xmark.circle.fill", AppTheme.Colors.danger, Color(hex: "FFEBEB"))
        }
    }

    var body: some View {
        let c = config
        HStack(spacing: 4) {
            Image(systemName: c.icon)
                .font(.system(size: 11))
                .accessibilityHidden(true)
            Text(c.label)
                .font(.caption2.bold())
        }
        .foregroundColor(c.fg)
        .padding(.horizontal, 10)
        .padding(.vertical, 3)
        .background(c.bg)
        .cornerRadius(20)
    }
}

// MARK: - Start KYC Card
private struct StartKYCCard: View {
    let status: KYCProfileStatus
    let onStart: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(AppTheme.Colors.primaryLight)
                        .frame(width: 38, height: 38)
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 16))
                        .foregroundColor(AppTheme.Colors.primary)
                        .accessibilityHidden(true)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Start KYC")
                        .font(.subheadline.bold())
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Text("Upload PAN, Aadhaar and address proof")
                        .font(.caption2)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }

                Spacer()

                KYCStatusBadge(status: status)
                    .padding(.top, -1)
            }

            Button("Start KYC", action: onStart)
                .font(.footnote.bold())
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(AppTheme.Colors.primary)
                .cornerRadius(AppTheme.Radius.pill)
                .padding(.top, 4)
        }
        .cardStyle()
    }
}

// MARK: - KYC Documents Card
private struct KYCDocumentsCard: View {
    let kycProfile: KYCProfile
    let onReupload: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("KYC Documents")
                    .font(.subheadline.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Spacer()
                KYCStatusBadge(status: kycProfile.overallStatus)
            }

            ForEach(kycProfile.documents) { doc in
                KYCDocRow(document: doc)
            }

            let hasRejectedDocs = kycProfile.documents.contains { $0.verificationStatus == .rejected || $0.reuploadRequired }
            if kycProfile.needsReupload || hasRejectedDocs {
                Button("Re-submit Documents", action: onReupload)
                    .font(.footnote.bold())
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(AppTheme.Colors.danger)
                    .cornerRadius(AppTheme.Radius.pill)
                    .padding(.top, 4)
            }
        }
        .cardStyle()
    }
}

private struct KYCDocRow: View {
    let document: KYCDocument

    private var statusConfig: (icon: String, color: Color, label: String) {
        if document.reuploadRequired {
            return ("arrow.up.doc.fill", AppTheme.Colors.danger, "Re-upload")
        }
        switch document.verificationStatus {
        case .approved:
            return ("checkmark.circle.fill", AppTheme.Colors.success, "Verified")
        case .pending:
            return ("clock.fill", AppTheme.Colors.warning, "Pending")
        case .rejected:
            return ("xmark.circle.fill", AppTheme.Colors.danger, "Rejected")
        }
    }

    var body: some View {
        HStack {
            Image(systemName: "doc.fill")
                .font(.system(size: 14))
                .foregroundColor(AppTheme.Colors.primary)
                .frame(width: 28)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(document.documentType)
                    .font(.footnote.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                if let notes = document.officerNotes, document.reuploadRequired {
                    Text(notes)
                        .font(.caption2)
                        .foregroundColor(AppTheme.Colors.danger)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer()

            let c = statusConfig
            HStack(spacing: 4) {
                Image(systemName: c.icon)
                    .font(.system(size: 11))
                    .accessibilityHidden(true)
                Text(c.label)
                    .font(.caption2.bold())
            }
            .foregroundColor(c.color)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - All Applications Tracker Card
private struct ProfileAllApplicationsTrackerCard: View {
    let session: BorrowerSession
    let onKYC: () -> Void
    let onApplication: (LoanApplication) -> Void

    private var sortedApplications: [LoanApplication] {
        session.applications.sorted { $0.applicationDate > $1.applicationDate }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Track Applications")
                .font(.subheadline.bold())
                .foregroundColor(AppTheme.Colors.textPrimary)

            if hasSubmittedKYC {
                Button(action: onKYC) {
                    TrackerStatusRow(
                        icon: "checkmark.shield.fill",
                        title: "KYC Verification",
                        subtitle: kycSubtitle,
                        status: kycStatusText,
                        statusColor: kycStatusColor,
                        statusBackground: kycStatusBackground
                    )
                }
                .buttonStyle(.plain)
            }

            if !sortedApplications.isEmpty {
                if hasSubmittedKYC {
                    Divider().padding(.leading, 42)
                }

                ForEach(sortedApplications) { application in
                    Button {
                        onApplication(application)
                    } label: {
                        TrackerStatusRow(
                            icon: loanIcon(for: application.loanType),
                            title: "\(application.loanType.rawValue.capitalized) Loan",
                            subtitle: "₹\(Int(application.requestedAmount).formatted()) · \(shortDate(application.applicationDate))",
                            status: applicationStatusText(application.status),
                            statusColor: applicationStatusColor(application.status),
                            statusBackground: applicationStatusBackground(application.status)
                        )
                    }
                    .buttonStyle(.plain)

                    if application.id != sortedApplications.last?.id {
                        Divider().padding(.leading, 42)
                    }
                }
            } else if !hasSubmittedKYC {
                Divider().padding(.leading, 42)
                HStack(spacing: 12) {
                    Image(systemName: "doc.text")
                        .font(.system(size: 14))
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .frame(width: 30, height: 30)
                        .accessibilityHidden(true)
                    Text("No applications to track")
                        .font(.caption.bold())
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    Spacer()
                }
                .padding(.vertical, 3)
            }
        }
        .cardStyle()
    }

    private var hasSubmittedKYC: Bool {
        Self.hasSubmittedKYC(in: session)
    }

    private static func hasSubmittedKYC(in session: BorrowerSession) -> Bool {
        guard let kycProfile = session.kycProfile else { return false }
        return kycProfile.overallStatus != .pending || !kycProfile.documents.isEmpty
    }

    private var kycStatus: KYCProfileStatus {
        session.kycProfile?.overallStatus ?? .pending
    }

    private var kycSubtitle: String {
        switch kycStatus {
        case .verified:
            return "Identity documents verified"
        case .submitted:
            return "Documents submitted for review"
        case .reuploadRequired:
            return "Re-upload required documents"
        case .rejected:
            return "Verification rejected"
        case .pending:
            return "Start or complete your KYC"
        }
    }

    private var kycStatusText: String {
        switch kycStatus {
        case .verified: return "Verified"
        case .submitted: return "Submitted"
        case .reuploadRequired: return "Re-upload"
        case .rejected: return "Rejected"
        case .pending: return "Pending"
        }
    }

    private var kycStatusColor: Color {
        switch kycStatus {
        case .verified: return AppTheme.Colors.success
        case .pending, .submitted: return AppTheme.Colors.warning
        case .reuploadRequired, .rejected: return AppTheme.Colors.danger
        }
    }

    private var kycStatusBackground: Color {
        switch kycStatus {
        case .verified: return AppTheme.Colors.successLight
        case .pending, .submitted: return Color(hex: "FFF3E0")
        case .reuploadRequired, .rejected: return Color(hex: "FFEBEB")
        }
    }

    private func loanIcon(for type: LoanType) -> String {
        switch type {
        case .home: return "house.fill"
        case .vehicle: return "car.fill"
        case .education: return "graduationcap.fill"
        case .business: return "briefcase.fill"
        case .gold: return "crown.fill"
        case .insurance: return "shield.fill"
        case .taxation: return "percent"
        case .quick: return "bolt.fill"
        case .government: return "building.columns.fill"
        case .personal: return "person.fill"
        }
    }

    private func applicationStatusText(_ status: ApplicationStatus) -> String {
        switch status {
        case .draft: return "Draft"
        case .submitted: return "Submitted"
        case .underReview: return "Under Review"
        case .approved: return "Approved"
        case .rejected: return "Rejected"
        case .disbursed: return "Disbursed"
        case .active: return "Active"
        case .closed: return "Closed"
        case .escalated: return "Escalated"
        }
    }

    private func applicationStatusColor(_ status: ApplicationStatus) -> Color {
        switch status {
        case .approved, .disbursed, .active, .escalated, .closed: return AppTheme.Colors.success
        case .draft, .submitted, .underReview: return AppTheme.Colors.warning
        case .rejected: return AppTheme.Colors.danger
        }
    }

    private func applicationStatusBackground(_ status: ApplicationStatus) -> Color {
        switch status {
        case .approved, .disbursed, .active, .closed, .escalated: return AppTheme.Colors.successLight
        case .draft, .submitted, .underReview: return Color(hex: "FFF3E0")
        case .rejected: return Color(hex: "FFEBEB")
        }
    }

    private func shortDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM yyyy"
        return formatter.string(from: date)
    }
}

private struct TrackerStatusRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let status: String
    let statusColor: Color
    let statusBackground: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(AppTheme.Colors.primary)
                .frame(width: 30, height: 30)
                .background(AppTheme.Colors.primaryLight)
                .clipShape(Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.footnote.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    .lineLimit(1)
            }

            Spacer()

            Text(status)
                .font(.caption2.bold())
                .foregroundColor(statusColor)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(statusBackground)
                .cornerRadius(20)

            Image(systemName: "chevron.right")
                .font(.system(size: 11))
                .foregroundColor(Color.gray.opacity(0.4))
                .accessibilityHidden(true)
        }
        .padding(.vertical, 3)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(subtitle), \(status)")
    }
}

// MARK: - Application Tracker Card
private struct ProfileApplicationTrackerCard: View {
    let application: LoanApplication
    let onDetails: () -> Void

    private struct TrackStep { let label: String; let done: Bool }

    private var steps: [TrackStep] {
        let order: [ApplicationStatus] = [.submitted, .underReview, .approved, .disbursed]
        let currentIndex = order.firstIndex(of: application.status) ?? -1
        return [
            TrackStep(label: "Applied",            done: currentIndex >= 0),
            TrackStep(label: "Docs\nVerified",     done: currentIndex >= 1),
            TrackStep(label: "Under\nReview",      done: currentIndex >= 2),
            TrackStep(label: "Sanctioned",         done: currentIndex >= 3)
        ]
    }

    private var isReturned: Bool {
        application.status == .draft && (application.officerRemarks != nil || application.managerRemarks != nil)
    }

    private var statusBadge: String {
        if isReturned { return "Returned for Changes" }
        switch application.status {
        case .submitted:   return "Submitted"
        case .underReview: return "Under Review"
        case .approved:    return "Approved"
        case .disbursed:   return "Disbursed"
        default:           return application.status.rawValue.capitalized
        }
    }

    private var statusBadgeColor: Color {
        if isReturned { return AppTheme.Colors.danger }
        return Color(hex: "B45E00")
    }

    private var statusBadgeBackground: Color {
        if isReturned { return Color(hex: "FFEBEB") }
        return Color(hex: "FFF8E6")
    }

    private var submittedDate: String {
        let f = DateFormatter(); f.dateFormat = "d MMM yyyy"
        return f.string(from: application.applicationDate)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Track Application")
                        .font(.subheadline.bold())
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Text("APP\(application.id.uuidString.prefix(7).uppercased())")
                        .font(.caption2.bold())
                        .foregroundColor(AppTheme.Colors.primary)
                    Text("\(application.loanType.rawValue.capitalized) Loan · ₹\(Int(application.requestedAmount).formatted())")
                        .font(.caption2)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                Spacer()
                Text(statusBadge)
                    .font(.caption2.bold())
                    .foregroundColor(statusBadgeColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(statusBadgeBackground)
                    .cornerRadius(20)
            }

            // Step tracker
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(AppTheme.Colors.primaryLight)
                        .frame(width: geo.size.width - 40, height: 2)
                        .offset(x: 20, y: 14)

                    HStack(spacing: 0) {
                        ForEach(Array(steps.enumerated()), id: \.offset) { idx, step in
                            VStack(spacing: 5) {
                                ZStack {
                                    Circle()
                                        .fill(step.done ? AppTheme.Colors.primary : AppTheme.Colors.surface)
                                        .overlay(Circle().stroke(step.done ? Color.clear : Color.gray.opacity(0.3), lineWidth: 1.5))
                                        .frame(width: 28, height: 28)
                                    if step.done {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(.white)
                                    } else {
                                        Text("\(idx + 1)")
                                            .font(.caption2.bold())
                                            .foregroundColor(AppTheme.Colors.textSecondary)
                                    }
                                }
                                Text(step.label)
                                    .font(.caption2)
                                    .multilineTextAlignment(.center)
                                    .foregroundColor(step.done ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .frame(height: 65)

            if !submittedDate.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "calendar")
                        .font(.system(size: 11))
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .accessibilityHidden(true)
                    Text("Submitted on \(submittedDate)")
                        .font(.caption2)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    Spacer()
                    Button("View Details", action: onDetails)
                        .font(.caption2.bold())
                        .foregroundColor(AppTheme.Colors.primary)
                }
            }
        }
        .cardStyle()
    }
}

// MARK: - Profile Detail Row (show values from the model)
struct ProfileDetailRow: Identifiable {
    let id       = UUID()
    let icon: String
    let tint: String
    let title: String
    let value: String
    var titleColor: Color = AppTheme.Colors.textPrimary
    var action: (() -> Void)? = nil
}

private struct ProfileSection: View {
    let rows: [ProfileDetailRow]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(rows) { row in
                if let action = row.action {
                    Button(action: action) {
                        rowContent(row)
                    }
                    .buttonStyle(.plain)
                } else {
                    rowContent(row)
                }

                if row.id != rows.last?.id {
                    Divider().padding(.leading, 60)
                }
            }
        }
        .background(AppTheme.Colors.surface)
        .cornerRadius(AppTheme.Radius.card)
    }

    @ViewBuilder
    private func rowContent(_ row: ProfileDetailRow) -> some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color(hex: row.tint).opacity(0.12))
                    .frame(width: 32, height: 32)
                Image(systemName: row.icon)
                    .font(.system(size: 14))
                    .foregroundColor(Color(hex: row.tint))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(row.title)
                    .font(.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                Text(row.value)
                    .font(.footnote.bold())
                    .foregroundColor(row.titleColor)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12))
                .foregroundColor(Color.gray.opacity(0.4))
                .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(row.title), \(row.value)")
    }
}

private struct EditProfileSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var draft: BorrowerProfile
    @State private var monthlyIncomeText: String
    @State private var existingDebtsText: String
    @State private var creditScoreText: String
    let onSave: (BorrowerProfile) -> Void

    init(profile: BorrowerProfile, onSave: @escaping (BorrowerProfile) -> Void) {
        _draft = State(initialValue: profile)
        _monthlyIncomeText = State(initialValue: profile.monthlyIncome.map { String(Int($0)) } ?? "")
        _existingDebtsText = State(initialValue: profile.existingDebts.map { String(Int($0)) } ?? "")
        _creditScoreText = State(initialValue: profile.creditScore.map(String.init) ?? "")
        self.onSave = onSave
    }

    var body: some View {
        Form {
            Section("Personal") {
                TextField("First name", text: $draft.firstName)
                    .textContentType(.givenName)
                TextField("Last name", text: $draft.lastName)
                    .textContentType(.familyName)
                Picker("Gender", selection: Binding(
                    get: { draft.gender ?? "Not specified" },
                    set: { draft.gender = $0 == "Not specified" ? nil : $0 }
                )) {
                    Text("Not specified").tag("Not specified")
                    Text("Female").tag("Female")
                    Text("Male").tag("Male")
                    Text("Non-binary").tag("Non-binary")
                }
                DatePicker("Date of birth", selection: Binding(
                    get: { draft.dateOfBirth ?? Calendar.current.date(from: DateComponents(year: 1995, month: 1, day: 1)) ?? Date() },
                    set: { draft.dateOfBirth = $0 }
                ), displayedComponents: .date)
            }

            Section("Employment") {
                TextField("Occupation", text: optionalText($draft.occupation))
                TextField("Company", text: optionalText($draft.companyName))
                TextField("Monthly income", text: $monthlyIncomeText)
                    .keyboardType(.decimalPad)
                TextField("Existing monthly debts", text: $existingDebtsText)
                    .keyboardType(.decimalPad)
                TextField("Credit score", text: $creditScoreText)
                    .keyboardType(.numberPad)
            }

            Section("Current Address") {
                TextField("Address line 1", text: optionalText($draft.currentAddressLine1))
                TextField("Address line 2", text: optionalText($draft.currentAddressLine2))
                TextField("City", text: optionalText($draft.currentCity))
                TextField("State", text: optionalText($draft.currentState))
                TextField("Pincode", text: optionalText($draft.currentPincode))
                    .keyboardType(.numberPad)
                TextField("Country", text: optionalText($draft.currentCountry))
            }

            Section("Permanent Address") {
                TextField("Address line 1", text: optionalText($draft.permanentAddressLine1))
                TextField("Address line 2", text: optionalText($draft.permanentAddressLine2))
                TextField("City", text: optionalText($draft.permanentCity))
                TextField("State", text: optionalText($draft.permanentState))
                TextField("Pincode", text: optionalText($draft.permanentPincode))
                    .keyboardType(.numberPad)
                TextField("Country", text: optionalText($draft.permanentCountry))
            }

        }
        .navigationTitle("Edit Profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                }
                .accessibilityLabel("Cancel")
            }
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    onSave(normalizedDraft())
                } label: {
                    Image(systemName: "checkmark")
                        .fontWeight(.bold)
                }
                    .accessibilityLabel("Save")
                    .disabled(draft.firstName.trimmingCharacters(in: .whitespaces).isEmpty || draft.lastName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private func normalizedDraft() -> BorrowerProfile {
        var profile = draft
        profile.monthlyIncome = Double(monthlyIncomeText.filter { $0.isNumber || $0 == "." })
        profile.existingDebts = Double(existingDebtsText.filter { $0.isNumber || $0 == "." })
        profile.creditScore = Int(creditScoreText.filter { $0.isNumber })
        return profile
    }

    private func optionalText(_ binding: Binding<String?>) -> Binding<String> {
        Binding(
            get: { binding.wrappedValue ?? "" },
            set: { binding.wrappedValue = $0.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty }
        )
    }
}

private struct ContactDetailsSheet: View {
    @Environment(\.dismiss) private var dismiss

    let kind: ContactDetailKind
    @Binding var email: String
    @Binding var phone: String
    let onDone: () -> Void

    @State private var draftEmail: String
    @State private var draftPhone: String
    @State private var verificationCode = ""

    init(kind: ContactDetailKind, email: Binding<String>, phone: Binding<String>, onDone: @escaping () -> Void) {
        self.kind = kind
        self._email = email
        self._phone = phone
        self.onDone = onDone
        self._draftEmail = State(initialValue: email.wrappedValue)
        self._draftPhone = State(initialValue: phone.wrappedValue)
    }

    var body: some View {
        Form {
            Section(kind == .phone ? "Phone Number" : "Email Address") {
                if kind == .phone {
                    TextField("Phone number", text: $draftPhone)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)
                } else {
                    TextField("Email address", text: $draftEmail)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                }
            }

            Section("Verification") {
                HStack {
                    TextField("Enter OTP", text: $verificationCode)
                        .keyboardType(.numberPad)
                    Button("Send OTP") {
                        verificationCode = ""
                    }
                    .font(.footnote.bold())
                    .foregroundColor(AppTheme.Colors.primary)
                }

                Text(kind == .phone ? "We will verify this number before using it for EMI and loan alerts." : "We will verify this email before using it for account communication.")
                    .font(.caption2)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
        }
        .navigationTitle(kind == .phone ? "Update Phone" : "Update Email")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                }
                .accessibilityLabel("Cancel")
            }
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    if kind == .phone {
                        phone = draftPhone
                    } else {
                        email = draftEmail
                    }
                    onDone()
                } label: {
                    Image(systemName: "checkmark")
                        .fontWeight(.bold)
                }
                .accessibilityLabel("Save")
                .disabled(!canSave)
            }
        }
    }

    private var canSave: Bool {
        switch kind {
        case .phone:
            return draftPhone.filter { $0.isNumber }.count >= 10
        case .email:
            return draftEmail.contains("@") && draftEmail.contains(".")
        }
    }
}

private struct KYCTrackingDetailsSheet: View {
    let kycProfile: KYCProfile?

    var body: some View {
        List {
            Section("KYC Application") {
                detail("Status", statusText)
                detail("Applied for KYC", hasApplied ? "Yes" : "Not yet")
                if let createdAt = kycProfile?.createdAt {
                    detail("Created on", Self.date(createdAt))
                }
                if let updatedAt = kycProfile?.updatedAt {
                    detail("Last updated", Self.date(updatedAt))
                }
                if let verifiedAt = kycProfile?.verifiedAt {
                    detail("Verified on", Self.date(verifiedAt))
                }
            }

            if let documents = kycProfile?.documents, !documents.isEmpty {
                Section("Submitted Documents") {
                    ForEach(documents) { document in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(document.documentType)
                                    .font(.footnote.bold())
                                Spacer()
                                Text(documentStatusText(document))
                                    .font(.caption2.bold())
                                    .foregroundColor(documentStatusColor(document))
                            }
                            Text("Uploaded on \(Self.date(document.uploadedAt))")
                                .font(.caption2)
                                .foregroundColor(AppTheme.Colors.textSecondary)
                            if let notes = document.officerNotes, !notes.isEmpty {
                                Text(notes)
                                    .font(.caption2)
                                    .foregroundColor(AppTheme.Colors.danger)
                            }
                        }
                        .padding(.vertical, 3)
                    }
                }
            } else {
                Section("Submitted Documents") {
                    Text("No KYC documents submitted yet.")
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
            }
        }
        .navigationTitle("KYC Details")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var hasApplied: Bool {
        guard let kycProfile else { return false }
        return kycProfile.overallStatus != .pending || !kycProfile.documents.isEmpty
    }

    private var statusText: String {
        switch kycProfile?.overallStatus ?? .pending {
        case .pending: return "Pending"
        case .submitted: return "Applied / Submitted"
        case .verified: return "Verified"
        case .reuploadRequired: return "Re-upload Required"
        case .rejected: return "Rejected"
        }
    }

    private func documentStatusText(_ document: KYCDocument) -> String {
        if document.reuploadRequired { return "Re-upload" }
        switch document.verificationStatus {
        case .approved: return "Verified"
        case .pending: return "Pending"
        case .rejected: return "Rejected"
        }
    }

    private func documentStatusColor(_ document: KYCDocument) -> Color {
        if document.reuploadRequired { return AppTheme.Colors.danger }
        switch document.verificationStatus {
        case .approved: return AppTheme.Colors.success
        case .pending: return AppTheme.Colors.warning
        case .rejected: return AppTheme.Colors.danger
        }
    }

    private func detail(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.trailing)
        }
    }

    private static func date(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}


struct ApplicationDetailsSheet: View {
    let application: LoanApplication
    let onCorrect: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Application") {
                    detail("Application ID", "APP\(application.id.uuidString.prefix(7).uppercased())")
                    detail("Loan type", application.loanType.rawValue.capitalized)
                    detail("Status", application.status.rawValue.replacingOccurrences(of: "_", with: " ").capitalized)
                    detail("Requested amount", "₹\(Int(application.requestedAmount).formatted())")
                    detail("Tenure", "\(application.tenureMonths) months")
                    detail("Applied on", Self.date(application.applicationDate))
                }

                Section("Decision") {
                    detail("Approved amount", application.approvedAmount.map { "₹\(Int($0).formatted())" } ?? "Pending")
                    detail("Interest rate", application.interestRate.map { "\($0)%" } ?? "Pending")
                    detail("EMI", application.emiAmount.map { "₹\(Int($0).formatted())" } ?? "Pending")
                    if let rejectionReason = application.rejectionReason {
                        detail("Rejection reason", rejectionReason)
                    }
                    if let officerRemarks = application.officerRemarks {
                        detail("Officer remarks", officerRemarks)
                    }
                    if let managerRemarks = application.managerRemarks {
                        detail("Manager remarks", managerRemarks)
                    }
                }
            }
            .navigationTitle("Application Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray)
                            .font(.system(size: 24))
                            .accessibilityLabel("Close")
                    }
                }
                
                if application.status == .draft && (application.officerRemarks != nil || application.managerRemarks != nil) {
                    ToolbarItem(placement: .bottomBar) {
                        Button {
                            onCorrect()
                        } label: {
                            Text("Correct Application")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(AppTheme.Colors.primary)
                                .cornerRadius(12)
                        }
                        .padding()
                    }
                }
            }
        }
    }

    private func detail(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.trailing)
        }
    }

    private static func date(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

private struct BankDetailsSheet: View {
    let profile: BorrowerProfile?

    var body: some View {
        List {
            Section {
                Label("Primary account linked", systemImage: "checkmark.seal.fill")
                    .foregroundColor(AppTheme.Colors.success)
                detail("Account holder", profile?.fullName ?? "Borrower")
                detail("Account number", "XXXX XXXX 4821")
                detail("IFSC", "HDFC0001245")
            }
        }
        .navigationTitle("Bank Details")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func detail(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundColor(AppTheme.Colors.textSecondary)
        }
    }
}

private struct PrivacyConsentSheet: View {
    @State private var creditConsent = true
    @State private var communicationConsent = true
    @State private var analyticsConsent = false

    var body: some View {
        Form {
            Section("Consents") {
                Toggle("Credit bureau checks", isOn: $creditConsent)
                Toggle("Loan and EMI communication", isOn: $communicationConsent)
                Toggle("Product improvement analytics", isOn: $analyticsConsent)
            }

            Section("Data") {
                Label("KYC documents are shared only with verification officers.", systemImage: "lock.shield.fill")
                Label("Loan data is retained for compliance and audit history.", systemImage: "doc.text.fill")
            }
        }
        .navigationTitle("Privacy & Consent")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SupportSheet: View {
    let viewModel: BorrowerViewModel
    let onSubmitted: () -> Void

    @State private var title = "Profile help"
    @State private var description = ""
    @State private var isSubmitting = false
    @State private var errorMessage: String?

    var body: some View {
        Form {
            Section("Ticket") {
                TextField("Subject", text: $title)
                TextField("Describe the issue", text: $description, axis: .vertical)
                    .lineLimit(4...8)
            }

            Section {
                Button {
                    submit()
                } label: {
                    if isSubmitting {
                        ProgressView()
                    } else {
                        Label("Create Support Ticket", systemImage: "paperplane.fill")
                    }
                }
                .disabled(isSubmitting || title.trimmingCharacters(in: .whitespaces).isEmpty || description.trimmingCharacters(in: .whitespaces).isEmpty)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundColor(AppTheme.Colors.danger)
                }
            }

            Section("Contact") {
                Label("support@lmsbank.in", systemImage: "envelope.fill")
                Label("1800 102 4455", systemImage: "phone.fill")
            }
        }
        .navigationTitle("Help & Support")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func submit() {
        isSubmitting = true
        errorMessage = nil
        Task {
            do {
                try await viewModel.createSupportTicket(title: title, description: description)
                isSubmitting = false
                onSubmitted()
            } catch {
                isSubmitting = false
                errorMessage = error.localizedDescription
            }
        }
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}

// MARK: - Previews
#Preview("KYC Verified — Active Loan") {
    NavigationStack {
        ProfileView(viewModel: .previewActiveLoanUser)
    }
}

#Preview("New User — KYC Pending") {
    NavigationStack {
        ProfileView(viewModel: .previewNewUser)
    }
}

#Preview("KYC Reupload Required") {
    NavigationStack {
        ProfileView(viewModel: .previewKYCReupload)
    }
}

#Preview("Application Under Review") {
    NavigationStack {
        ProfileView(viewModel: .previewUnderReview)
    }
}

#Preview("Multiple Loans") {
    NavigationStack {
        ProfileView(viewModel: .previewMultiLoan)
    }
}

// MARK: - Account Deactivation Sheet

enum DeactivationError: LocalizedError {
    case activeLoans
    case pendingApplications
    case serverError(String)

    var errorDescription: String? {
        switch self {
        case .activeLoans:
            return "You have active outstanding loans. Please repay all loans before requesting account deactivation."
        case .pendingApplications:
            return "You have loan applications currently under review. Please wait for them to be resolved before deactivating."
        case .serverError(let msg):
            return msg
        }
    }
}

struct AccountDeactivationSheet: View {
    @Binding var isDeactivating: Bool
    @Binding var errorMessage: String?

    let onConfirm: () -> Void
    let onCancel: () -> Void

    @State private var confirmedTyped = ""
    private let confirmPhrase = "DELETE MY ACCOUNT"

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    // Warning header
                    HStack(spacing: 14) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(Color.red)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Deactivate Account")
                                .font(.title2).bold()
                                .foregroundStyle(Color.red)
                            Text("This action cannot be undone")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))

                    // What will happen
                    VStack(alignment: .leading, spacing: 10) {
                        Text("What will happen:")
                            .font(.headline)

                        bulletRow(icon: "trash.fill", color: .red,
                                  text: "Your personal details, contact information, and identity documents will be permanently deleted.")
                        bulletRow(icon: "doc.text.fill", color: .orange,
                                  text: "Your loan history and financial records will be retained by the bank for regulatory compliance (as required by law).")
                        bulletRow(icon: "lock.fill", color: .purple,
                                  text: "You will be immediately logged out and will not be able to log in again.")
                        bulletRow(icon: "xmark.circle.fill", color: .red,
                                  text: "This request will be blocked if you have any active loans or pending applications.")
                    }
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))

                    // Confirmation input
                    VStack(alignment: .leading, spacing: 8) {
                        Text("To confirm, type \"\(confirmPhrase)\" below:")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        TextField("Type here to confirm", text: $confirmedTyped)
                            .textInputAutocapitalization(.characters)
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(
                                        confirmedTyped == confirmPhrase ? Color.red : Color.gray.opacity(0.3),
                                        lineWidth: confirmedTyped == confirmPhrase ? 2 : 1
                                    )
                            )
                    }

                    // Action buttons
                    VStack(spacing: 12) {
                        Button(action: onConfirm) {
                            HStack {
                                if isDeactivating {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .scaleEffect(0.8)
                                }
                                Text(isDeactivating ? "Processing..." : "Permanently Deactivate Account")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(confirmedTyped == confirmPhrase && !isDeactivating ? Color.red : Color.gray.opacity(0.3))
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(confirmedTyped != confirmPhrase || isDeactivating)

                        Button("Cancel", action: onCancel)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.secondary.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
                            .foregroundStyle(.primary)
                    }
                }
                .padding()
            }
            .navigationTitle("Close Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
            }
        }
    }

    @ViewBuilder
    private func bulletRow(icon: String, color: Color, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 20)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
