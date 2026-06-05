//


import SwiftUI
import Foundation

// MARK: - Flow Step

enum LoanApplicationStep: Int, CaseIterable {
    case loanDetails    = 1
    case personalDetails = 2
    case uploadDocuments = 3
}

// MARK: - Uploaded Document Item
// Local representation of a file chosen by the borrower before it becomes a LoanDocument.

struct UploadedDocumentItem: Identifiable {
    let id = UUID()
    let requiredType: LoanDocumentRequirement
    var fileName: String
    var fileURL: URL
    var fileType: AttachedFileType
    var fileData: Data?  // Raw bytes for S3 upload; nil when item is a pre-existing remote URL
    var isUploading: Bool = false
}

enum AttachedFileType {
    case pdf
    case image

    var displayLabel: String {
        switch self {
        case .pdf:   return "PDF"
        case .image: return "JPG/PNG"
        }
    }

    var systemIcon: String {
        switch self {
        case .pdf:   return "doc.richtext"
        case .image: return "photo"
        }
    }
}

// MARK: - Loan Document Requirement
// Per-loan-type document list. Decoupled from LoanProductDocument so the UI
// can show richer labels regardless of what the seed data contains.

struct LoanDocumentRequirement: Identifiable, Hashable {
    let id = UUID()
    let documentType: String   // matches LoanDocument.documentType
    let displayName: String    // shown in UI
    let hint: String           // helper text below upload row
    let isMandatory: Bool

    static func requirements(for loanType: LoanType) -> [LoanDocumentRequirement] {
        var docs: [LoanDocumentRequirement] = commonDocs

        switch loanType {
        case .home:
            docs += [
                LoanDocumentRequirement(documentType: "Property Documents",
                    displayName: "Property Documents",
                    hint: "Sale deed / allotment letter / title deed",
                    isMandatory: true),
                LoanDocumentRequirement(documentType: "Building Plan",
                    displayName: "Approved Building Plan",
                    hint: "Municipality-approved building plan",
                    isMandatory: true),
                LoanDocumentRequirement(documentType: "Encumbrance Certificate",
                    displayName: "Encumbrance Certificate",
                    hint: "EC from sub-registrar's office",
                    isMandatory: true),
                LoanDocumentRequirement(documentType: "NOC Builder",
                    displayName: "NOC from Builder / Society",
                    hint: "No-objection certificate from builder",
                    isMandatory: false),
            ]

        case .vehicle:
            docs += [
                LoanDocumentRequirement(documentType: "Vehicle Quotation",
                    displayName: "Vehicle Quotation",
                    hint: "Pro-forma invoice from the dealer",
                    isMandatory: true),
                LoanDocumentRequirement(documentType: "RC Book",
                    displayName: "RC Book (used vehicle only)",
                    hint: "Registration certificate of the vehicle",
                    isMandatory: false),
                LoanDocumentRequirement(documentType: "Insurance Document",
                    displayName: "Vehicle Insurance",
                    hint: "Current insurance policy document",
                    isMandatory: false),
            ]

        case .education:
            docs += [
                LoanDocumentRequirement(documentType: "Admission Letter",
                    displayName: "Admission Letter",
                    hint: "Offer / admission letter from institution",
                    isMandatory: true),
                LoanDocumentRequirement(documentType: "Fee Structure",
                    displayName: "Fee Structure",
                    hint: "Official fee schedule from the institution",
                    isMandatory: true),
                LoanDocumentRequirement(documentType: "Academic Records",
                    displayName: "Academic Records",
                    hint: "Last qualifying exam marksheets",
                    isMandatory: true),
            ]

        case .business:
            docs += [
                LoanDocumentRequirement(documentType: "Business Registration",
                    displayName: "Business Registration Proof",
                    hint: "GST certificate / shop act / MOA",
                    isMandatory: true),
                LoanDocumentRequirement(documentType: "GST Returns",
                    displayName: "GST Returns (last 2 years)",
                    hint: "GSTR-3B or annual returns",
                    isMandatory: true),
                LoanDocumentRequirement(documentType: "Business Bank Statement",
                    displayName: "Current Account Statement",
                    hint: "Last 12 months current account statement",
                    isMandatory: true),
            ]

        case .gold:
            docs += [
                LoanDocumentRequirement(documentType: "Gold Valuation",
                    displayName: "Gold Valuation Certificate",
                    hint: "Certified jeweller valuation report",
                    isMandatory: true),
                LoanDocumentRequirement(documentType: "Gold Ownership Proof",
                    displayName: "Proof of Gold Ownership",
                    hint: "Purchase receipt or inheritance documents",
                    isMandatory: false),
            ]

        case .personal, .quick:
            // personal and quick loans only need the common docs
            break

        case .insurance:
            docs += [
                LoanDocumentRequirement(documentType: "Insurance Policy",
                    displayName: "Insurance Policy Document",
                    hint: "Current active policy document",
                    isMandatory: true),
                LoanDocumentRequirement(documentType: "Premium Receipts",
                    displayName: "Premium Payment Receipts",
                    hint: "Last 2 years premium receipts",
                    isMandatory: true),
            ]

        case .taxation:
            docs += [
                LoanDocumentRequirement(documentType: "Tax Demand Notice",
                    displayName: "Tax Demand / Assessment Order",
                    hint: "IT department notice or assessment order",
                    isMandatory: true),
            ]

        case .government:
            docs += [
                LoanDocumentRequirement(documentType: "Government ID",
                    displayName: "Government Employee ID",
                    hint: "Departmental ID card + appointment letter",
                    isMandatory: true),
                LoanDocumentRequirement(documentType: "Service Certificate",
                    displayName: "Service Certificate",
                    hint: "Issued by the government department",
                    isMandatory: true),
            ]
        }

        return docs
    }

    // Common income + bank docs required for every loan type
    private static var commonDocs: [LoanDocumentRequirement] {[
        LoanDocumentRequirement(documentType: "Income Proof",
            displayName: "Income Proof",
            hint: "Salary slips (3 months) or ITR with P&L (2 years)",
            isMandatory: true),
        LoanDocumentRequirement(documentType: "Bank Statement",
            displayName: "Bank Statement",
            hint: "Last 6 months statement (salary / savings account)",
            isMandatory: true),
    ]}
}

// MARK: - Flow ViewModel

@Observable
final class LoanApplicationFlowViewModel {

    // Navigation
    var currentStep: LoanApplicationStep = .loanDetails
    var isSubmitting: Bool = false
    var submissionError: String?
    var isSubmitted: Bool = false
    var submittedApplication: LoanApplication?

    // Step 1 — Loan Details
    var requestedAmount: Double
    var tenureMonths: Int

    // Step 2 — Personal Details (auto-filled, but editable)
    var firstName: String = ""
    var lastName: String = ""
    var dateOfBirth: Date = Date()
    var gender: String = ""
    var panNumber: String = ""
    var aadharNumber: String = ""
    var addressLine1: String = ""
    var addressLine2: String = ""
    var city: String = ""
    var state: String = ""
    var pincode: String = ""
    var occupation: String = ""
    var companyName: String = ""
    var monthlyIncome: String = ""
    var existingDebts: String = ""
    var creditScoreText: String = ""
    var loanPurpose: String = ""

    // Step 3 — Documents
    var uploadedDocuments: [UploadedDocumentItem] = []
    
    // AI Suggestion State
    var suggestedRate: Double? = nil
    var suggestionExplanation: String? = nil
    var isFetchingRate: Bool = false

    // Derived
    let product: LoanProduct
    var draftApplication: LoanApplication?
    var existingApplicationId: UUID?

    var requiredDocuments: [LoanDocumentRequirement] {
        if product.requiredDocuments.isEmpty {
            return LoanDocumentRequirement.requirements(for: product.loanType)
        }
        
        let hardcoded = LoanDocumentRequirement.requirements(for: product.loanType)
        return product.requiredDocuments.map { sDoc in
            let match = hardcoded.first(where: { $0.documentType == sDoc.documentType })
            return LoanDocumentRequirement(
                documentType: sDoc.documentType,
                displayName: match?.displayName ?? sDoc.documentType,
                hint: match?.hint ?? "",
                isMandatory: sDoc.isMandatory
            )
        }
    }

    var mandatoryDocuments: [LoanDocumentRequirement] {
        requiredDocuments.filter { $0.isMandatory }
    }

    var allMandatoryUploaded: Bool {
        mandatoryDocuments.allSatisfy { req in
            uploadedDocuments.contains { $0.requiredType.documentType == req.documentType }
        }
    }

    var uploadedCount: Int { uploadedDocuments.count }
    var totalDocCount: Int { requiredDocuments.count }

    // EMI estimate (reducing balance, using effective rate = interestRate + penaltyRate)
    var estimatedMonthlyEMI: Double {
        let effectiveRate = product.interestRate + product.penaltyRate
        let r = (effectiveRate / 100.0) / 12.0
        let n = Double(tenureMonths)
        guard r > 0, n > 0 else { return requestedAmount / Double(tenureMonths) }
        return requestedAmount * r * pow(1 + r, n) / (pow(1 + r, n) - 1)
    }

    init(product: LoanProduct, existingApplication: LoanApplication? = nil) {
        self.product = product
        self.requestedAmount = existingApplication?.requestedAmount ?? (product.minimumAmount + product.maximumAmount) / 2
        self.tenureMonths = existingApplication?.tenureMonths ?? (product.minimumTenure + product.maximumTenure) / 2

        if let existing = existingApplication {
            // For rejected applications: pre-fill fields as a convenience but DO NOT
            // carry over the application ID. submit() will create a brand-new application
            // on the server (you cannot re-submit a rejected application).
            let isRejected = existing.status == .rejected
            self.existingApplicationId = isRejected ? nil : existing.id
            self.draftApplication      = isRejected ? nil : existing

            // Pre-fill documents from the previous application regardless of status,
            // but only map loan documents (not KYC docs injected by the server).
            let hardcoded = LoanDocumentRequirement.requirements(for: product.loanType)
            let requirements: [LoanDocumentRequirement]
            if product.requiredDocuments.isEmpty {
                requirements = hardcoded
            } else {
                requirements = product.requiredDocuments.map { sDoc in
                    let match = hardcoded.first(where: { $0.documentType == sDoc.documentType })
                    return LoanDocumentRequirement(
                        documentType: sDoc.documentType,
                        displayName: match?.displayName ?? sDoc.documentType,
                        hint: match?.hint ?? "",
                        isMandatory: sDoc.isMandatory
                    )
                }
            }

            self.uploadedDocuments = existing.documents.compactMap { doc in
                guard let req = requirements.first(where: { $0.documentType == doc.documentType }) else { return nil }
                let fileType: AttachedFileType = doc.documentUrl.lowercased().hasSuffix(".pdf") ? .pdf : .image
                return UploadedDocumentItem(
                    requiredType: req,
                    fileName: doc.name,
                    fileURL: URL(string: doc.documentUrl) ?? URL(fileURLWithPath: ""),
                    fileType: fileType
                )
            }
        } else {
            self.existingApplicationId = nil
            self.draftApplication      = nil
        }
    }

    // MARK: - Auto-fill from KYC profile + BorrowerProfile

    func autoFill(from profile: BorrowerProfile?, kyc: KYCProfile?) {
        guard let profile else { return }
        firstName    = profile.firstName
        lastName     = profile.lastName
        gender       = profile.gender ?? ""
        if let dob   = profile.dateOfBirth { dateOfBirth = dob }

        // On the iOS side, all profile data lives in BorrowerProfile.
        // The backend syncs kyc_profiles fields back into BorrowerProfile on fetch.
        panNumber    = profile.panNumber    ?? ""
        aadharNumber = profile.aadharNumber ?? ""
        addressLine1 = profile.currentAddressLine1 ?? ""
        addressLine2 = profile.currentAddressLine2 ?? ""
        city         = profile.currentCity    ?? ""
        state        = profile.currentState   ?? ""
        pincode      = profile.currentPincode ?? ""
        occupation   = profile.occupation  ?? ""
        companyName  = profile.companyName ?? ""

        if let inc  = profile.monthlyIncome  { monthlyIncome = String(format: "%.0f", inc) }
        if let debt = profile.existingDebts  { existingDebts = String(format: "%.0f", debt) }
        if let score = profile.creditScore   { creditScoreText = String(score) }
    }

    // MARK: - Document attach / remove

    func attachDocument(_ item: UploadedDocumentItem, using vm: BorrowerViewModel) {
        // Replace if same document type already attached
        var newItem = item
        if let idx = uploadedDocuments.firstIndex(where: {
            $0.requiredType.documentType == item.requiredType.documentType
        }) {
            uploadedDocuments[idx] = newItem
        } else {
            uploadedDocuments.append(newItem)
        }

        // Start uploading to S3 in background if it's local
        if !newItem.fileURL.absoluteString.hasPrefix("http") {
            if let idx = uploadedDocuments.firstIndex(where: { $0.id == newItem.id }) {
                uploadedDocuments[idx].isUploading = true
            }

            Task {
                do {
                    let dataToUpload = newItem.fileData ?? (try? Data(contentsOf: newItem.fileURL))
                    if let fileData = dataToUpload {
                        let mimeType = newItem.fileType == .pdf ? "application/pdf" : "image/jpeg"
                        let remoteUrl = try await vm.uploadMediaToS3(
                            fileData: fileData,
                            filename: newItem.fileName,
                            mimeType: mimeType
                        )

                        await MainActor.run {
                            if let idx = self.uploadedDocuments.firstIndex(where: { $0.id == newItem.id }) {
                                self.uploadedDocuments[idx].fileURL = remoteUrl
                                self.uploadedDocuments[idx].isUploading = false
                                self.uploadedDocuments[idx].fileData = nil // clear local bytes
                            }

                            // Trigger AI rate suggestion calculation
                            Task {
                                await self.fetchSuggestedRate(using: vm)
                            }
                        }
                    }
                } catch {
                    print("Failed to upload document to S3: \(error.localizedDescription)")
                    await MainActor.run {
                        if let idx = self.uploadedDocuments.firstIndex(where: { $0.id == newItem.id }) {
                            self.uploadedDocuments[idx].isUploading = false
                        }
                    }
                }
            }
        } else {
            // Already uploaded, just fetch suggested rate
            Task {
                await self.fetchSuggestedRate(using: vm)
            }
        }
    }

    func removeDocument(for requirement: LoanDocumentRequirement, using vm: BorrowerViewModel) {
        uploadedDocuments.removeAll { $0.requiredType.documentType == requirement.documentType }
        Task {
            await fetchSuggestedRate(using: vm)
        }
    }

    func uploadedItem(for requirement: LoanDocumentRequirement) -> UploadedDocumentItem? {
        uploadedDocuments.first { $0.requiredType.documentType == requirement.documentType }
    }

    // MARK: - Step 2 validation

    var isPersonalDetailsValid: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !lastName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !monthlyIncome.trimmingCharacters(in: .whitespaces).isEmpty &&
        !creditScoreText.trimmingCharacters(in: .whitespaces).isEmpty
    }
    
    var creditScore: Int {
        Int(creditScoreText.filter { $0.isNumber }) ?? 0
    }
    
    var isEligible: Bool {
        // 1. Check absolute credit score minimum
        guard creditScore >= product.minimumCreditScore else { return false }
        
        let income = Double(monthlyIncome) ?? 0.0
        
        // 2. Check absolute salary minimum
        guard income >= product.minimumSalary else { return false }
        
        // 3. Check dynamic DTI ratio
        let debts = Double(existingDebts) ?? 0.0
        let maxDti = (product.maxDtiRatio ?? 50.0) / 100.0 // e.g. 50.0 -> 0.50
        
        guard income > 0 else { return false }
        let proposedTotalEMI = estimatedMonthlyEMI + debts
        
        return (proposedTotalEMI / income) <= maxDti
    }
    
    var eligibilityErrorText: String? {
        if creditScore < product.minimumCreditScore {
            return "Your credit score (\(creditScore)) is below the minimum required (\(product.minimumCreditScore))."
        }
        let income = Double(monthlyIncome) ?? 0.0
        if income < product.minimumSalary {
            return "Your monthly income is below the minimum required (₹\(Int(product.minimumSalary).inrFormatted))."
        }
        let debts = Double(existingDebts) ?? 0.0
        let maxDti = (product.maxDtiRatio ?? 50.0) / 100.0
        let proposedTotalEMI = estimatedMonthlyEMI + debts
        if income > 0 && (proposedTotalEMI / income) > maxDti {
            return "Your Debt-to-Income ratio exceeds the maximum allowed (\(Int(product.maxDtiRatio ?? 50.0))%). Lower the loan amount or tenure."
        }
        return nil
    }

    // MARK: - Submit

    func submit(using vm: BorrowerViewModel) async {
        isSubmitting = true
        submissionError = nil
        defer { isSubmitting = false }

        do {
            // 1. Persist any edits the user made in Step 2 back to the KYC profile FIRST
            // This is critical because creating the application on the server validates
            // minimum salary based on the KYC profile.
            if var updatedProfile = vm.session.profile {
                updatedProfile.occupation   = occupation.isEmpty ? updatedProfile.occupation : occupation
                updatedProfile.companyName  = companyName.isEmpty ? updatedProfile.companyName : companyName
                updatedProfile.monthlyIncome = Double(monthlyIncome)
                updatedProfile.existingDebts = Double(existingDebts)
                updatedProfile.creditScore   = creditScore
                updatedProfile.currentAddressLine1 = addressLine1.isEmpty ? updatedProfile.currentAddressLine1 : addressLine1
                updatedProfile.currentAddressLine2 = addressLine2.isEmpty ? updatedProfile.currentAddressLine2 : addressLine2
                updatedProfile.currentCity    = city.isEmpty    ? updatedProfile.currentCity    : city
                updatedProfile.currentState   = state.isEmpty   ? updatedProfile.currentState   : state
                updatedProfile.currentPincode = pincode.isEmpty ? updatedProfile.currentPincode : pincode
                try? await vm.updateProfile(updatedProfile)
            }

            // 2. Get or create application on server
            var app: LoanApplication
            if let existingId = existingApplicationId,
               let existingApp = vm.session.applications.first(where: { $0.id == existingId }) {
                app = existingApp
            } else {
                app = try await vm.createLoanApplicationOnServer(
                    productId: product.id,
                    requestedAmount: requestedAmount,
                    tenureMonths: tenureMonths
                )
            }

            // 3. Upload documents to S3 then attach to application
            for item in uploadedDocuments {
                // If the file is a local URL (not already on S3), upload it first
                var remoteUrl = item.fileURL
                if !item.fileURL.absoluteString.hasPrefix("http") {
                    // Try fileData first, then fall back to reading from the local URL
                    let dataToUpload = item.fileData ?? (try? Data(contentsOf: item.fileURL))
                    if let fileData = dataToUpload {
                        let mimeType = item.fileType == .pdf ? "application/pdf" : "image/jpeg"
                        remoteUrl = try await vm.uploadMediaToS3(
                            fileData: fileData,
                            filename: item.fileName,
                            mimeType: mimeType
                        )
                    }
                }
                try await vm.addDocumentToApplicationOnServer(
                    applicationId: app.id,
                    documentType: item.requiredType.documentType,
                    name: item.fileName,
                    documentUrl: remoteUrl.absoluteString
                )
                // Refresh local app reference after each mutation
                app = vm.session.applications.first(where: { $0.id == app.id }) ?? app
            }

            // 4. Submit
            try await vm.submitLoanApplicationOnServer(
                app.id,
                requestedAmount: requestedAmount,
                tenureMonths: tenureMonths
            )

            submittedApplication = vm.session.applications.first(where: { $0.id == app.id })
            isSubmitted = true

        } catch let error as BorrowerError {
            submissionError = error.errorDescription
        } catch {
            submissionError = error.localizedDescription
        }
    }

    // MARK: - Navigation helpers

    @MainActor
    func fetchSuggestedRate(using vm: BorrowerViewModel) async {
        guard allMandatoryUploaded else {
            self.suggestedRate = nil
            self.suggestionExplanation = nil
            return
        }
        guard !isFetchingRate else { return }
        isFetchingRate = true
        defer { isFetchingRate = false }

        do {
            let docs = uploadedDocuments.compactMap { item -> BorrowerViewModel.RiskProfileDocument? in
                guard item.fileURL.absoluteString.hasPrefix("http") else { return nil }
                return BorrowerViewModel.RiskProfileDocument(
                    documentType: item.requiredType.documentType,
                    name: item.fileName,
                    documentUrl: item.fileURL.absoluteString
                )
            }

            let response = try await vm.getSuggestedInterestRate(
                productId: product.id,
                amount: requestedAmount,
                documents: docs.isEmpty ? nil : docs
            )
            self.suggestedRate = response.suggestedRate
            self.suggestionExplanation = response.explanation
        } catch {
            print("Failed to fetch suggested rate: \(error.localizedDescription)")
            self.submissionError = "Failed to fetch AI rate: \(error.localizedDescription)"
        }
    }

    func goNext() {
        switch currentStep {
        case .loanDetails:    currentStep = .personalDetails
        case .personalDetails: currentStep = .uploadDocuments
        case .uploadDocuments: break
        }
    }

    func goBack() {
        switch currentStep {
        case .loanDetails:    break
        case .personalDetails: currentStep = .loanDetails
        case .uploadDocuments: currentStep = .personalDetails
        }
    }
}
