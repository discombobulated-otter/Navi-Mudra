import SwiftUI
import WebKit

// MARK: - Borrower Document Viewer View
/// Read-only view for a borrower to see their uploaded document.
/// Uses the same rendering logic as LODocumentViewerScreen on the admin side.
struct BorrowerDocumentViewerView: View {
    let document: LoanDocument

    @Environment(\.dismiss) private var dismiss
    @State private var showFullScreen = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {

                // ── Document Preview ──────────────────────────────────
                ZStack(alignment: .topTrailing) {
                    documentPreview

                    // Expand button
                    Button {
                        showFullScreen = true
                    } label: {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .padding(10)
                            .background(Color.black.opacity(0.6))
                            .foregroundColor(.white)
                            .clipShape(Circle())
                    }
                    .padding(8)
                }

                // ── Document Details ──────────────────────────────────
                VStack(alignment: .leading, spacing: 12) {
                    Text("Document Details")
                        .font(.footnote.bold())
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        .kerning(0.5)

                    detailRow(label: "Name", value: document.name)
                    Divider()
                    detailRow(label: "Type", value: document.documentType.replacingOccurrences(of: "_", with: " ").capitalized)
                    Divider()
                    detailRow(
                        label: "Verification",
                        value: document.verified ? "Verified" : "Pending",
                        valueColor: document.verified ? AppTheme.Colors.success : .orange
                    )
                    if let remarks = document.remarks, !remarks.isEmpty {
                        Divider()
                        detailRow(label: "Officer Notes", value: remarks)
                    }
                    Divider()
                    detailRow(
                        label: "Uploaded On",
                        value: document.uploadedAt.formatted(date: .abbreviated, time: .omitted)
                    )
                }
                .padding(16)
                .background(AppTheme.Colors.surface)
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
            }
            .padding(16)
            .padding(.bottom, 24)
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .navigationTitle(document.name)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showFullScreen) {
            BorrowerFullScreenDocumentViewer(document: document)
        }
    }

    // MARK: - Preview

    @ViewBuilder
    private var documentPreview: some View {
        let urlString = document.documentUrl.absoluteString
        if let url = URL(string: urlString) {
            if urlString.lowercased().contains(".pdf") || urlString.lowercased().contains("content-type=application") {
                BorrowerDocumentWebViewer(url: url)
                    .frame(minHeight: 420)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.medium))
                    .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
            } else {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        loadingPlaceholder
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.medium))
                            .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
                    case .failure:
                        errorPlaceholder
                    @unknown default:
                        errorPlaceholder
                    }
                }
            }
        } else {
            errorPlaceholder
        }
    }

    private var loadingPlaceholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: AppTheme.Radius.medium)
                .fill(AppTheme.Colors.primaryLight.opacity(0.3))
                .frame(minHeight: 300)
            ProgressView()
                .scaleEffect(1.2)
                .tint(AppTheme.Colors.primary)
        }
    }

    private var errorPlaceholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: AppTheme.Radius.medium)
                .fill(AppTheme.Colors.primaryLight.opacity(0.5))
                .frame(height: 300)
            VStack(spacing: 12) {
                Image(systemName: "doc.text.fill")
                    .font(.system(size: 52))
                    .foregroundColor(AppTheme.Colors.primary.opacity(0.6))
                Text(document.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text("Preview not available")
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
        }
    }

    // MARK: - Helpers

    private func detailRow(label: String, value: String, valueColor: Color = AppTheme.Colors.textPrimary) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.system(size: 14))
                .foregroundColor(AppTheme.Colors.textSecondary)
                .frame(width: 110, alignment: .leading)
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(valueColor)
                .multilineTextAlignment(.trailing)
        }
    }
}

// MARK: - WKWebView wrapper (mirrors DocumentWebViewer in admin)

struct BorrowerDocumentWebViewer: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        webView.load(URLRequest(url: url))
    }
}

// MARK: - Full Screen Viewer

struct BorrowerFullScreenDocumentViewer: View {
    let document: LoanDocument
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if let url = URL(string: document.documentUrl.absoluteString) {
                    BorrowerDocumentWebViewer(url: url)
                        .ignoresSafeArea(edges: .bottom)
                } else {
                    Text("Document URL is invalid.")
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
            }
            .navigationTitle(document.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
