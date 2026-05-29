import SwiftUI

// MARK: - LO Document Viewer Screen
// Ported from the loan officer team's DocumentViewerScreen.swift.
// Full-screen viewer with Verify / Reject / Resubmit actions.

struct LODocumentViewerScreen: View {

    @Binding var document: LOKYCDocument
    var kycId: String? = nil
    var viewModel: LOKYCViewModel? = nil
    @Environment(\.dismiss) private var dismiss

    @State private var showRejectAlert   = false
    @State private var rejectReason      = ""
    @State private var showResubmitAlert = false
    @State private var resubmitReason    = ""

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {

                    // Preview placeholder
                    ZStack {
                        RoundedRectangle(cornerRadius: AppTheme.Radius.medium)
                            .fill(AppTheme.Colors.primaryLight.opacity(0.5))
                            .frame(height: 360)
                        VStack(spacing: 12) {
                            Image(systemName: "doc.text.fill")
                                .font(.system(size: 56))
                                .foregroundColor(AppTheme.Colors.primary.opacity(0.6))
                            Text(document.name)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(AppTheme.Colors.textPrimary)
                            Text("Document preview")
                                .font(.system(size: 13))
                                .foregroundColor(AppTheme.Colors.textSecondary)
                        }
                    }

                    // Details
                    VStack(alignment: .leading, spacing: 14) {
                        SectionLabel(text: "Details")
                        detailRow(label: "Document Name", value: document.name)
                        detailRow(label: "Category",      value: document.type)
                        detailRow(label: "Current Status",value: document.status.rawValue)
                        if !document.remarks.isEmpty {
                            detailRow(label: "Remarks", value: document.remarks)
                        }
                    }
                    .padding()
                    .background(AppTheme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))

                    Spacer(minLength: 40)
                }
                .padding()
            }

            // Action buttons
            HStack(spacing: 12) {
                Button {
                    rejectReason = ""
                    showRejectAlert = true
                } label: {
                    actionBtn(title: "Reject", color: AppTheme.Colors.primary)
                        .cornerRadius(50)
                }
                Button {
                    resubmitReason = ""
                    showResubmitAlert = true
                } label: {
                    actionBtn(title: "Resubmit", color: AppTheme.Colors.primary)
                        .cornerRadius(50)
                }
                Button {
                    Task {
                        if let vm = viewModel, let kycId = kycId {
                            let success = await vm.updateDocumentStatus(kycId: kycId, documentId: document.networkId ?? "", status: "verified", notes: nil)
                            if success {
                                document.status  = .verified
                                document.remarks = ""
                                dismiss()
                            }
                        } else {
                            document.status  = .verified
                            document.remarks = ""
                            dismiss()
                        }
                    }
                } label: {
                    actionBtn(title: "Verify", color: AppTheme.Colors.primary)
                        .cornerRadius(50)
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
        .background(AppTheme.Colors.background)
        .navigationTitle(document.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                
                Button {
                            dismiss()
                        } label: {

                            Image(systemName: "xmark")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(AppTheme.Colors.textPrimary)
                        }
                .contentShape(Circle())
                .onTapGesture { dismiss() }
            }
        }
        
        
        .alert("Reject Document", isPresented: $showRejectAlert) {
            TextField("Enter reason...", text: $rejectReason)
            Button("Reject", role: .destructive) {
                Task {
                    let notes = rejectReason.isEmpty ? "Document rejected" : rejectReason
                    if let vm = viewModel, let kycId = kycId {
                        let success = await vm.updateDocumentStatus(kycId: kycId, documentId: document.networkId ?? "", status: "rejected", notes: notes)
                        if success {
                            document.status  = .rejected
                            document.remarks = notes
                            dismiss()
                        }
                    } else {
                        document.status  = .rejected
                        document.remarks = notes
                        dismiss()
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Please provide a reason for rejecting \(document.name).")
        }
        .alert("Request Resubmission", isPresented: $showResubmitAlert) {
            TextField("Enter reason...", text: $resubmitReason)
            Button("Request", role: .destructive) {
                Task {
                    let notes = resubmitReason.isEmpty ? "Resubmission requested" : resubmitReason
                    if let vm = viewModel, let kycId = kycId {
                        let success = await vm.updateDocumentStatus(kycId: kycId, documentId: document.networkId ?? "", status: "missing", notes: notes)
                        if success {
                            document.status  = .missing
                            document.remarks = notes
                            dismiss()
                        }
                    } else {
                        document.status  = .resubmit
                        document.remarks = notes
                        dismiss()
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Please provide a reason for requesting resubmission of \(document.name).")
        }
    }

    func detailRow(label: String, value: String) -> some View {
        HStack {
            Text(label).font(.system(size: 14)).foregroundColor(AppTheme.Colors.textSecondary)
            Spacer()
            Text(value).font(.system(size: 14, weight: .semibold)).foregroundColor(AppTheme.Colors.textPrimary)
        }
    }

    func actionBtn(title: String, color: Color) -> some View {
        Text(title)
            .font(.system(size: 15, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(color)
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    LODocumentViewerScreen(
        document: .constant(LOKYCDocument(name: "Aadhaar Card", type: "Identity", status: .verified, remarks: ""))
    )
}
