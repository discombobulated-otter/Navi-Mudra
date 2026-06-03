// ApplicationTrackerCard.swift
// lms

import SwiftUI

struct ApplicationTrackerCard: View {
    let application: LoanApplication
    var viewModel: BorrowerViewModel
    var onCorrectApplication: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("APPLICATION TRACKER")
                        .font(.caption2.bold())
                        .foregroundColor(AppTheme.Colors.primary)
                        .kerning(1.2)
                    
                    Text("\(application.loanType.rawValue.capitalized) Loan Status")
                        .font(.title3.bold())
                        .foregroundColor(AppTheme.Colors.textPrimary)
                }
                Spacer()
                
                Text("₹\(Int(application.requestedAmount).formatted())")
                    .font(.subheadline.bold())
                    .foregroundColor(AppTheme.Colors.primary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(AppTheme.Colors.primaryLight)
                    .cornerRadius(8)
            }
            
            VStack(alignment: .leading, spacing: 0) {
                let steps = application.trackingSteps ?? []
                ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                    TrackStepRow(
                        step: step,
                        isFirst: index == 0,
                        isLast: index == steps.count - 1
                    )
                }
            }
            
            if application.status == .draft, let officerRemarks = application.officerRemarks, !officerRemarks.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(AppTheme.Colors.warning)
                        Text("Remarks from Loan Officer")
                            .font(.subheadline.bold())
                            .foregroundColor(AppTheme.Colors.textPrimary)
                    }
                    Text(officerRemarks)
                        .font(.footnote)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(AppTheme.Colors.warningLight.opacity(0.2))
                .cornerRadius(AppTheme.Radius.medium)
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.Radius.medium)
                        .stroke(AppTheme.Colors.warning.opacity(0.4), lineWidth: 1)
                )
                
                Button {
                    onCorrectApplication?()
                } label: {
                    HStack {
                        Spacer()
                        Image(systemName: "pencil.and.ellipsis.rectangle")
                        Text("Correct & Resubmit Application")
                            .font(.subheadline.bold())
                        Spacer()
                    }
                    .foregroundColor(.white)
                    .padding()
                    .background(AppTheme.Colors.primary)
                    .cornerRadius(AppTheme.Radius.medium)
                }
                .buttonStyle(.plain)
            } else if application.status == .rejected {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "xmark.octagon.fill")
                            .foregroundColor(AppTheme.Colors.danger)
                        Text("Application Rejected")
                            .font(.subheadline.bold())
                            .foregroundColor(AppTheme.Colors.textPrimary)
                    }
                    
                    if let reason = application.rejectionReason, !reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text("Reason: \(reason)")
                            .font(.footnote)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    
                    if let mgrRemarks = application.managerRemarks, !mgrRemarks.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text("Remarks: \(mgrRemarks)")
                            .font(.footnote)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(AppTheme.Colors.danger.opacity(0.1))
                .cornerRadius(AppTheme.Radius.medium)
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.Radius.medium)
                        .stroke(AppTheme.Colors.danger.opacity(0.3), lineWidth: 1)
                )
                
                Button {
                    onCorrectApplication?()
                } label: {
                    HStack {
                        Spacer()
                        Image(systemName: "arrow.counterclockwise")
                        Text("Apply Again")
                            .font(.subheadline.bold())
                        Spacer()
                    }
                    .foregroundColor(.white)
                    .padding()
                    .background(AppTheme.Colors.primary)
                    .cornerRadius(AppTheme.Radius.medium)
                }
                .buttonStyle(.plain)
            }
            
            Divider()
            
            NavigationLink {
                ChatScreen(applicationId: application.id, viewModel: viewModel)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.footnote)
                    Text("Chat with Loan Officer")
                        .font(.subheadline.bold())
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2.bold())
                }
                .foregroundColor(AppTheme.Colors.primary)
                .padding(.top, 4)
            }
            .buttonStyle(.plain)
        }
        .cardStyle()
    }
}

struct TrackStepRow: View {
    let step: ApplicationTrackStep
    let isFirst: Bool
    let isLast: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // Timeline node column
            VStack(spacing: 0) {
                // Dot
                Group {
                    switch step.status {
                    case .completed:
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(AppTheme.Colors.success)
                            .font(.title3)
                    case .inProgress:
                        Circle()
                            .strokeBorder(AppTheme.Colors.warning, lineWidth: 3)
                            .background(Circle().fill(AppTheme.Colors.warningLight))
                            .frame(width: 18, height: 18)
                    case .pending:
                        Circle()
                            .fill(AppTheme.Colors.textSecondary.opacity(0.3))
                            .frame(width: 12, height: 12)
                            .padding(3)
                    }
                }
                .frame(width: 20, height: 20)
                
                // Connecting line to next step
                if !isLast {
                    Rectangle()
                        .fill(step.status == .completed ? AppTheme.Colors.success.opacity(0.5) : AppTheme.Colors.textSecondary.opacity(0.2))
                        .frame(width: 2)
                        .frame(minHeight: 24)
                }
            }
            
            // Content column
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top) {
                    Text(step.title)
                        .font(.subheadline.weight(step.status == .inProgress ? .bold : .semibold))
                        .foregroundColor(step.status == .pending ? AppTheme.Colors.textSecondary : AppTheme.Colors.textPrimary)
                    
                    Spacer()
                    
                    if let date = step.date {
                        Text(formatDate(date))
                            .font(.caption2)
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }
                }
                
                Text(step.description)
                    .font(.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    .padding(.bottom, 12)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM dd, yyyy"
        return formatter.string(from: date)
    }
}
