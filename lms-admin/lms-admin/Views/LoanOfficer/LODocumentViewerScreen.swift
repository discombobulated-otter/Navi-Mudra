import SwiftUI
import WebKit

// MARK: - LO Document Viewer Screen
// Shows the actual document image loaded from S3 signed URL.
// Actions: Verify or Request Resubmit (no Reject).

struct LODocumentViewerScreen: View {

    @Binding var document: LOKYCDocument
    var isReadOnly: Bool = false
    
    var onVerify: (() async -> Bool)? = nil
    var onResubmit: ((String) async -> Bool)? = nil
    
    @Environment(\.dismiss) private var dismiss

    @State private var showResubmitAlert = false
    @State private var resubmitReason    = ""
    @State private var isProcessing      = false
    @State private var showFullScreenViewer = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {

                    // Document preview — load actual image from URL
                    ZStack(alignment: .topTrailing) {
                        documentPreview
                        
                        if document.url != nil {
                            Button {
                                showFullScreenViewer = true
                            } label: {
                                Image(systemName: "arrow.up.left.and.arrow.down.right")
                                    .padding(10)
                                    .background(Color.black.opacity(0.6))
                                    .foregroundColor(.white)
                                    .clipShape(Circle())
                            }
                            .padding(8)
                        }
                    }

                    // Details
                    VStack(alignment: .leading, spacing: 14) {
                        SectionLabel(text: "Details")
                        detailRow(label: "Document Name", value: document.name)
                        detailRow(label: "Category",      value: document.type)
                        if !isReadOnly {
                            detailRow(label: "Current Status", value: document.status.rawValue)
                        }
                        if !document.remarks.isEmpty {
                            detailRow(label: "Officer Notes", value: document.remarks)
                        }
                    }
                    .padding()
                    .background(AppTheme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))

                    Spacer(minLength: 40)
                }
                .padding()
            }

            // Action buttons — only Resubmit and Verify
            if !isReadOnly && document.status != .verified {
                actionButtons
                    .padding(.horizontal)
                    .padding(.bottom, 24)
            }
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
            }
        }
        .alert("Request Resubmission", isPresented: $showResubmitAlert) {
            TextField("Enter reason...", text: $resubmitReason)
            Button("Request", role: .destructive) {
                Task {
                    let notes = resubmitReason.isEmpty ? "Resubmission requested" : resubmitReason
                    if let onResubmit = onResubmit {
                        isProcessing = true
                        let success = await onResubmit(notes)
                        isProcessing = false
                        if success {
                            document.status  = .resubmit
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
        .fullScreenCover(isPresented: $showFullScreenViewer) {
            FullScreenDocumentViewer(document: document)
        }
    }

    // MARK: - Document Preview

    @ViewBuilder
    var documentPreview: some View {
        if let urlString = document.url, let url = URL(string: urlString) {
            if urlString.lowercased().contains(".pdf") {
                DocumentWebViewer(url: url)
                    .frame(minHeight: 400)
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.medium))
                    .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
            } else {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        ZStack {
                            RoundedRectangle(cornerRadius: AppTheme.Radius.medium)
                                .fill(AppTheme.Colors.primaryLight.opacity(0.3))
                                .frame(minHeight: 300)
                            ProgressView()
                                .scaleEffect(1.2)
                        }
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.medium))
                            .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
                    case .failure:
                        placeholderView(message: "Failed to load image")
                    @unknown default:
                        placeholderView(message: "Document preview")
                    }
                }
            }
        } else {
            placeholderView(message: "No preview available")
        }
    }

    func placeholderView(message: String) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: AppTheme.Radius.medium)
                .fill(AppTheme.Colors.primaryLight.opacity(0.5))
                .frame(height: 300)
            VStack(spacing: 12) {
                Image(systemName: "doc.text.fill")
                    .font(.system(size: 56))
                    .foregroundColor(AppTheme.Colors.primary.opacity(0.6))
                Text(document.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(message)
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.Colors.textSecondary)
            }
        }
    }

    // MARK: - Action Buttons

    var actionButtons: some View {
        HStack(spacing: 12) {
            Button {
                resubmitReason = ""
                showResubmitAlert = true
            } label: {
                Text("Resubmit")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(AppTheme.Colors.warning)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(AppTheme.Colors.warning.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 50))
                    .overlay(
                        RoundedRectangle(cornerRadius: 50)
                            .stroke(AppTheme.Colors.warning.opacity(0.3), lineWidth: 1)
                    )
            }

            Button {
                Task {
                    if let onVerify = onVerify {
                        isProcessing = true
                        let success = await onVerify()
                        isProcessing = false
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
                HStack(spacing: 6) {
                    if isProcessing {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "checkmark.circle.fill")
                    }
                    Text("Verify")
                }
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(AppTheme.Colors.success)
                .clipShape(RoundedRectangle(cornerRadius: 50))
            }
            .disabled(isProcessing)
        }
    }

    // MARK: - Helpers

    func detailRow(label: String, value: String) -> some View {
        HStack {
            Text(label).font(.system(size: 14)).foregroundColor(AppTheme.Colors.textSecondary)
            Spacer()
            Text(value).font(.system(size: 14, weight: .semibold)).foregroundColor(AppTheme.Colors.textPrimary)
        }
    }
}

// MARK: - WebKit PDF Viewer

struct DocumentWebViewer: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let request = URLRequest(url: url)
        webView.load(request)
    }
}

// MARK: - Full Screen Viewer
struct FullScreenDocumentViewer: View {
    let document: LOKYCDocument
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if let urlString = document.url, let url = URL(string: urlString) {
                    DocumentWebViewer(url: url)
                        .ignoresSafeArea(edges: .bottom)
                } else {
                    Text("No document URL")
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

#Preview {
    LODocumentViewerScreen(
        document: .constant(LOKYCDocument(name: "Aadhaar Card (Front)", type: "Identity", status: .pending, remarks: ""))
    )
}
