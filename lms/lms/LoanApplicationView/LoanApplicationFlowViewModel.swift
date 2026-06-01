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
    var loanPurpose: String = ""

    // Step 3 — Documents
    var uploadedDocuments: [UploadedDocumentItem] = []

    // Derived
    let product: LoanProduct
    var draftApplication: LoanApplication?
    var existingApplicationId: UUID?

    var requiredDocuments: [LoanDocumentRequirement] {
        LoanDocumentRequirement.requirements(for: product.loanType)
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

    // EMI estimate (reducing balance approximation)
    var estimatedMonthlyEMI: Double {
        let r = (product.interestRate / 100.0) / 12.0
        let n = Double(tenureMonths)
        guard r > 0, n > 0 else { return requestedAmount / Double(tenureMonths) }
        return requestedAmount * r * pow(1 + r, n) / (pow(1 + r, n) - 1)
    }

    init(product: LoanProduct, existingApplication: LoanApplication? = nil) {
        self.product = product
        self.existingApplicationId = existingApplication?.id
        self.requestedAmount = existingApplication?.requestedAmount ?? (product.minimumAmount + product.maximumAmount) / 2
        self.tenureMonths = existingApplication?.tenureMonths ?? (product.minimumTenure + product.maximumTenure) / 2
        if let existing = existingApplication {
            self.draftApplication = existing
            
            // Map existing documents so the user doesn't have to re-upload them.
            let requirements = LoanDocumentRequirement.requirements(for: product.loanType)
            self.uploadedDocuments = existing.documents.compactMap { doc in
                guard let req = requirements.first(where: { $0.documentType == doc.documentType }) else { return nil }
                // Use a dummy local URL for the sake of the UI model; when submitted, we can skip re-uploading these
                // if they are remote URLs. The UI can display remote URLs if we adjust it, but for now just map it.
                let fileType: AttachedFileType = doc.documentUrl.absoluteString.lowercased().hasSuffix(".pdf") ? .pdf : .image
                return UploadedDocumentItem(
                    requiredType: req,
                    fileName: doc.name,
                    fileURL: doc.documentUrl,
                    fileType: fileType
                )
            }
        }
    }

    // MARK: - Auto-fill from KYC profile + BorrowerProfile

    func autoFill(from profile: BorrowerProfile?, kyc: KYCProfile?) {
        guard let profile else { return }
        firstName    = profile.firstName
        lastName     = profile.lastName
        gender       = profile.gender ?? ""
        panNumber    = profile.panNumber ?? ""
        aadharNumber = profile.aadharNumber ?? ""
        addressLine1 = profile.currentAddressLine1 ?? ""
        addressLine2 = profile.currentAddressLine2 ?? ""
        city         = profile.currentCity ?? ""
        state        = profile.currentState ?? ""
        pincode      = profile.currentPincode ?? ""
        occupation   = profile.occupation ?? ""
        companyName  = profile.companyName ?? ""
        if let dob   = profile.dateOfBirth { dateOfBirth = dob }
        if let inc   = profile.monthlyIncome { monthlyIncome = String(format: "%.0f", inc) }
        if let debt  = profile.existingDebts { existingDebts = String(format: "%.0f", debt) }
    }

    // MARK: - Document attach / remove

    func attachDocument(_ item: UploadedDocumentItem) {
        // Replace if same document type already attached
        if let idx = uploadedDocuments.firstIndex(where: {
            $0.requiredType.documentType == item.requiredType.documentType
        }) {
            uploadedDocuments[idx] = item
        } else {
            uploadedDocuments.append(item)
        }
    }

    func removeDocument(for requirement: LoanDocumentRequirement) {
        uploadedDocuments.removeAll { $0.requiredType.documentType == requirement.documentType }
    }

    func uploadedItem(for requirement: LoanDocumentRequirement) -> UploadedDocumentItem? {
        uploadedDocuments.first { $0.requiredType.documentType == requirement.documentType }
    }

    // MARK: - Step 2 validation

    var isPersonalDetailsValid: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !lastName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !monthlyIncome.trimmingCharacters(in: .whitespaces).isEmpty
    }

    // MARK: - Submit

    func submit(using vm: BorrowerViewModel) async {
        isSubmitting = true
        submissionError = nil
        defer { isSubmitting = false }

        do {
            let isDemo = TokenManager.shared.accessToken == "demo_access_token"
            
            var app: LoanApplication
            
            if let existingId = existingApplicationId, let existing = draftApplication {
                // Resume existing application
                app = existing
            } else if !isDemo {
                // 1. Create draft application on server
                // Look up real product in case the current one is a dummy (from race condition)
                let realProduct = vm.dataStore.products.first(where: { $0.loanType == product.loanType }) ?? product
                
                app = try await vm.createLoanApplicationOnServer(
                    productId: realProduct.id,
                    loanType: product.loanType,
                    requestedAmount: requestedAmount,
                    tenureMonths: tenureMonths
                )
            } else {
                // 1. Create draft application locally
                app = try vm.createNewLoanApplication(
                    productId: product.id,
                    requestedAmount: requestedAmount,
                    tenureMonths: tenureMonths
                )
            }

            // 2. Build updated BorrowerProfile from Step 2 edits and persist
            // (We write back only if the user changed something.)
            // Note: BorrowerViewModel does not expose updateProfile directly,
            // so we save via the dataStore-aware path used in completeOnboarding.

            // 3. Attach uploaded documents to application
            let userId = vm.session.profile?.userId ?? UUID()
            for item in uploadedDocuments {
                if !isDemo {
                    var remoteUrl = item.fileURL
                    if !item.fileURL.absoluteString.hasPrefix("http") {
                        if let fileData = try? Data(contentsOf: item.fileURL) {
                            remoteUrl = try await vm.uploadMediaToS3(
                                fileData: fileData,
                                filename: item.fileName,
                                mimeType: item.fileType == .pdf ? "application/pdf" : "image/jpeg"
                            )
                        }
                    }
                    try await vm.addDocumentToApplicationOnServer(
                        applicationId: app.id,
                        documentType: item.requiredType.documentType,
                        name: item.fileName,
                        documentUrl: remoteUrl
                    )
                } else {
                    let doc = LoanDocument(
                        applicationId: app.id,
                        documentType: item.requiredType.documentType,
                        name: item.fileName,
                        documentUrl: item.fileURL,
                        uploadedBy: userId
                    )
                    try await vm.addDocumentToApplication(doc, applicationId: app.id)
                }
            }

            if !isDemo {
                // 4. Submit on server
                try await vm.submitLoanApplicationOnServer(
                    app.id,
                    requestedAmount: requestedAmount,
                    tenureMonths: tenureMonths
                )
                // Refresh local applications from server to reflect this submission
                await vm.fetchApplications()
                app = vm.session.applications.first(where: { $0.id == app.id }) ?? app
            } else {
                // 4. Submit locally
                app.requestedAmount = requestedAmount
                app.tenureMonths = tenureMonths
                try await vm.submitLoanApplication(app)
                app = vm.session.applications.first(where: { $0.id == app.id }) ?? app
            }

            submittedApplication = app
            isSubmitted = true

        } catch let error as BorrowerError {
            submissionError = error.errorDescription
        } catch {
            submissionError = error.localizedDescription
        }
    }

    // MARK: - Navigation helpers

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
