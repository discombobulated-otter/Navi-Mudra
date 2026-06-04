import SwiftUI
import Charts

// MARK: - LO Sanction Letter Screen
// Ported from the loan officer team's SanctionLetterScreen.swift.
// Generate and share a formal digital sanction letter.

struct LOSanctionLetterScreen: View {

    let application: LOLoanApplication
    @State private var editableRate   = ""
    @State private var editableTenure = ""
    @State private var termsText      = "Standard terms and conditions apply. The borrower agrees to repay the loan amount along with interest as per the agreed schedule. Failure to make timely payments may result in additional charges and legal action as per RBI guidelines."
    @State private var isGenerated    = false

    // Export/Share states
    @State private var isSharing = false
    @State private var showShareSuccess = false
    @State private var showingShareSheet = false
    @State private var exportURL: URL? = nil

    var body: some View {
        ZStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Sanction Letter").font(.largeTitle.bold())
                        Text("Generate and share formal loan approval").foregroundColor(.gray)
                    }

                    if !isGenerated {
                        editableSection
                    } else {
                        letterPreviewSection
                    }
                }
                .padding()
            }
            .background(AppTheme.Colors.background)
            .navigationBarTitleDisplayMode(.inline)
            
            // Modern premium HUD exporting loader overlay
            if isSharing {
                ZStack {
                    Color.black.opacity(0.35)
                        .ignoresSafeArea()
                    
                    VStack(spacing: 16) {
                        if showShareSuccess {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 48))
                                .foregroundColor(.green)
                                .transition(.scale)
                            Text("PDF Compiled!")
                                .font(.headline)
                                .foregroundColor(.primary)
                        } else {
                            ProgressView()
                                .scaleEffect(1.2)
                                .tint(AppTheme.Colors.primary)
                            Text("Generating Sanction PDF...")
                                .font(.headline)
                                .foregroundColor(.primary)
                        }
                    }
                    .padding(24)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color(uiColor: .systemBackground))
                            .shadow(color: .black.opacity(0.15), radius: 15, y: 5)
                    )
                    .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .onAppear {
            editableRate   = application.interestRate
            editableTenure = application.tenure
            
            let status = application.status.lowercased()
            if status == "sanctioned" || status == "disbursed" {
                isGenerated = true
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
}

// MARK: - Editable Section

extension LOSanctionLetterScreen {

    var editableSection: some View {
        VStack(alignment: .leading, spacing: 20) {

            VStack(alignment: .leading, spacing: 14) {
                Text("Borrower Details").font(.headline)
                LOInfoRow(label: "Name",           value: application.borrower.name)
                LOInfoRow(label: "Application ID", value: application.id)
                LOInfoRow(label: "Loan Type",      value: application.loanType.rawValue)
                LOInfoRow(label: "Loan Amount",    value: application.amount)
            }
            .cardStyle()

            VStack(alignment: .leading, spacing: 14) {
                Text("Approval Terms").font(.headline)

                HStack {
                    Text("Interest Rate").foregroundStyle(.gray)
                    Spacer()
                    TextField("e.g. 8.5%", text: $editableRate)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 120)
                }
                HStack {
                    Text("Tenure").foregroundStyle(.gray)
                    Spacer()
                    TextField("e.g. 20 Years", text: $editableTenure)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 120)
                }

                Text("Terms & Conditions").foregroundStyle(.gray)

                TextEditor(text: $termsText)
                    .frame(height: 120)
                    .padding(8)
                    .background(AppTheme.Colors.background)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.borderLavender, lineWidth: 1))
            }
            .cardStyle()

            Button { withAnimation { isGenerated = true } } label: {
                LOPrimaryActionButton("Generate Sanction Letter", icon: "doc.text.fill")
            }
        }
    }
}

// MARK: - Letter Preview

extension LOSanctionLetterScreen {

    var letterPreviewSection: some View {
        VStack(alignment: .leading, spacing: 20) {

            // Letter card
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Spacer()
                    VStack(spacing: 4) {
                        Image(systemName: "building.columns.fill")
                            .font(.title)
                            .foregroundStyle(Color.indigoTwilight)
                        Text("LOAN SANCTION LETTER")
                            .font(.headline.bold())
                            .foregroundStyle(Color.indigoTwilight)
                    }
                    Spacer()
                }

                Divider()

                Text("Date: \(Date().formatted(date: .long, time: .omitted))")
                    .font(.subheadline).foregroundStyle(.gray)
                Text("Ref: \(application.id)")
                    .font(.subheadline).foregroundStyle(.gray)

                VStack(alignment: .leading, spacing: 4) {
                    Text("To,")
                    Text(application.borrower.name).fontWeight(.bold)
                    Text(application.borrower.address).font(.subheadline).foregroundStyle(.gray)
                }

                Divider()

                Text("Dear \(application.borrower.name),")
                Text("We are pleased to inform you that your \(application.loanType.rawValue) application (\(application.id)) has been sanctioned with the following terms:")
                    .font(.subheadline)

                VStack(alignment: .leading, spacing: 10) {
                    letterDetailRow("Loan Amount",   application.amount)
                    letterDetailRow("Interest Rate", editableRate)
                    letterDetailRow("Tenure",        editableTenure)
                    letterDetailRow("Loan Type",     application.loanType.rawValue)
                }
                .padding()
                .background(AppTheme.Colors.background)
                .clipShape(RoundedRectangle(cornerRadius: 14))

                Text("Terms & Conditions:").font(.subheadline.bold())
                Text(termsText).font(.caption).foregroundStyle(.gray)

                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Authorized Signatory").font(.caption).foregroundStyle(.gray)
                        Text("Loan Officer").fontWeight(.bold)
                        Text("Senior Loan Officer").font(.caption).foregroundStyle(.gray)
                    }
                    Spacer()
                    Image(systemName: "seal.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(Color.indigoTwilight.opacity(0.3))
                }
            }
            .padding(20)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: .black.opacity(0.05), radius: 10)

            // Actions
            HStack(spacing: 16) {
                if application.status.lowercased() != "sanctioned" && application.status.lowercased() != "disbursed" {
                    Button { withAnimation { isGenerated = false } } label: {
                        Text("Edit")
                            .fontWeight(.semibold)
                            .foregroundColor(.indigoTwilight)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppTheme.Colors.background)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                    }
                }

                Button {
                    triggerShare()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.arrow.up")
                        Text("Share PDF").fontWeight(.semibold)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.indigoTwilight)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                }
            }
        }
    }

    func letterDetailRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.subheadline).foregroundStyle(.gray)
            Spacer()
            Text(value).font(.subheadline.bold())
        }
    }

    @MainActor
    private func generatePDFSnapshot() -> URL? {
        let letterView = VStack(alignment: .leading, spacing: 18) {
            HStack {
                Spacer()
                VStack(spacing: 4) {
                    Image(systemName: "building.columns.fill")
                        .font(.title)
                        .foregroundColor(.indigoTwilight)
                    Text("LOAN SANCTION LETTER")
                        .font(.headline.bold())
                        .foregroundColor(.indigoTwilight)
                }
                Spacer()
            }

            Divider()

            Text("Date: \(Date().formatted(date: .long, time: .omitted))")
                .font(.subheadline).foregroundColor(.gray)
            Text("Ref: \(application.id)")
                .font(.subheadline).foregroundColor(.gray)

            VStack(alignment: .leading, spacing: 4) {
                Text("To,")
                Text(application.borrower.name).fontWeight(.bold)
                Text(application.borrower.address).font(.subheadline).foregroundColor(.gray)
            }

            Divider()

            Text("Dear \(application.borrower.name),")
            Text("We are pleased to inform you that your \(application.loanType.rawValue) application (\(application.id)) has been sanctioned with the following terms:")
                .font(.subheadline)

            VStack(alignment: .leading, spacing: 10) {
                letterDetailRow("Loan Amount",   application.amount)
                letterDetailRow("Interest Rate", editableRate)
                letterDetailRow("Tenure",        editableTenure)
                letterDetailRow("Loan Type",     application.loanType.rawValue)
            }
            .padding()
            .background(Color(uiColor: .systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 14))

            Text("Terms & Conditions:").font(.subheadline.bold())
            Text(termsText).font(.caption).foregroundColor(.gray)

            Divider()

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Authorized Signatory").font(.caption).foregroundColor(.gray)
                    Text("Loan Officer").fontWeight(.bold)
                    Text("Senior Loan Officer").font(.caption).foregroundColor(.gray)
                }
                Spacer()
                Image(systemName: "seal.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.indigoTwilight.opacity(0.3))
            }
        }
        .frame(width: 375)
        .padding(20)
        .background(Color.white)
        
        let renderer = ImageRenderer(content: letterView)
        renderer.scale = 3.0
        
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("Sanction_Letter_\(application.id).pdf")
            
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

    private func triggerShare() {
        withAnimation {
            isSharing = true
            showShareSuccess = false
        }
        
        DispatchQueue.main.async {
            if let url = self.generatePDFSnapshot() {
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

#Preview {
    NavigationStack { LOSanctionLetterScreen(application: loSampleApplications[2]) }
}
