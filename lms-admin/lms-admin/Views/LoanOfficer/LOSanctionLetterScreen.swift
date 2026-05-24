import SwiftUI

// MARK: - LO Sanction Letter Screen
// Ported from the loan officer team's SanctionLetterScreen.swift.
// Generate and share a formal digital sanction letter.

struct LOSanctionLetterScreen: View {

    let application: LOLoanApplication
    @State private var editableRate   = ""
    @State private var editableTenure = ""
    @State private var termsText      = "Standard terms and conditions apply. The borrower agrees to repay the loan amount along with interest as per the agreed schedule. Failure to make timely payments may result in additional charges and legal action as per RBI guidelines."
    @State private var isGenerated    = false

    var body: some View {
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
        .onAppear {
            editableRate   = application.recommendedRate ?? application.interestRate
            editableTenure = application.tenure
        }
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
                    Text("Interest Rate").foregroundColor(.gray)
                    Spacer()
                    TextField("e.g. 8.5%", text: $editableRate)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 120)
                }
                HStack {
                    Text("Tenure").foregroundColor(.gray)
                    Spacer()
                    TextField("e.g. 20 Years", text: $editableTenure)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 120)
                }

                Text("Terms & Conditions").foregroundColor(.gray)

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
                .background(AppTheme.Colors.background)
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
            .padding(20)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .shadow(color: .black.opacity(0.05), radius: 10)

            // Actions
            HStack(spacing: 16) {
                Button { withAnimation { isGenerated = false } } label: {
                    Text("Edit")
                        .fontWeight(.semibold)
                        .foregroundColor(.indigoTwilight)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppTheme.Colors.background)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                }

                ShareLink(
                    item: generateLetterText(),
                    subject: Text("Sanction Letter - \(application.id)"),
                    message: Text("Sanction letter for \(application.borrower.name)")
                ) {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.arrow.up")
                        Text("Share").fontWeight(.semibold)
                    }
                    .foregroundColor(.white)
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
            Text(label).font(.subheadline).foregroundColor(.gray)
            Spacer()
            Text(value).font(.subheadline.bold())
        }
    }

    func generateLetterText() -> String {
        """
        LOAN SANCTION LETTER
        Date: \(Date().formatted(date: .long, time: .omitted))
        Ref: \(application.id)

        To: \(application.borrower.name)
        Address: \(application.borrower.address)

        Dear \(application.borrower.name),

        We are pleased to inform you that your \(application.loanType.rawValue) application (\(application.id)) has been sanctioned.

        Loan Amount: \(application.amount)
        Interest Rate: \(editableRate)
        Tenure: \(editableTenure)

        Terms & Conditions:
        \(termsText)

        Authorized Signatory: Loan Officer
        """
    }
}

#Preview {
    NavigationStack { LOSanctionLetterScreen(application: loSampleApplications[2]) }
}
