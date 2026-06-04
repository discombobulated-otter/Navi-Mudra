//
//  BorrowerClosureCertificateView.swift
//  lms
//
//  Created by AI Agent on 04/06/26.
//

import SwiftUI

// MARK: - Borrower Closure Certificate View
struct BorrowerClosureCertificateView: View {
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
    
    // The closure date will be the max of all EMI payment dates, or today if not found
    private var closureDate: Date {
        guard let l = loan else { return Date() }
        let paidEMIs = l.emiSchedule.filter { $0.status == .paid }.compactMap { $0.paidDate }
        return paidEMIs.max() ?? Date()
    }
    
    var body: some View {
        ZStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    if let loan = loan, let app = application {
                        letterPaperView(loan: loan, app: app)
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
            .navigationTitle("Closure Certificate")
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
    private func letterPaperView(loan: ActiveLoan, app: LoanApplication) -> some View {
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
                    
                    Text("LOAN CLOSURE CERTIFICATE")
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
                    Text("Ref: NW-\(loan.id.uuidString.prefix(8).uppercased())")
                        .font(.caption2.bold())
                        .foregroundColor(AppTheme.Colors.textSecondary)
                    Text("Date: \(formatDate(closureDate, format: "MMMM d, yyyy"))")
                        .font(.caption2)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                }
                Spacer()
                Text("STATUS: CLOSED")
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
                
                Text("This is to certify that your \(app.loanType.rawValue.capitalized) Loan account disbursed on \(formatDate(loan.disbursedDate, format: "MMMM d, yyyy")) has been paid in full. There are no outstanding dues, and the loan account has been permanently closed.")
                    .font(.caption)
                    .foregroundColor(AppTheme.Colors.textPrimary)
                    .lineSpacing(4)
            }
            
            // Financial Parameters Table
            VStack(spacing: 0) {
                tableRow(label: "Disbursed Amount", value: "₹\(Int(loan.disbursedAmount).formatted())", isBold: true)
                Divider()
                tableRow(label: "Interest Rate", value: String(format: "%.1f%% p.a. (Fixed)", app.interestRate!))
                Divider()
                tableRow(label: "Total Amount Repaid", value: "₹\(Int(loan.totalRepaidAmount).formatted())")
                Divider()
                tableRow(label: "Date of Closure", value: formatDate(closureDate, format: "MMM d, yyyy"))
                Divider()
                tableRow(label: "Account Status", value: "Closed (No Dues)")
            }
            .background(AppTheme.Colors.background.opacity(0.5))
            .cornerRadius(AppTheme.Radius.small)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Radius.small)
                    .stroke(Color.gray.opacity(0.15), lineWidth: 1)
            )
            
            // Terms and conditions
            VStack(alignment: .leading, spacing: 6) {
                Text("Notes:")
                    .font(.caption.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                
                Text("1. This certificate confirms that the borrower has satisfied all financial obligations regarding this loan.\n2. Navi Mudra Finance will update the credit bureaus reflecting the closed status of this account.\n3. Any lien or hypothecation (if applicable) is hereby lifted.")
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
                    .foregroundColor(AppTheme.Colors.success.opacity(0.2))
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
            Text("Certificate not available")
                .font(.headline)
                .foregroundColor(AppTheme.Colors.textPrimary)
            Text("We couldn't generate the closure certificate. Ensure the loan is fully closed.")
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
    private func generatePDFSnapshot(loan: ActiveLoan, app: LoanApplication) -> URL? {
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
                    
                    Text("LOAN CLOSURE CERTIFICATE")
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
                    Text("Ref: NW-\(loan.id.uuidString.prefix(8).uppercased())")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.gray)
                    Text("Date: \(formatDate(closureDate, format: "MMMM d, yyyy"))")
                        .font(.system(size: 10))
                        .foregroundColor(.gray)
                }
                Spacer()
                Text("STATUS: CLOSED")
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
                
                Text("This is to certify that your \(app.loanType.rawValue.capitalized) Loan account disbursed on \(formatDate(loan.disbursedDate, format: "MMMM d, yyyy")) has been paid in full. There are no outstanding dues, and the loan account has been permanently closed.")
                    .font(.system(size: 10))
                    .foregroundColor(.black)
                    .lineSpacing(4)
            }
            
            // Financial Parameters Table
            VStack(spacing: 0) {
                pdfTableRow(label: "Disbursed Amount", value: "₹\(Int(loan.disbursedAmount).formatted())", isBold: true)
                Divider()
                pdfTableRow(label: "Interest Rate", value: String(format: "%.1f%% p.a. (Fixed)", app.interestRate!))
                Divider()
                pdfTableRow(label: "Total Amount Repaid", value: "₹\(Int(loan.totalRepaidAmount).formatted())")
                Divider()
                pdfTableRow(label: "Date of Closure", value: formatDate(closureDate, format: "MMM d, yyyy"))
                Divider()
                pdfTableRow(label: "Account Status", value: "Closed (No Dues)")
            }
            .background(Color(uiColor: .systemGray6))
            .cornerRadius(8)
            
            // Terms and conditions
            VStack(alignment: .leading, spacing: 6) {
                Text("Notes:")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.black)
                
                Text("1. This certificate confirms that the borrower has satisfied all financial obligations regarding this loan.\n2. Navi Mudra Finance will update the credit bureaus reflecting the closed status of this account.\n3. Any lien or hypothecation (if applicable) is hereby lifted.")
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
                    .foregroundColor(Color(hex: "10B981").opacity(0.2))
            }
            .padding(.top, 6)
        }
        .frame(width: 375)
        .padding(20)
        .background(Color.white)
        
        let renderer = ImageRenderer(content: printView)
        renderer.scale = 3.0
        
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("Closure_Certificate_\(loanId).pdf")
            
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
        guard let loan = loan, let app = application else { return }
        
        withAnimation {
            isSharing = true
            showShareSuccess = false
        }
        
        DispatchQueue.main.async {
            if let url = self.generatePDFSnapshot(loan: loan, app: app) {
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

// Ensure ActivityViewController is defined if it doesn't already exist globally
// If it is globally defined in BorrowerSanctionLetterView.swift, we don't need to redefine it,
// but Swift handles `#if os(iOS)` blocks fine, or we can just omit it if the compiler complains about re-declaration.
// Wait, I will omit the definition here and let it use the one from BorrowerSanctionLetterView since they are in the same module.
