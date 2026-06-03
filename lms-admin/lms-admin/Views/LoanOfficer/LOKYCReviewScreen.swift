import SwiftUI

// MARK: - LO KYC Review Screen
// Ported from the loan officer team's KYCReviewScreen.swift.

struct LOKYCReviewScreen: View {
    @Environment(\.dismiss) private var dismiss
    let profile: LOKYCProfileModel
    let viewModel: LOKYCViewModel
    @State private var documents: [LOKYCDocument] = []
    @State private var showApproveAlert  = false
    @State private var selectedDocument: LOKYCDocument? = nil
    @State private var showSuccessAlert = false
    @State private var showReuploadSuccessAlert = false
    @State private var localStatus: LOKYCStatus? = nil
    @State private var isSubmitting = false

    var verifiedCount: Int { documents.filter { $0.status == .verified }.count }
    var allReviewed: Bool  { !documents.contains { $0.status == .pending } }
    var hasRejected: Bool  { documents.contains { $0.status == .rejected || $0.status == .missing || $0.status == .resubmit } }

    var currentStatus: LOKYCStatus { localStatus ?? profile.status }

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 10) {

                    // Header
                    VStack(alignment: .leading, spacing: 6) {
                        Text(profile.borrowerName)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Text("Customer ID: \(String(profile.id.prefix(8)))")
                            .font(.system(size: 13))
                            .foregroundColor(AppTheme.Colors.textSecondary)

                        HStack(spacing: 12) {
                            HStack(spacing: 4) {
                                ForEach(documents.sorted { d1, d2 in
                                    let s: (LOKYCDocument) -> Int = { d in
                                        switch d.status {
                                        case .verified: return 3
                                        case .resubmit: return 2
                                        case .rejected: return 1
                                        default:        return 0
                                        }
                                    }
                                    return s(d1) > s(d2)
                                }) { doc in
                                    Capsule()
                                        .fill(doc.status == .verified ? AppTheme.Colors.success :
                                              doc.status == .rejected ? AppTheme.Colors.danger :
                                              doc.status == .resubmit ? AppTheme.Colors.warning :
                                              Color.gray.opacity(0.18))
                                        .frame(height: 6)
                                }
                            }
                            Text("\(verifiedCount)/\(documents.count)")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(AppTheme.Colors.success)
                                .layoutPriority(1)
                        }
                        .padding(.vertical, 4)

                        Text("\(verifiedCount) of \(documents.count) documents verified")
                            .font(.system(size: 12))
                            .foregroundColor(AppTheme.Colors.textSecondary)
                    }

                    SectionLabel(text: "Documents").padding(.top, 10)

                    ForEach(Array(documents.enumerated()), id: \.element.id) { _, doc in
                        Button { selectedDocument = doc } label: {
                            documentRow(doc)
                        }
                    }

                    Spacer(minLength: 100)
                }
                .padding()
            }

            // Fixed bottom button
            VStack(spacing: 0) {
                if currentStatus == .verified {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.shield.fill")
                        Text("KYC Approved")
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(AppTheme.Colors.success)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.medium))
                    .cornerRadius(50)
                    .padding()
                } else if currentStatus == .reuploadRequired {
                    HStack(spacing: 8) {
                        Image(systemName: "clock.fill")
                        Text("Re-upload Requested")
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(AppTheme.Colors.warning)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.medium))
                    .cornerRadius(50)
                    .padding()
                } else {
                    Button {
                        if !allReviewed {
                            showApproveAlert = true
                        } else if hasRejected {
                            requestReupload()
                        } else {
                            approveKYC()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            if isSubmitting {
                                ProgressView().tint(.white)
                                Text("Processing...")
                            } else {
                                if allReviewed && !hasRejected { Image(systemName: "checkmark.shield.fill") }
                                else if allReviewed && hasRejected { Image(systemName: "exclamationmark.triangle.fill") }
                                
                                Text(allReviewed ? (hasRejected ? "Request Re-upload" : "Approve All KYC") : "Verify Remaining")
                            }
                        }
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(allReviewed ? (hasRejected ? AppTheme.Colors.warning : AppTheme.Colors.success) : AppTheme.Colors.primary)
                        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.medium))
                        .cornerRadius(50)
                    }
                    .padding()
                    .disabled(isSubmitting)
                }
            }
        }
        .background(AppTheme.Colors.background)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { 
            documents = profile.documents 
            localStatus = profile.status
        }
        .alert("KYC Verification", isPresented: $showApproveAlert) {
            Button("OK") {}
        } message: {
            Text("Not all documents are verified yet. Please review all documents before making a decision.")
        }
        .sheet(item: $selectedDocument) { doc in
            if let idx = documents.firstIndex(where: { $0.id == doc.id }) {
                let binding = $documents[idx]
                NavigationStack { 
                    LODocumentViewerScreen(
                        document: binding,
                        onVerify: {
                            guard let kycId = Optional(profile.id), let docId = binding.wrappedValue.networkId else { return false }
                            return await viewModel.verifyDocument(kycId: kycId, documentId: docId)
                        },
                        onResubmit: { notes in
                            guard let kycId = Optional(profile.id), let docId = binding.wrappedValue.networkId else { return false }
                            return await viewModel.requestResubmission(kycId: kycId, documentId: docId, notes: notes)
                        }
                    ) 
                }
            }
        }
    }

    private func approveKYC() {
        isSubmitting = true
        Task {
            let success = await viewModel.updateOverallStatus(kycId: profile.id, status: "verified")
            await MainActor.run {
                isSubmitting = false
                if success {
                    localStatus = .verified
                }
            }
        }
    }

    private func requestReupload() {
        isSubmitting = true
        Task {
            let success = await viewModel.updateOverallStatus(kycId: profile.id, status: "reupload_required")
            await MainActor.run {
                isSubmitting = false
                if success {
                    localStatus = .reuploadRequired
                }
            }
        }
    }


    @ViewBuilder
    func documentRow(_ doc: LOKYCDocument) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: AppTheme.Radius.small)
                    .fill(doc.status == .verified ? AppTheme.Colors.successLight :
                          doc.status == .rejected ? AppTheme.Colors.danger.opacity(0.1) :
                          AppTheme.Colors.primaryLight)
                    .frame(width: 40, height: 40)
                Image(systemName: doc.status.icon)
                    .font(.system(size: 16))
                    .foregroundColor(doc.status.color)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(doc.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(doc.type)
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
            Spacer()
            LOStatusBadge(text: doc.status.rawValue, color: doc.status.color)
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
    NavigationStack { LOKYCReviewScreen(
        profile: LOKYCProfileModel(id: "mock-kyc-id", status: .pending, borrowerName: "Priya Mehta", documents: []),
        viewModel: LOKYCViewModel()
    ) }
}
