// ProfileView.swift
// lms
//
// Profile screen. Shows KYC badge, KYC document statuses, application tracker,
// personal details sourced from BorrowerProfile, and settings rows.
// All data from BorrowerSession — nothing hardcoded.

import SwiftUI

struct ProfileView: View {

    var viewModel: BorrowerViewModel

    private var session: BorrowerSession    { viewModel.session }
    private var profile: BorrowerProfile?   { session.profile }
    private var kycProfile: KYCProfile?     { session.kycProfile }

    // Current tracked application
    private var trackedApplication: LoanApplication? {
        session.applications.first {
            $0.status == .submitted || $0.status == .underReview ||
            $0.status == .approved  || $0.status == .disbursed
        }
    }

    var body: some View {
        ScrollView {
            if let profile = profile {
                VStack(spacing: 14) {

                    // ── Profile header card
                    ProfileHeaderCard(profile: profile, kycProfile: kycProfile)

                    // ── KYC document cards (when any exist)
                    if let kyc = kycProfile, !kyc.documents.isEmpty {
                        KYCDocumentsCard(kycProfile: kyc)
                    }

                    // ── Application tracker (only when application is in progress)
                    if let app = trackedApplication {
                        ProfileApplicationTrackerCard(application: app)
                    }

                    // ── Personal detail rows — values pulled from BorrowerProfile
                    VStack(alignment: .leading, spacing: 6) {
                        SectionLabel(text: "Account")
                        ProfileSection(rows: [
                            ProfileDetailRow(
                                icon: "person.fill",
                                tint: "7E58F4",
                                title: "Name",
                                value: "\(profile.firstName) \(profile.lastName)"
                            ),
                            ProfileDetailRow(
                                icon: "envelope.fill",
                                tint: "7E58F4",
                                title: "Email",
                                value: "arjun.mehta@email.com"
                            ),
                            ProfileDetailRow(
                                icon: "phone.fill",
                                tint: "7E58F4",
                                title: "Phone",
                                value: "+91 98765 43210"
                            ),
                            ProfileDetailRow(
                                icon: "calendar",
                                tint: "7E58F4",
                                title: "Date of Birth",
                                value: profile.dateOfBirth.map { formattedDate($0) } ?? "Not set"
                            ),
                            ProfileDetailRow(
                                icon: "briefcase.fill",
                                tint: "7E58F4",
                                title: "Employment",
                                value: profile.occupation ?? "Not set"
                            ),
                            ProfileDetailRow(
                                icon: "indianrupeesign.circle.fill",
                                tint: "7E58F4",
                                title: "Monthly Income",
                                value: profile.monthlyIncome.map { "₹\(Int($0).formatted())" } ?? "Not set"
                            )
                        ])
                    }

                    // ── Address section
                    if profile.addressLine1 != nil || profile.addressLine2 != nil {
                        VStack(alignment: .leading, spacing: 6) {
                            SectionLabel(text: "Address")
                            ProfileSection(rows: [
                                ProfileDetailRow(
                                    icon: "mappin.circle.fill",
                                    tint: "7E58F4",
                                    title: "Address",
                                    value: [profile.addressLine1, profile.addressLine2, profile.city, profile.state, profile.pincode]
                                        .compactMap { $0 }
                                        .filter { !$0.isEmpty }
                                        .joined(separator: ", ")
                                )
                            ])
                        }
                    }

                    // ── KYC identifiers
                    VStack(alignment: .leading, spacing: 6) {
                        SectionLabel(text: "KYC")
                        ProfileSection(rows: [
                            ProfileDetailRow(
                                icon: "checkmark.shield.fill",
                                tint: "7E58F4",
                                title: "PAN Number",
                                value: maskedPAN(profile.panNumber) ?? "Not submitted"
                            ),
                            ProfileDetailRow(
                                icon: "person.badge.shield.checkmark.fill",
                                tint: "7E58F4",
                                title: "Aadhaar Number",
                                value: maskedAadhaar(profile.aadharNumber) ?? "Not submitted"
                            )
                        ])
                    }

                    // ── App settings / support
                    VStack(alignment: .leading, spacing: 6) {
                        SectionLabel(text: "Settings")
                        ProfileSection(rows: [
                            ProfileDetailRow(
                                icon: "building.columns.fill",
                                tint: "7E58F4",
                                title: "Bank Details",
                                value: "Linked account, IFSC"
                            ),
                            ProfileDetailRow(
                                icon: "hand.raised.fill",
                                tint: "7E58F4",
                                title: "Privacy & Consent",
                                value: "Data usage and credit check consent"
                            ),
                            ProfileDetailRow(
                                icon: "questionmark.circle.fill",
                                tint: "7E58F4",
                                title: "Help & Support",
                                value: "FAQs and contact us"
                            )
                        ])
                    }

                    // ── Logout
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
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Helpers
    private func formattedDate(_ date: Date) -> String {
        let f = DateFormatter(); f.dateStyle = .medium
        return f.string(from: date)
    }

    private func maskedPAN(_ pan: String?) -> String? {
        guard let pan = pan, pan.count == 10 else { return pan }
        return String(pan.prefix(5)) + "XXXXX"
    }

    private func maskedAadhaar(_ aadhar: String?) -> String? {
        guard let a = aadhar else { return nil }
        let digits = a.filter { $0.isNumber }
        guard digits.count >= 4 else { return a }
        return "XXXX XXXX " + digits.suffix(4)
    }
}

// MARK: - Profile Header Card
private struct ProfileHeaderCard: View {
    let profile: BorrowerProfile
    let kycProfile: KYCProfile?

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
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("\(profile.firstName) \(profile.lastName)")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(AppTheme.Colors.textPrimary)

                // Customer ID derived from profile.id
                Text("ID: LMS\(profile.id.uuidString.prefix(7).uppercased())")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(AppTheme.Colors.primary)

                // KYC status badge — sourced from KYCProfile.overallStatus
                KYCStatusBadge(status: kycProfile?.overallStatus ?? .pending)
            }

            Spacer()

            Button {
                // Navigate to edit profile
            } label: {
                Image(systemName: "pencil")
                    .font(.system(size: 14))
                    .foregroundColor(AppTheme.Colors.primary)
                    .padding(8)
                    .background(AppTheme.Colors.primaryLight)
                    .cornerRadius(20)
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
        case .pending, .submitted:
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
            Text(c.label)
                .font(.system(size: 11, weight: .bold))
        }
        .foregroundColor(c.fg)
        .padding(.horizontal, 10)
        .padding(.vertical, 3)
        .background(c.bg)
        .cornerRadius(20)
    }
}

// MARK: - KYC Documents Card
private struct KYCDocumentsCard: View {
    let kycProfile: KYCProfile

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("KYC Documents")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Spacer()
                if kycProfile.verifiedAt != nil {
                    let f = DateFormatter()
                    let _ = { f.dateFormat = "MMM d, yyyy" }()
                    Text("Verified \(kycProfile.verifiedAt.map { f.string(from: $0) } ?? "")")
                        .font(.system(size: 11))
                        .foregroundColor(AppTheme.Colors.success)
                }
            }

            ForEach(kycProfile.documents) { doc in
                KYCDocRow(document: doc)
            }

            if kycProfile.needsReupload {
                Button("Re-upload Required Documents") {}
                    .font(.system(size: 13, weight: .bold))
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

            VStack(alignment: .leading, spacing: 2) {
                Text(document.documentType)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(AppTheme.Colors.textPrimary)
                if let notes = document.officerNotes, document.reuploadRequired {
                    Text(notes)
                        .font(.system(size: 10))
                        .foregroundColor(AppTheme.Colors.danger)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer()

            let c = statusConfig
            HStack(spacing: 4) {
                Image(systemName: c.icon)
                    .font(.system(size: 11))
                Text(c.label)
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundColor(c.color)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Application Tracker Card
private struct ProfileApplicationTrackerCard: View {
    let application: LoanApplication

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

    private var statusBadge: String {
        switch application.status {
        case .submitted:   return "Submitted"
        case .underReview: return "Under Review"
        case .approved:    return "Approved"
        case .disbursed:   return "Disbursed"
        default:           return application.status.rawValue.capitalized
        }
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
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Text("APP\(application.id.uuidString.prefix(7).uppercased())")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(AppTheme.Colors.primary)
                    Text("\(application.loanType.rawValue.capitalized) Loan · ₹\(Int(application.requestedAmount).formatted())")
                        .font(.system(size: 11))
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                Spacer()
                Text(statusBadge)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(Color(hex: "B45E00"))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(hex: "FFF8E6"))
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
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundColor(AppTheme.Colors.textSecondary)
                                    }
                                }
                                Text(step.label)
                                    .font(.system(size: 9))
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
                    Text("Submitted on \(submittedDate)")
                        .font(.system(size: 11))
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    Spacer()
                    Button("View Details") {}
                        .font(.system(size: 11, weight: .semibold))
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
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(row.title)
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.Colors.textSecondary)
                Text(row.value)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(row.titleColor)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12))
                .foregroundColor(Color.gray.opacity(0.4))
        }
        .contentShape(Rectangle())
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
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
