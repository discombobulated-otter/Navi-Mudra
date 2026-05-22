// SetupProgressCard.swift
// lms

import SwiftUI

struct SetupProgressCard: View {
    let session: BorrowerSession
    private struct SetupStep { let label: String; let done: Bool }
    private var steps: [SetupStep] {
        let kycDone   = session.kycProfile?.isVerified ?? false
        let applyDone = session.isOnboardingComplete && kycDone && !session.applications.isEmpty
        return [
            SetupStep(label: "Account\nCreated", done: true),
            SetupStep(label: "KYC\nVerified",    done: kycDone),
            SetupStep(label: "Apply\nfor Loan",  done: applyDone)
        ]
    }
    private var doneCount: Int { steps.filter(\.done).count }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Setup progress")
                    .font(.system(size: 14, weight: .bold)).foregroundColor(AppTheme.Colors.textPrimary)
                Spacer()
                Text("\(doneCount) of \(steps.count) done")
                    .font(.system(size: 12, weight: .semibold)).foregroundColor(AppTheme.Colors.primary)
            }
            ProgressView(value: Double(doneCount), total: Double(steps.count))
                .tint(AppTheme.Colors.primary).scaleEffect(x: 1, y: 1.5)
            HStack {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    Spacer(minLength: 0)
                    VStack(spacing: 4) {
                        ZStack {
                            Circle()
                                .fill(step.done ? AppTheme.Colors.primary : AppTheme.Colors.background)
                                .overlay(Circle().strokeBorder(
                                    !step.done && index == doneCount ? AppTheme.Colors.primary : Color.clear,
                                    lineWidth: 2))
                                .frame(width: 24, height: 24)
                            if step.done {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold)).foregroundColor(.white)
                            } else {
                                Text("\(index + 1)")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(index == doneCount
                                                     ? AppTheme.Colors.primary
                                                     : AppTheme.Colors.textSecondary)
                            }
                        }
                        Text(step.label)
                            .font(.system(size: 9)).multilineTextAlignment(.center)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .cardStyle()
    }
}
