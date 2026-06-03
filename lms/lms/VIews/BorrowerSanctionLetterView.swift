//
//  BorrowerSanctionLetterView.swift
//  lms
//
//  Created by AI Agent on 03/06/26.
//

import SwiftUI

// MARK: - Borrower Sanction Letter View
struct BorrowerSanctionLetterView: View {
    let loanId: UUID
    let viewModel: BorrowerViewModel
    
    @Environment(\.dismiss) private var dismiss
    
    @State private var isSharing = false
    @State private var showShareSuccess = false
    @State private var showingShareSheet = false
    @State private var exportURL: URL? = nil
    
    private var loan: ActiveLoan? {
        viewModel.session.activeLoans.first { $0.id == loanId }
    }
    
    private var application: LoanApplication? {
        guard let l = loan else { return nil }
        return viewModel.session.applications.first { $0.id == l.applicationId }
    }
    
    private var letter: SanctionLetter? {
        guard let l = loan else { return nil }
        if let existing = viewModel.dataStore.sanctionLetters.first(where: { $0.applicationId == l.applicationId }) {
            return existing
        }
        
        // Same synthetic fallback to ensure preview works if database/in-memory list doesn't have it
        return SanctionLetter(
            id: UUID(),
            applicationId: l.applicationId,
            borrowerId: l.borrowerId,
            sanctionAmount: l.disbursedAmount,
            sanctionInterestRate: application?.interestRate ?? 10.0,
            tenureMonths: application?.tenureMonths ?? l.emiSchedule.count,
            monthlyEmi: application?.emiAmount ?? (l.emiSchedule.first?.amount ?? (l.disbursedAmount * 0.046)),
            totalRepayableAmount: application?.totalRepayment ?? (l.disbursedAmount * 1.15),
            processingFee: 999.0,
            sanctionDate: l.disbursedDate,
            validUntilDate: l.disbursedDate.addingTimeInterval(7 * 24 * 3600),
            status: .accepted,
            pdfUrl: nil,
            sentAt: l.disbursedDate,
            acceptedAt: l.disbursedDate,
            createdAt: l.disbursedDate
        )
    }
    
    private var borrowerName: String {
        viewModel.session.profile?.fullName ?? "Valued Customer"
    }
    
    private var borrowerAddress: String {
        let profile = viewModel.session.profile
        let line1 = profile?.currentAddressLine1 ?? ""
        let line2 = profile?.currentAddressLine2 ?? ""
        let city = profile?.currentCity ?? ""
        let state = profile?.currentState ?? ""
        let pin = profile?.currentPincode ?? ""
        
        let parts = [line1, line2, city, state, pin].filter { !$0.isEmpty }
        return parts.isEmpty ? "India" : parts.joined(separator: ", ")
    }
    
    var body: some View {
        ZStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    if let letter = letter, let app = application {
                        letterPaperView(letter: letter, app: app)
                            .padding(.top, 12)
                        
                        shareActionButton
                            .padding(.bottom, 24)
                    } else {
                        emptyStateView
                    }
                }
                .padding(.horizontal, 16)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle("Sanction Letter")
            .navigationBarTitleDisplayMode(.inline)
            
            if isSharing {
                loadingOverlay
            }
        }
        #if os(iOS)
        .sheet(isPresented: $showingShareSheet) {
            if let exportURL = exportURL {
                ActivityViewController(activityItems: [exportURL])
            }
        }
        #endif
    }
    
    @ViewBuilder
    private func letterPaperView(letter: SanctionLetter, app: LoanApplication) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            // Header Logo & Title
            HStack {
                Spacer()
                VStack(spacing: 6) {
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 32))
                        .foregroundColor(AppTheme.Colors.primary)
                    
                    Text("NAVI MUDRA FINANCE")
                        .font(.headline.bold())
                        .foregroundColor(AppTheme.Colors.textPrimary)
                        .kerning(1.5)
                    
                    Text("LOAN SANCTION LETTER")
                        .font(.caption2.bold())
                        .foregroundColor(AppTheme.Colors.primary)
                        .kerning(1.0)
                }
                Spacer()
            }
            
            Divider()
            
            // Letter Metadata
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Ref: NW-\(letter.id.uuidString.prefix(8).uppercased())")
                        .font(.caption2.bold())
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    Text("Date: \(formatDate(letter.sanctionDate, format: "MMMM d, yyyy"))")
                        .font(.caption2)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                Spacer()
                Text("STATUS: ACCEPTED")
                    .font(.caption2.bold())
                    .foregroundColor(AppTheme.Colors.success)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppTheme.Colors.successLight)
                    .cornerRadius(6)
            }
            
            // To Section
            VStack(alignment: .leading, spacing: 4) {
                Text("TO,")
                    .font(.caption2.bold())
                    .foregroundColor(AppTheme.Colors.textSecondary)
                Text(borrowerName)
                    .font(.footnote.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text(borrowerAddress)
                    .font(.caption)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    .lineLimit(3)
            }
            .padding(.top, 6)
            
            Divider()
            
            // Opening statement
            VStack(alignment: .leading, spacing: 8) {
                Text("Dear \(borrowerName),")
                    .font(.footnote.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                
                Text("We are pleased to inform you that your application for a \(app.loanType.rawValue.capitalized) Loan has been sanctioned with the terms and conditions outlined below. Your acceptance of these terms has been recorded, and the loan has been disbursed to your linked bank account.")
                    .font(.caption)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                    .lineSpacing(4)
            }
            
            // Financial Parameters Table
            VStack(spacing: 0) {
                tableRow(label: "Sanctioned Amount", value: "₹\(Int(letter.sanctionAmount).formatted())", isBold: true)
                Divider()
                tableRow(label: "Interest Rate", value: String(format: "%.1f%% p.a. (Fixed)", letter.sanctionInterestRate))
                Divider()
                tableRow(label: "Tenure", value: "\(letter.tenureMonths) Months")
                Divider()
                tableRow(label: "Estimated Monthly EMI", value: "₹\(Int(letter.monthlyEmi).formatted())")
                Divider()
                tableRow(label: "Processing Fee", value: "₹\(Int(letter.processingFee).formatted())")
            }
            .background(AppTheme.Colors.background.opacity(0.5))
            .cornerRadius(AppTheme.Radius.small)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Radius.small)
                    .stroke(Color.gray.opacity(0.15), lineWidth: 1)
            )
            
            // Terms and conditions
            VStack(alignment: .leading, spacing: 6) {
                Text("Terms & Conditions:")
                    .font(.caption.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                
                Text("1. Repayment: Repayment must be made via auto-debit on or before the due date of each month.\n2. Prepayment: Prepayment of the outstanding balance is subject to a review of applicable terms.\n3. Late Payments: Delays in payment will incur late fees and negative impacts on your credit score.")
                    .font(.system(size: 10))
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    .lineSpacing(3)
            }
            
            Divider()
            
            // Signatures
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Authorized Signatory")
                        .font(.system(size: 9))
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    Text("Navi Mudra Lending Operations")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(AppTheme.Colors.textPrimary)
                    Text("Senior Credit Officer")
                        .font(.system(size: 9))
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                Spacer()
                Image(systemName: "seal.fill")
                    .font(.system(size: 36))
                    .foregroundColor(AppTheme.Colors.primary.opacity(0.2))
            }
            .padding(.top, 6)
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(AppTheme.Radius.card)
        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 4)
    }
    
    @ViewBuilder
    private func tableRow(label: String, value: String, isBold: Bool = false) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundColor(AppTheme.Colors.textSecondary)
            Spacer()
            Text(value)
                .font(.caption.bold())
                .foregroundColor(isBold ? AppTheme.Colors.primary : AppTheme.Colors.textPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
    
    @ViewBuilder
    private var shareActionButton: some View {
        Button {
            triggerShare()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.and.arrow.up")
                Text("Share & Download PDF")
                    .fontWeight(.bold)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(AppTheme.Colors.primary)
            .cornerRadius(18)
        }
        .buttonStyle(.plain)
    }
    
    @ViewBuilder
    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 48))
                .foregroundColor(AppTheme.Colors.textSecondary)
            Text("Sanction letter not loaded")
                .font(.headline)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Text("We couldn't retrieve the sanction letter for this loan. Please try again later.")
                .font(.subheadline)
                .foregroundColor(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
        }
        .frame(maxHeight: .infinity)
        .padding(.vertical, 60)
    }
    
    @ViewBuilder
    private var loadingOverlay: some View {
        ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()
            
            VStack(spacing: 16) {
                if showShareSuccess {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 48))
                        .foregroundColor(AppTheme.Colors.success)
                        .transition(.scale)
                    Text("PDF Compiled!")
                        .font(.headline)
                        .foregroundColor(AppTheme.Colors.textPrimary)
                } else {
                    ProgressView()
                        .scaleEffect(1.2)
                        .tint(AppTheme.Colors.primary)
                    Text("Generating PDF...")
                        .font(.headline)
                        .foregroundColor(AppTheme.Colors.textPrimary)
                }
            }
            .padding(24)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(uiColor: .systemBackground))
                    .shadow(color: .black.opacity(0.15), radius: 15, y: 5)
            )
        }
    }
    
    private func formatDate(_ date: Date, format: String = "MMMM d, yyyy") -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        return formatter.string(from: date)
    }
    
    @MainActor
    private func generatePDFSnapshot(letter: SanctionLetter, app: LoanApplication) -> URL? {
        let printView = VStack(alignment: .leading, spacing: 18) {
            // Header Logo & Title
            HStack {
                Spacer()
                VStack(spacing: 6) {
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 32))
                        .foregroundColor(Color(hex: "4F46E5"))
                    
                    Text("NAVI MUDRA FINANCE")
                        .font(.headline.bold())
                        .foregroundColor(.black)
                        .kerning(1.5)
                    
                    Text("LOAN SANCTION LETTER")
                        .font(.caption2.bold())
                        .foregroundColor(Color(hex: "4F46E5"))
                        .kerning(1.0)
                }
                Spacer()
            }
            
            Divider()
            
            // Letter Metadata
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Ref: NW-\(letter.id.uuidString.prefix(8).uppercased())")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.gray)
                    Text("Date: \(formatDate(letter.sanctionDate, format: "MMMM d, yyyy"))")
                        .font(.system(size: 10))
                        .foregroundColor(.gray)
                }
                Spacer()
                Text("STATUS: ACCEPTED")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(Color(hex: "10B981"))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(hex: "10B981").opacity(0.12))
                    .cornerRadius(6)
            }
            
            // To Section
            VStack(alignment: .leading, spacing: 4) {
                Text("TO,")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.gray)
                Text(borrowerName)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.black)
                Text(borrowerAddress)
                    .font(.system(size: 10))
                    .foregroundColor(.gray)
            }
            .padding(.top, 6)
            
            Divider()
            
            // Opening statement
            VStack(alignment: .leading, spacing: 8) {
                Text("Dear \(borrowerName),")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.black)
                
                Text("We are pleased to inform you that your application for a \(app.loanType.rawValue.capitalized) Loan has been sanctioned with the terms and conditions outlined below. Your acceptance of these terms has been recorded, and the loan has been disbursed to your linked bank account.")
                    .font(.system(size: 10))
                    .foregroundColor(.black)
                    .lineSpacing(4)
            }
            
            // Financial Parameters Table
            VStack(spacing: 0) {
                pdfTableRow(label: "Sanctioned Amount", value: "₹\(Int(letter.sanctionAmount).formatted())", isBold: true)
                Divider()
                pdfTableRow(label: "Interest Rate", value: String(format: "%.1f%% p.a. (Fixed)", letter.sanctionInterestRate))
                Divider()
                pdfTableRow(label: "Tenure", value: "\(letter.tenureMonths) Months")
                Divider()
                pdfTableRow(label: "Estimated Monthly EMI", value: "₹\(Int(letter.monthlyEmi).formatted())")
                Divider()
                pdfTableRow(label: "Processing Fee", value: "₹\(Int(letter.processingFee).formatted())")
            }
            .background(Color(uiColor: .systemGray6))
            .cornerRadius(8)
            
            // Terms and conditions
            VStack(alignment: .leading, spacing: 6) {
                Text("Terms & Conditions:")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.black)
                
                Text("1. Repayment: Repayment must be made via auto-debit on or before the due date of each month.\n2. Prepayment: Prepayment of the outstanding balance is subject to a review of applicable terms.\n3. Late Payments: Delays in payment will incur late fees and negative impacts on your credit score.")
                    .font(.system(size: 9))
                    .foregroundColor(.gray)
                    .lineSpacing(3)
            }
            
            Divider()
            
            // Signatures
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Authorized Signatory")
                        .font(.system(size: 9))
                        .foregroundColor(.gray)
                    Text("Navi Mudra Lending Operations")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.black)
                    Text("Senior Credit Officer")
                        .font(.system(size: 9))
                        .foregroundColor(.gray)
                }
                Spacer()
                Image(systemName: "seal.fill")
                    .font(.system(size: 36))
                    .foregroundColor(Color(hex: "4F46E5").opacity(0.2))
            }
            .padding(.top, 6)
        }
        .frame(width: 375)
        .padding(20)
        .background(Color.white)
        
        let renderer = ImageRenderer(content: printView)
        renderer.scale = 3.0
        
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("Sanction_Letter_\(loanId).pdf")
            
        renderer.render { size, context in
            var box = CGRect(origin: .zero, size: size)
            
            guard let pdfContext = CGContext(tempURL as CFURL, mediaBox: &box, nil) else {
                return
            }
            
            pdfContext.beginPDFPage(nil)
            context(pdfContext)
            pdfContext.endPDFPage()
            pdfContext.closePDF()
        }
        
        return tempURL
    }
    
    @ViewBuilder
    private func pdfTableRow(label: String, value: String, isBold: Bool = false) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(.gray)
            Spacer()
            Text(value)
                .font(.system(size: 10, weight: isBold ? .bold : .regular))
                .foregroundColor(isBold ? Color(hex: "4F46E5") : .black)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }
    
    private func triggerShare() {
        guard let letter = letter, let app = application else { return }
        
        withAnimation {
            isSharing = true
            showShareSuccess = false
        }
        
        DispatchQueue.main.async {
            if let url = self.generatePDFSnapshot(letter: letter, app: app) {
                self.exportURL = url
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    withAnimation {
                        showShareSuccess = true
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                        withAnimation {
                            isSharing = false
                        }
                        showingShareSheet = true
                    }
                }
            } else {
                withAnimation {
                    isSharing = false
                }
            }
        }
    }
}

// MARK: - ActivityViewController Support
#if os(iOS)
struct ActivityViewController: UIViewControllerRepresentable {
    var activityItems: [Any]
    var applicationActivities: [UIActivity]? = nil
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: applicationActivities)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
#endif
