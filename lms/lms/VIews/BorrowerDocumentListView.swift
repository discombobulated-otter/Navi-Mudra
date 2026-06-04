import SwiftUI

// MARK: - Borrower Document List View
/// Shows all uploaded documents for a disbursed loan application.
/// Documents are fetched on appear with signed S3 URLs for actual viewing.
struct BorrowerDocumentListView: View {
    let applicationId: UUID
    let viewModel: BorrowerViewModel

    @State private var documents: [LoanDocument] = []
    @State private var isLoading = false
    @State private var errorMessage: String? = nil

    private var verifiedCount: Int { documents.filter { $0.verified }.count }

    var body: some View {
        Group {
            if isLoading {
                loadingView
            } else if let error = errorMessage {
                errorView(message: error)
            } else if documents.isEmpty {
                emptyView
            } else {
                documentList
            }
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .navigationTitle("Uploaded Documents")
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadDocuments() }
    }

    // MARK: - Document List

    private var documentList: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                // Summary Header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(documents.count) Documents")
                            .font(.headline)
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Text("\(verifiedCount) of \(documents.count) verified")
                            .font(.caption)
                            .foregroundColor(verifiedCount == documents.count ? AppTheme.Colors.success : .orange)
                    }
                    Spacer()
                    // Overall status badge
                    HStack(spacing: 5) {
                        Image(systemName: verifiedCount == documents.count ? "checkmark.seal.fill" : "clock.fill")
                            .font(.system(size: 12))
                        Text(verifiedCount == documents.count ? "All Verified" : "Pending")
                            .font(.caption.bold())
                    }
                    .foregroundColor(verifiedCount == documents.count ? AppTheme.Colors.success : .orange)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        (verifiedCount == documents.count ? AppTheme.Colors.successLight : Color.orange.opacity(0.12))
                    )
                    .clipShape(Capsule())
                }
                .padding(16)
                .background(AppTheme.Colors.surface)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
                .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 12)

                // Document Rows
                VStack(spacing: 0) {
                    ForEach(documents) { doc in
                        NavigationLink {
                            BorrowerDocumentViewerView(document: doc)
                        } label: {
                            documentRow(doc)
                        }
                        .buttonStyle(.plain)

                        if doc.id != documents.last?.id {
                            Divider().padding(.leading, 72)
                        }
                    }
                }
                .background(AppTheme.Colors.surface)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
                .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 3)
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
    }

    // MARK: - Document Row

    private func documentRow(_ doc: LoanDocument) -> some View {
        HStack(spacing: 14) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(doc.verified ? AppTheme.Colors.successLight : AppTheme.Colors.primaryLight)
                    .frame(width: 44, height: 44)
                Image(systemName: doc.verified ? "checkmark.circle.fill" : "doc.text.fill")
                    .font(.system(size: 18))
                    .foregroundColor(doc.verified ? AppTheme.Colors.success : AppTheme.Colors.primary)
            }

            // Name & Type
            VStack(alignment: .leading, spacing: 3) {
                Text(doc.name)
                    .font(.subheadline.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                    .lineLimit(1)
                Text(doc.documentType.replacingOccurrences(of: "_", with: " ").capitalized)
                    .font(.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    .lineLimit(1)
            }

            Spacer()

            // Status badge + chevron
            VStack(alignment: .trailing, spacing: 4) {
                Text(doc.verified ? "Verified" : "Pending")
                    .font(.caption2.bold())
                    .foregroundColor(doc.verified ? AppTheme.Colors.success : .orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(doc.verified ? AppTheme.Colors.successLight : Color.orange.opacity(0.12))
                    .clipShape(Capsule())
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(AppTheme.Colors.textSecondary.opacity(0.5))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    // MARK: - Loading / Error / Empty States

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.3)
                .tint(AppTheme.Colors.primary)
            Text("Loading documents…")
                .font(.subheadline)
                .foregroundColor(AppTheme.Colors.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorView(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 44))
                .foregroundColor(AppTheme.Colors.danger)
            Text("Failed to load documents")
                .font(.headline)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Text(message)
                .font(.subheadline)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button {
                Task { await loadDocuments() }
            } label: {
                Text("Retry")
                    .font(.footnote.bold())
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .background(AppTheme.Colors.primary)
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyView: some View {
        VStack(spacing: 16) {
            Image(systemName: "folder.badge.questionmark")
                .font(.system(size: 48))
                .foregroundColor(AppTheme.Colors.textSecondary.opacity(0.5))
            Text("No Documents Found")
                .font(.headline)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Text("No documents were uploaded with this loan application.")
                .font(.subheadline)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Load Documents

    private func loadDocuments() async {
        isLoading = true
        errorMessage = nil
        do {
            documents = try await viewModel.fetchApplicationDocuments(applicationId: applicationId)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
