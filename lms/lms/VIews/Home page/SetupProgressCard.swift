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
                    .font(.subheadline.bold()).foregroundColor(AppTheme.Colors.textPrimary)
                Spacer()
                Text("\(doneCount) of \(steps.count) done")
                    .font(.caption.bold()).foregroundColor(AppTheme.Colors.primary)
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
                                    .font(.caption2.bold())
                                    .foregroundColor(index == doneCount
                                                     ? AppTheme.Colors.primary
                                                     : AppTheme.Colors.textSecondary)
                            }
                        }
                        Text(step.label)
                            .font(.caption2).multilineTextAlignment(.center)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Setup progress, \(doneCount) of \(steps.count) done")
        .accessibilityValue(String(format: "%d percent", Int((Double(doneCount)/Double(steps.count))*100)))
    }
}
