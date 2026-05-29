import SwiftUI

// MARK: - Shared UI Components for the Loan Officer Section
// Ported from the loan officer team's SharedComponents.swift and
// Theme/AppTheme.swift — adapted so they don't redeclare types already
// in the main app's AppTheme.swift (App theme/AppTheme.swift).

// MARK: - Color Extensions (officer-team colours not in main AppTheme)

extension Color {
    static let lavenderMist    = AppTheme.Colors.background
    static let indigoTwilight  = AppTheme.Colors.primary
    static let softMint        = AppTheme.Colors.successLight
    static let softOrange      = AppTheme.Colors.warningLight
    static let softRed         = Color(hex: "FFF0F0")
    static let softPurple      = AppTheme.Colors.primaryLight
    static let borderLavender  = Color(hex: "E2DDFD")
    static let cardWhite       = AppTheme.Colors.surface
}

extension LinearGradient {
    static let indigoPurple = LinearGradient(
        colors: [AppTheme.Colors.primary, .purple],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let indigoLight = LinearGradient(
        colors: [AppTheme.Colors.primary, AppTheme.Colors.primary.opacity(0.7)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
}

// MARK: - Application Tracker Stepper

struct ApplicationTrackerStepper: View {
    let stage: ApplicationStage

    var currentStep: Int {
        switch stage {
        case .kycPending, .missingDocs:         return 1
        case .riskReview, .reVerification:      return 2
        case .approved, .rejected:              return 3
        case .sanctioned, .disbursed:           return 4
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Track Application")
                    .font(AppTheme.Font.callout.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Spacer()
                Text(stage.rawValue)
                    .font(AppTheme.Font.caption.bold())
                    .foregroundColor(stage.color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(stage.color.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            HStack(alignment: .top, spacing: 0) {
                stepItem(stepNumber: 1, title: "Applied",      isActive: currentStep >= 1, isCompleted: currentStep > 1)
                stepLine(isActive: currentStep > 1)
                stepItem(stepNumber: 2, title: "KYC Details",  isActive: currentStep >= 2, isCompleted: currentStep > 2)
                stepLine(isActive: currentStep > 2)
                stepItem(stepNumber: 3, title: "Under Review", isActive: currentStep >= 3, isCompleted: currentStep > 3)
                stepLine(isActive: currentStep > 3)
                stepItem(stepNumber: 4, title: "Sanctioned",   isActive: currentStep >= 4, isCompleted: currentStep > 4)
            }
            .padding(.top, 4)
        }
        .padding()
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
    }

    @ViewBuilder
    func stepItem(stepNumber: Int, title: String, isActive: Bool, isCompleted: Bool) -> some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(isCompleted || isActive ? AppTheme.Colors.primary : AppTheme.Colors.primary.opacity(0.1))
                    .frame(width: 28, height: 28)
                if isCompleted {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                } else {
                    Text("\(stepNumber)")
                        .font(AppTheme.Font.footnote.bold())
                        .foregroundColor(isActive ? .white : AppTheme.Colors.primary)
                }
            }
            Text(title)
                .font(AppTheme.Font.caption2)
                .foregroundColor(isActive ? AppTheme.Colors.textPrimary : AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(width: 70)
        }
    }

    @ViewBuilder
    func stepLine(isActive: Bool) -> some View {
        Rectangle()
            .fill(isActive ? AppTheme.Colors.primary : AppTheme.Colors.primary.opacity(0.1))
            .frame(height: 2)
            .frame(maxWidth: .infinity)
            .offset(y: 14)
    }
}

// MARK: - Application Card

struct LOApplicationCard: View {
    let application: LOLoanApplication

    var body: some View {
        HStack(spacing: 16) {
            RoundedRectangle(cornerRadius: 3)
                .fill(AppTheme.Colors.primary)
                .frame(width: 4, height: 60)

            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(application.borrower.name)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Text("ID: \(application.id)")
                            .font(.system(size: 12))
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                    Spacer()
                    Text(application.loanType.rawValue)
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(AppTheme.Colors.primaryLight)
                        .foregroundColor(AppTheme.Colors.primary)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.system(size: 11))
                        Text(application.submissionDate, style: .date)
                            .font(.system(size: 12))
                    }
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    Spacer()
                    Text(application.amount)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(AppTheme.Colors.primary)
                }
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(AppTheme.Colors.textSecondary)
                .padding(.leading, 4)
        }
        .padding()
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
        .shadow(color: Color.black.opacity(0.02), radius: 6, x: 0, y: 3)
    }
}

// MARK: - Activity Row

struct ActivityRow: View {
    let title: String
    let subtitle: String
    var icon: String = "circle.fill"
    var color: Color = AppTheme.Colors.primary

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.12))
                    .frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(AppTheme.Font.caption)
                    .foregroundColor(color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AppTheme.Font.body.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(subtitle)
                    .font(AppTheme.Font.footnote)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
            Spacer()
        }
    }
}

// MARK: - KYC Document Row

struct LOKYCDocumentRow: View {
    let document: LOKYCDocument

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "doc.fill")
                .foregroundColor(AppTheme.Colors.primary)
                .frame(width: 36, height: 36)
                .background(AppTheme.Colors.primaryLight)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.small))

            VStack(alignment: .leading, spacing: 4) {
                Text(document.name)
                    .font(AppTheme.Font.body.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(document.type)
                    .font(AppTheme.Font.footnote)
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
            Spacer()
            LOStatusBadge(text: document.status.rawValue, color: document.status.color)
        }
        .padding()
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
    }
}

// MARK: - Risk Score Gauge

struct LORiskScoreGauge: View {
    let score: Int
    let maxScore: Int

    var scoreColor: Color {
        if score <= 35 { return AppTheme.Colors.success }
        else if score <= 65 { return AppTheme.Colors.warning }
        else { return AppTheme.Colors.danger }
    }

    var label: String {
        if score <= 35 { return "Low Risk" }
        else if score <= 65 { return "Medium Risk" }
        else { return "High Risk" }
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("RISK ASSESSMENT")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    .tracking(1.5)
                Spacer()
            }
            ZStack {
                let strokeWidth: CGFloat = 16
                let gaugeSize:   CGFloat = 180
                let radius = (gaugeSize - strokeWidth) / 2
                let fraction = Double(score) / Double(maxScore)
                let clampedFraction = max(0.0, min(1.0, fraction))

                Circle()
                    .trim(from: 0, to: 0.75)
                    .stroke(Color.gray.opacity(0.12),
                            style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
                    .rotationEffect(.degrees(135))
                    .frame(width: gaugeSize, height: gaugeSize)

                Circle()
                    .trim(from: 0, to: 0.75 * clampedFraction)
                    .stroke(LinearGradient(
                        colors: [AppTheme.Colors.success, AppTheme.Colors.warning, AppTheme.Colors.danger],
                        startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
                    .rotationEffect(.degrees(135))
                    .frame(width: gaugeSize, height: gaugeSize)
                    .shadow(color: scoreColor.opacity(0.2), radius: 6, x: 0, y: 3)

                GeometryReader { _ in
                    let angleDegrees = 135.0 + (270.0 * clampedFraction)
                    let angleRadians = angleDegrees * .pi / 180.0
                    let xOffset = radius * cos(angleRadians)
                    let yOffset = radius * sin(angleRadians)
                    ZStack {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 22, height: 22)
                            .shadow(color: Color.black.opacity(0.25), radius: 3, x: 0, y: 1.5)
                            .overlay(Circle().stroke(scoreColor, lineWidth: 4.5))
                    }
                    .position(x: gaugeSize / 2 + xOffset, y: gaugeSize / 2 + yOffset)
                }
                .frame(width: gaugeSize, height: gaugeSize)

                VStack(spacing: 2) {
                    Text("\(score)")
                        .font(.system(size: 44, weight: .black))
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Text("OUT OF \(maxScore)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .tracking(1.0)
                        .padding(.bottom, 4)
                    Text(label.uppercased())
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(scoreColor)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .shadow(color: scoreColor.opacity(0.3), radius: 4, x: 0, y: 2)
                }
                .offset(y: 10)
            }
            .frame(height: 140)
            .padding(.top, 10)

            HStack(spacing: 20) {
                loLegendItem(title: "Low Risk",    range: "0-35",   color: AppTheme.Colors.success)
                loLegendItem(title: "Medium Risk", range: "36-65",  color: AppTheme.Colors.warning)
                loLegendItem(title: "High Risk",   range: "66-100", color: AppTheme.Colors.danger)
            }
            .padding(.top, 8)
        }
        .padding(.vertical, 4)
    }

    func loLegendItem(title: String, range: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 11, weight: .bold)).foregroundColor(AppTheme.Colors.textPrimary)
                Text(range).font(.system(size: 9, weight: .semibold)).foregroundColor(AppTheme.Colors.textSecondary)
            }
        }
    }
}

// MARK: - EMI Alert Card

struct LOEMIAlertCard: View {
    let borrowerName: String
    let amount: String
    let dueInfo: String
    var daysOverdue: Int = 0

    var urgencyColor: Color {
        daysOverdue >= 5 ? AppTheme.Colors.danger : AppTheme.Colors.warning
    }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(urgencyColor)
                .font(.title3)
            VStack(alignment: .leading, spacing: 4) {
                Text(borrowerName).font(AppTheme.Font.body.bold()).foregroundColor(AppTheme.Colors.textPrimary)
                Text(amount).font(AppTheme.Font.callout.bold()).foregroundColor(AppTheme.Colors.textPrimary)
                Text(dueInfo).font(AppTheme.Font.footnote).foregroundColor(urgencyColor)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundColor(AppTheme.Colors.textSecondary)
        }
        .padding()
        .background(urgencyColor.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
    }
}

// MARK: - Filter Chip

struct LOFilterChip: View {
    let label: String
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Text(label).font(AppTheme.Font.footnote.bold())
            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill").font(AppTheme.Font.caption)
            }
        }
        .foregroundColor(AppTheme.Colors.primary)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(AppTheme.Colors.primaryLight)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

// MARK: - Status Badge (LO-prefixed to avoid conflict with main app's StatusBadge)

struct LOStatusBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(AppTheme.Font.footnote.bold())
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(color.opacity(0.15))
            .foregroundColor(color)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.small))
    }
}

// MARK: - Empty State View (LO-prefixed)

struct LOEmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 48))
                .foregroundColor(AppTheme.Colors.textSecondary.opacity(0.5))
            Text(title)
                .font(AppTheme.Font.title3)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Text(subtitle)
                .font(AppTheme.Font.body)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(40)
    }
}

// MARK: - Primary Action Button (LO-prefixed)

struct LOPrimaryActionButton: View {
    let title: String
    let icon: String?
    var color: Color = AppTheme.Colors.primary

    init(_ title: String, icon: String? = nil, color: Color = AppTheme.Colors.primary) {
        self.title = title
        self.icon  = icon
        self.color = color
    }

    var body: some View {
        HStack(spacing: 8) {
            if let icon = icon { Image(systemName: icon) }
            Text(title).font(AppTheme.Font.callout.bold())
        }
        .foregroundColor(.white)
        .frame(maxWidth: .infinity)
        .padding()
        .background(color)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.button))
    }
}

// MARK: - Info Row (LO-prefixed)

struct LOInfoRow: View {
    let label: String
    let value: String
    var valueColor: Color = AppTheme.Colors.textPrimary

    var body: some View {
        HStack {
            Text(label).font(AppTheme.Font.body).foregroundColor(AppTheme.Colors.textSecondary)
            Spacer()
            Text(value).font(AppTheme.Font.body.bold()).foregroundColor(valueColor)
        }
    }
}

// MARK: - Navigation Top Bar Actions + Modifier

struct LONavigationTopBarActions: View {
    let unreadCount: Int
    let onBell: () -> Void
    let onProfile: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button(action: onBell) {
                ZStack(alignment: .topTrailing) {
//                    Image(systemName: "bell")
//                        .font(.system(size: 16, weight: .semibold))
//                        .foregroundColor(AppTheme.Colors.textPrimary)
//                        .frame(width: 36, height: 36)
                    
                    Image(systemName: "bell.fill")
                        .font(.body)
                        .foregroundStyle(.black)
                    
                    if unreadCount > 0 {
                        ZStack {
//                            Circle().fill(Color.red).frame(width: 14, height: 14)
//                            Text("\(min(unreadCount, 9))")
//                                .font(.system(size: 8, weight: .bold))
//                                .foregroundColor(.white)
                            Circle()
                                .fill(.red)
                                .frame(width: 8, height: 8)
                                .offset(x: 2, y: -2)
                        }
//                        .offset(x: -2, y: 5)
                    }
                }
            }
            .buttonStyle(.plain)
            .padding(10)

//            Rectangle()
//                .fill(Color.gray.opacity(0.15))
//                .frame(width: 1, height: 18)

            Button(action: onProfile) {
//                Image(systemName: "person.circle")
//                    .font(.system(size: 18, weight: .semibold))
//                    .foregroundColor(AppTheme.Colors.textPrimary)
//                    .frame(width: 36, height: 36)
                ZStack {
                    Circle()
                        .stroke(.black, lineWidth: 1.5)
                        .frame(width: 32, height: 32)
                    
                    Image(systemName: "person.fill")
                        .font(.caption)
                        .foregroundStyle(.black)
                }
            }
            .buttonStyle(.plain)
            .padding(10)
        }
//        .background(AppTheme.Colors.surface)
//        .clipShape(Capsule())
//        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 1.5)
    }
}

struct LOTopBarActionsModifier: ViewModifier {
    let enabled: Bool
    let officer: BankEmployee?
    @State private var showNotifications = false
    @State private var showProfile = false
    @State private var hasUnreadNotifications = true

    func body(content: Content) -> some View {
        content
            .toolbar {
                if enabled {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        LONavigationTopBarActions(
                            unreadCount: hasUnreadNotifications ? 1 : 0,
                            onBell: { showNotifications = true },
                            onProfile: { showProfile = true }
                        )
                    }
                }
            }
            .sheet(isPresented: $showNotifications, onDismiss: {
                // Mark notifications as read when the sheet is dismissed
                hasUnreadNotifications = false
            }) {
                LONotificationsScreen()
                    .presentationDragIndicator(.visible)
            }
            .navigationDestination(isPresented: $showProfile) {
                if let officer = officer {
                    LOOfficerProfileScreen(officer: officer)
                } else {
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
                }
            }
    }
}

extension View {
    func withTopBarActions(enabled: Bool = true, officer: BankEmployee? = nil) -> some View {
        modifier(LOTopBarActionsModifier(enabled: enabled, officer: officer))
    }
}
