// KYCFormView.swift
// lms

import SwiftUI
import PhotosUI
import MapKit

struct KYCFormView: View {
    @Environment(\.dismiss) private var dismiss
    var viewModel: BorrowerViewModel
    var showsSkipButton = false
    var onSkip: (() -> Void)? = nil
    var onFinish: (() -> Void)? = nil
    
    // Form inputs
    @State private var occupation: String = ""
    @State private var companyName: String = ""
    @State private var ifscCode: String = ""
    @State private var creditScore: String = ""   // optional; 300–900
    
    // Branch auto-suggestions
    @State private var suggestedBranches: [BorrowerViewModel.BranchResponse] = []
    @State private var suggestionTask: Task<Void, Never>? = nil
    @State private var verifiedBranchName: String? = nil
    
    // Permanent Address
    @State private var permanentAddressLine1: String = ""
    @State private var permanentAddressLine2: String = ""
    @State private var permanentCity:         String = ""
    @State private var permanentState:        String = ""
    @State private var permanentPincode:      String = ""
    
    // Current Address
    @State private var currentAddressLine1:   String = ""
    @State private var currentAddressLine2:   String = ""
    @State private var currentCity:           String = ""
    @State private var currentState:          String = ""
    @State private var currentPincode:        String = ""
    @State private var isCurrentSameAsPermanent: Bool = false
    
    // PhotosPicker items
    @State private var aadhaarFrontItem: PhotosPickerItem? = nil
    @State private var aadhaarBackItem:  PhotosPickerItem? = nil
    @State private var panItem:          PhotosPickerItem? = nil
    @State private var signatureItem:    PhotosPickerItem? = nil
    
    // Custom Captured Selfie Photo
    @State private var capturedSelfieImage: UIImage? = nil
    @State private var showCameraSheet: Bool = false
    
    // Upload statuses
    @State private var isAadhaarFrontUploaded: Bool = false
    @State private var isAadhaarBackUploaded:  Bool = false
    @State private var isPanUploaded:          Bool = false
    @State private var isSelfieUploaded:       Bool = false
    @State private var isSignatureUploaded:    Bool = false
    
    // OCR Verification states
    @State private var isAadhaarFrontVerifying = false
    @State private var isAadhaarBackVerifying = false
    @State private var isPanVerifying = false
    
    @State private var aadhaarFrontOCRError: String? = nil
    @State private var aadhaarBackOCRError: String? = nil
    @State private var panOCRError: String? = nil
    
    // OCR Extracted Data
    @State private var extractedAadhaar: String? = nil
    @State private var extractedPan: String? = nil
    
    // Alert state for OCR rejections
    @State private var showOCRAlert: Bool = false
    @State private var ocrAlertMessage: String = ""
    
    // Submission state
    @State private var isSubmitting:     Bool    = false
    @State private var showSuccessScreen: Bool   = false
    @State private var errorMessage:     String? = nil
    
    // MARK: - Reupload flags
    private var aadhaarNeedsReupload: Bool {
        viewModel.session.kycProfile?.documents
            .first { $0.documentType.lowercased().contains("aadhaar") }?
            .reuploadRequired ?? false
    }
    private var aadhaarRejectionNotes: String? {
        viewModel.session.kycProfile?.documents
            .first { $0.documentType.lowercased().contains("aadhaar") }?
            .officerNotes
    }
    private var panNeedsReupload: Bool {
        viewModel.session.kycProfile?.documents
            .first { $0.documentType.lowercased().contains("pan") }?
            .reuploadRequired ?? false
    }
    private var panRejectionNotes: String? {
        viewModel.session.kycProfile?.documents
            .first { $0.documentType.lowercased().contains("pan") }?
            .officerNotes
    }
    private var selfieNeedsReupload: Bool {
        viewModel.session.kycProfile?.documents
            .first { $0.documentType.lowercased().contains("photograph") }?
            .reuploadRequired ?? false
    }
    private var selfieRejectionNotes: String? {
        viewModel.session.kycProfile?.documents
            .first { $0.documentType.lowercased().contains("photograph") }?
            .officerNotes
    }
    private var signatureNeedsReupload: Bool {
        viewModel.session.kycProfile?.documents
            .first { $0.documentType.lowercased().contains("signature") }?
            .reuploadRequired ?? false
    }
    private var signatureRejectionNotes: String? {
        viewModel.session.kycProfile?.documents
            .first { $0.documentType.lowercased().contains("signature") }?
            .officerNotes
    }
    
    // MARK: - Verification flags
    private var aadhaarFrontIsVerified: Bool {
        viewModel.session.kycProfile?.documents
            .first { $0.documentType == "Aadhaar Card Front" }?
            .verificationStatus == .approved
    }
    private var aadhaarBackIsVerified: Bool {
        viewModel.session.kycProfile?.documents
            .first { $0.documentType == "Aadhaar Card Back" }?
            .verificationStatus == .approved
    }
    private var panIsVerified: Bool {
        viewModel.session.kycProfile?.documents
            .first { $0.documentType == "PAN Card" }?
            .verificationStatus == .approved
    }
    private var selfieIsVerified: Bool {
        viewModel.session.kycProfile?.documents
            .first { $0.documentType == "Live Photograph" }?
            .verificationStatus == .approved
    }
    private var signatureIsVerified: Bool {
        viewModel.session.kycProfile?.documents
            .first { $0.documentType == "Digital Signature" }?
            .verificationStatus == .approved
    }
    
    // MARK: - Validation
    private var isFormValid: Bool {
        let validOccupation = !occupation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let validIfsc = !ifscCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        
        // Validate permanent address
        let validPermanentPincode = permanentPincode.count == 6 && Int(permanentPincode) != nil
        let validPermanentAddress = !permanentAddressLine1.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !permanentCity.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !permanentState.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !permanentPincode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        
        // Validate current address
        let currentLine1 = isCurrentSameAsPermanent ? permanentAddressLine1 : currentAddressLine1
        let currentCityVal = isCurrentSameAsPermanent ? permanentCity : currentCity
        let currentStateVal = isCurrentSameAsPermanent ? permanentState : currentState
        let currentPincodeVal = isCurrentSameAsPermanent ? permanentPincode : currentPincode
        
        let validCurrentPincode = currentPincodeVal.count == 6 && Int(currentPincodeVal) != nil
        let validCurrentAddress = !currentLine1.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !currentCityVal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !currentStateVal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !currentPincodeVal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        
        let docs = viewModel.session.kycProfile?.documents ?? []
        
        let hasAadhaarFront = isAadhaarFrontUploaded || (docs.contains(where: { $0.documentType == "Aadhaar Card Front" }) && !aadhaarNeedsReupload)
        let hasAadhaarBack  = isAadhaarBackUploaded  || (docs.contains(where: { $0.documentType == "Aadhaar Card Back"  }) && !aadhaarNeedsReupload)
        let hasPan          = isPanUploaded          || (docs.contains(where: { $0.documentType == "PAN Card"           }) && !panNeedsReupload)
        let hasSelfie       = isSelfieUploaded       || (docs.contains(where: { $0.documentType == "Live Photograph"    }) && !selfieNeedsReupload)
        let hasSignature    = isSignatureUploaded    || (docs.contains(where: { $0.documentType == "Digital Signature"  }) && !signatureNeedsReupload)
        
        let validDocs = hasAadhaarFront && hasAadhaarBack && hasPan && hasSelfie && hasSignature
        
        return validOccupation && validIfsc && validPermanentPincode && validPermanentAddress && validCurrentPincode && validCurrentAddress && validDocs
    }
    
    private var missingItems: [String] {
        var items: [String] = []
        if occupation.isEmpty { items.append("Occupation selection") }
        if ifscCode.isEmpty { items.append("Bank branch IFSC Code") }
        
        let validPermanentAddress = !permanentAddressLine1.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !permanentCity.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !permanentState.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        
        if !validPermanentAddress {
            items.append("Permanent Address details")
        }
        if permanentPincode.count != 6 || Int(permanentPincode) == nil {
            items.append("6-digit Permanent PIN Code")
        }
        
        let currentLine1 = isCurrentSameAsPermanent ? permanentAddressLine1 : currentAddressLine1
        let currentCityVal = isCurrentSameAsPermanent ? permanentCity : currentCity
        let currentStateVal = isCurrentSameAsPermanent ? permanentState : currentState
        let currentPincodeVal = isCurrentSameAsPermanent ? permanentPincode : currentPincode
        
        let validCurrentAddress = !currentLine1.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !currentCityVal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !currentStateVal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        
        if !validCurrentAddress {
            items.append("Current Address details")
        }
        if currentPincodeVal.count != 6 || Int(currentPincodeVal) == nil {
            items.append("6-digit Current PIN Code")
        }
        
        let docs = viewModel.session.kycProfile?.documents ?? []
        let hasAadhaarFront = isAadhaarFrontUploaded || (docs.contains(where: { $0.documentType == "Aadhaar Card Front" }) && !aadhaarNeedsReupload)
        let hasAadhaarBack  = isAadhaarBackUploaded  || (docs.contains(where: { $0.documentType == "Aadhaar Card Back"  }) && !aadhaarNeedsReupload)
        let hasPan          = isPanUploaded          || (docs.contains(where: { $0.documentType == "PAN Card"           }) && !panNeedsReupload)
        let hasSelfie       = isSelfieUploaded       || (docs.contains(where: { $0.documentType == "Live Photograph"    }) && !selfieNeedsReupload)
        let hasSignature    = isSignatureUploaded    || (docs.contains(where: { $0.documentType == "Digital Signature"  }) && !signatureNeedsReupload)
        
        if !hasAadhaarFront { items.append("Aadhaar Card Front photo") }
        if !hasAadhaarBack { items.append("Aadhaar Card Back photo") }
        if !hasPan { items.append("PAN Card photo") }
        if !hasSelfie { items.append("Live Photograph (Selfie)") }
        if !hasSignature { items.append("Digital Signature photo") }
        
        return items
    }
    
    // MARK: - Body
    var body: some View {
        ZStack {
            if showSuccessScreen {
                successStateView
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .opacity))
            } else {
                Form {
                    
                    // ── Professional Details
                    Section(header: Text("Professional Details")) {
                        Picker("Occupation", selection: $occupation) {
                            if occupation.isEmpty { Text("Select Occupation").tag("") }
                            ForEach(["Salaried","Self-Employed","Business Owner","Student","Unemployed","Housewife"], id: \.self) {
                                Text($0).tag($0)
                            }
                        }
                        .pickerStyle(.menu)
                        
                        TextField("Company Name (Optional)", text: $companyName)
                            .textInputAutocapitalization(.words)
                    }

                    // ── Financial Information
                    Section(header: Text("Financial Information")) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                TextField("Credit Score (300–900, Optional)", text: $creditScore)
                                    .keyboardType(.numberPad)
                                    .onChange(of: creditScore) { _, val in
                                        // Allow only up to 3 digits
                                        let filtered = val.filter { $0.isNumber }
                                        creditScore = String(filtered.prefix(3))
                                    }
                            }
                            if !creditScore.isEmpty {
                                let score = Int(creditScore) ?? 0
                                if score < 300 || score > 900 {
                                    Text("Credit score must be between 300 and 900")
                                        .font(.caption2.bold())
                                        .foregroundColor(AppTheme.Colors.danger)
                                } else {
                                    Text(score >= 750 ? "Excellent ✓" : score >= 650 ? "Good" : "Fair — may affect eligibility")
                                        .font(.caption2.bold())
                                        .foregroundColor(score >= 750 ? AppTheme.Colors.success : score >= 650 ? AppTheme.Colors.primary : AppTheme.Colors.warning)
                                }
                            }
                        }
                    }
                    
                    // ── Bank Branch Details
                    Section(header: Text("Bank Branch Details")) {
                        if viewModel.availableBranches.isEmpty {
                            TextField("IFSC / Branch Code", text: $ifscCode)
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                        } else {
                            Picker("Select Branch", selection: $ifscCode) {
                                if ifscCode.isEmpty {
                                    Text("Select a Branch").tag("")
                                }
                                ForEach(viewModel.availableBranches, id: \.ifscCode) { branch in
                                    Text("\(branch.name) - \(branch.city ?? "")").tag(branch.ifscCode)
                                }
                            }
                            .pickerStyle(.menu)
                            
                        }
                    }
                    
                    // ── Permanent Address
                    Section(header: Text("Permanent Address")) {
                        TextField("Address Line 1", text: $permanentAddressLine1)
                        TextField("Address Line 2 (Optional)", text: $permanentAddressLine2)
                        TextField("City", text: $permanentCity)
                        TextField("State", text: $permanentState)
                        HStack {
                            Text("PIN Code")
                            Spacer()
                            TextField("6-digit PIN code", text: $permanentPincode)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .onChange(of: permanentPincode) { _, newValue in
                                    let filtered = newValue.filter { $0.isNumber }
                                    permanentPincode = String(filtered.prefix(6))
                                    if permanentPincode.count == 6 {
                                        autoFillCityState(for: permanentPincode, isPermanent: true)
                                    }
                                }
                        }
                    }
                    
                    // ── Current Address
                    Section(header: Text("Current Address")) {
                        Toggle("Same as Permanent Address", isOn: $isCurrentSameAsPermanent)
                            .onChange(of: isCurrentSameAsPermanent) { _, newValue in
                                if newValue {
                                    currentAddressLine1 = permanentAddressLine1
                                    currentAddressLine2 = permanentAddressLine2
                                    currentCity         = permanentCity
                                    currentState        = permanentState
                                    currentPincode      = permanentPincode
                                }
                            }
                        
                        if !isCurrentSameAsPermanent {
                            TextField("Address Line 1", text: $currentAddressLine1)
                            TextField("Address Line 2 (Optional)", text: $currentAddressLine2)
                            TextField("City", text: $currentCity)
                            TextField("State", text: $currentState)
                            HStack {
                                Text("PIN Code")
                                Spacer()
                                TextField("6-digit PIN code", text: $currentPincode)
                                    .keyboardType(.numberPad)
                                    .multilineTextAlignment(.trailing)
                                    .onChange(of: currentPincode) { _, newValue in
                                        let filtered = newValue.filter { $0.isNumber }
                                        currentPincode = String(filtered.prefix(6))
                                        if currentPincode.count == 6 {
                                            autoFillCityState(for: currentPincode, isPermanent: false)
                                        }
                                    }
                            }
                        } else {
                            HStack {
                                Text("Address Line 1")
                                Spacer()
                                Text(permanentAddressLine1.isEmpty ? "—" : permanentAddressLine1)
                                    .foregroundColor(AppTheme.Colors.textSecondary)
                            }
                            if !permanentAddressLine2.isEmpty {
                                HStack {
                                    Text("Address Line 2")
                                    Spacer()
                                    Text(permanentAddressLine2)
                                        .foregroundColor(AppTheme.Colors.textSecondary)
                                }
                            }
                            HStack {
                                Text("City")
                                Spacer()
                                Text(permanentCity.isEmpty ? "—" : permanentCity)
                                    .foregroundColor(AppTheme.Colors.textSecondary)
                            }
                            HStack {
                                Text("State")
                                Spacer()
                                Text(permanentState.isEmpty ? "—" : permanentState)
                                    .foregroundColor(AppTheme.Colors.textSecondary)
                            }
                            HStack {
                                Text("PIN Code")
                                Spacer()
                                Text(permanentPincode.isEmpty ? "—" : permanentPincode)
                                    .foregroundColor(AppTheme.Colors.textSecondary)
                            }
                        }
                    }
                    
                    // ── Aadhaar Card Uploads
                    Section(header: Text("Aadhaar Card Uploads")) {
                        uploadRow(
                            title:          "Aadhaar Card (Front)",
                            isUploaded:     $isAadhaarFrontUploaded,
                            pickerItem:     $aadhaarFrontItem,
                            isVerifying:    $isAadhaarFrontVerifying,
                            ocrError:       $aadhaarFrontOCRError,
                            documentType:   .aadhaarFront,
                            needsReupload:  aadhaarNeedsReupload,
                            rejectionNotes: aadhaarRejectionNotes,
                            isVerified:     aadhaarFrontIsVerified
                        )
                        uploadRow(
                            title:         "Aadhaar Card (Back)",
                            isUploaded:    $isAadhaarBackUploaded,
                            pickerItem:    $aadhaarBackItem,
                            isVerifying:   $isAadhaarBackVerifying,
                            ocrError:      $aadhaarBackOCRError,
                            documentType:  .aadhaarBack,
                            needsReupload: aadhaarNeedsReupload,
                            isVerified:    aadhaarBackIsVerified
                        )
                    }
                    
                    // ── PAN Card Upload
                    Section(header: Text("PAN Card Upload")) {
                        uploadRow(
                            title:          "PAN Card",
                            isUploaded:     $isPanUploaded,
                            pickerItem:     $panItem,
                            isVerifying:    $isPanVerifying,
                            ocrError:       $panOCRError,
                            documentType:   .panCard,
                            needsReupload:  panNeedsReupload,
                            rejectionNotes: panRejectionNotes,
                            isVerified:     panIsVerified
                        )
                    }
                    
                    // ── Biometrics & Consent
                    Section(header: Text("Biometrics & Consent")) {
                        selfieRow(
                            title:           "Live Photograph",
                            isUploaded:      $isSelfieUploaded,
                            capturedImage:   $capturedSelfieImage,
                            showCameraSheet: $showCameraSheet,
                            needsReupload:   selfieNeedsReupload,
                            rejectionNotes:  selfieRejectionNotes,
                            isVerified:      selfieIsVerified
                        )
                        
                        uploadRow(
                            title: "Digital Signature",
                            isUploaded: $isSignatureUploaded,
                            pickerItem: $signatureItem,
                            needsReupload: signatureNeedsReupload,
                            rejectionNotes: signatureRejectionNotes,
                            isVerified: signatureIsVerified
                        )
                    }

                    // ── Missing Requirements Warning
                    if !isFormValid {
                        Section(header: Text("Missing Requirements").foregroundColor(AppTheme.Colors.danger)) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Please complete the following to submit:")
                                    .font(.caption.bold())
                                    .foregroundColor(AppTheme.Colors.textPrimary)
                                
                                ForEach(missingItems, id: \.self) { item in
                                    HStack(spacing: 6) {
                                        Image(systemName: "circle.fill")
                                            .font(.system(size: 6))
                                            .foregroundColor(AppTheme.Colors.danger)
                                        Text(item)
                                            .font(.caption)
                                            .foregroundColor(AppTheme.Colors.textSecondary)
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    
                    // ── Error
                    if let error = errorMessage {
                        Section {
                            Text(error)
                                .font(.footnote.bold())
                                .foregroundColor(AppTheme.Colors.danger)
                        }
                    }
                    
                    // ── Submit
                    Section {
                        Button(action: submitKYCForm) {
                            HStack {
                                Spacer()
                                if isSubmitting {
                                    ProgressView().tint(.white)
                                } else {
                                    Text("Submit KYC for Review")
                                        .font(.callout.bold())
                                }
                                Spacer()
                            }
                        }
                        .foregroundColor(.white)
                        .listRowBackground(
                            isFormValid
                            ? AppTheme.Colors.primary
                            : AppTheme.Colors.textSecondary.opacity(0.4)
                        )
                        .disabled(!isFormValid || isSubmitting)
                    }
                }
                .alert("Document Rejected", isPresented: $showOCRAlert) {
                    Button("OK", role: .cancel) { }
                } message: {
                    Text(ocrAlertMessage)
                }
                .navigationTitle("Complete KYC")
                .navigationBarTitleDisplayMode(.inline)
                .scrollContentBackground(.hidden)
                .background(AppTheme.Colors.background.ignoresSafeArea())
                .onChange(of: permanentAddressLine1) { _, newValue in
                    if isCurrentSameAsPermanent { currentAddressLine1 = newValue }
                }
                .onChange(of: permanentAddressLine2) { _, newValue in
                    if isCurrentSameAsPermanent { currentAddressLine2 = newValue }
                }
                .onChange(of: permanentCity) { _, newValue in
                    if isCurrentSameAsPermanent { currentCity = newValue }
                }
                .onChange(of: permanentState) { _, newValue in
                    if isCurrentSameAsPermanent { currentState = newValue }
                }
                .onChange(of: permanentPincode) { _, newValue in
                    if isCurrentSameAsPermanent { currentPincode = newValue }
                }
                .onChange(of: ifscCode) { _, newValue in
                    let cleaned = newValue.uppercased().trimmingCharacters(in: .whitespacesAndNewlines)
                    
                    if ifscCode != cleaned {
                        ifscCode = cleaned
                    }
                    
                    suggestionTask?.cancel()
                    
                    guard cleaned.count >= 2 else {
                        suggestedBranches = []
                        verifiedBranchName = nil
                        return
                    }
                    
                    suggestionTask = Task {
                        try? await Task.sleep(nanoseconds: 300_000_000) // 300ms debounce
                        guard !Task.isCancelled else { return }
                        
                        do {
                            let results = try await viewModel.searchBranches(query: cleaned)
                            guard !Task.isCancelled else { return }
                            
                            await MainActor.run {
                                self.suggestedBranches = results
                                
                                // Check if there is an exact match for the IFSC code
                                if let exact = results.first(where: { $0.ifscCode == cleaned }) {
                                    self.verifiedBranchName = "\(exact.name)\(exact.city != nil ? ", " + exact.city! : "")"
                                } else {
                                    // Clear verified details if not matching
                                    self.verifiedBranchName = nil
                                }
                            }
                        } catch {
                            print("Search branches error: \(error)")
                        }
                    }
                }
            }
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .sheet(isPresented: $showCameraSheet) {
            SelfieCameraView { image in
                capturedSelfieImage = image
                isSelfieUploaded = true
            }
        }
        .onAppear {
            Task {
                await viewModel.refreshProfile()
                prefillFromSession()
                await viewModel.fetchBranches()
            }
        }
        .toolbar {
            if showsSkipButton {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Skip") {
                        if let onSkip {
                            onSkip()
                        } else {
                            dismiss()
                        }
                    }
                }
            }
        }
        .toolbar(.hidden, for: .tabBar)
    }
    
    // MARK: - Selfie Row
    @ViewBuilder
    private func selfieRow(
        title:           String,
        isUploaded:      Binding<Bool>,
        capturedImage:   Binding<UIImage?>,
        showCameraSheet: Binding<Bool>,
        needsReupload:   Bool = false,
        rejectionNotes:  String? = nil,
        isVerified:      Bool = false
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 0) {
                // Left: Tap triggers sheet to open SelfieCameraView
                Button(action: {
                    showCameraSheet.wrappedValue = true
                }) {
                    HStack {
                        Text(title)
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Spacer()
                        
                        if isUploaded.wrappedValue {
                            HStack(spacing: 8) {
                                if let img = capturedImage.wrappedValue {
                                    Image(uiImage: img)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 32, height: 32)
                                        .clipShape(Circle())
                                }
                                HStack(spacing: 4) {
                                    Text(isVerified ? "Verified ✓" : "Captured ✓")
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundColor(AppTheme.Colors.success)
                                }
                            }
                        } else if needsReupload {
                            HStack(spacing: 4) {
                                Text("Re-upload")
                                    .font(.footnote)
                                    .foregroundColor(AppTheme.Colors.danger)
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(AppTheme.Colors.danger)
                                    .font(.subheadline)
                            }
                        } else {
                            HStack(spacing: 6) {
                                Text("Not Captured")
                                    .font(.footnote)
                                    .foregroundColor(AppTheme.Colors.textSecondary)
                                Image(systemName: "camera")
                                    .font(.system(size: 16))
                                    .foregroundColor(AppTheme.Colors.primary)
                            }
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                
                // Right: Clear button
                if isUploaded.wrappedValue || needsReupload {
                    Button {
                        capturedImage.wrappedValue = nil
                        isUploaded.wrappedValue = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundColor(Color.gray.opacity(0.45))
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 10)
                }
            }
            
            if needsReupload, let notes = rejectionNotes {
                Text("Note: \(notes)")
                    .font(.caption2.bold())
                    .foregroundColor(AppTheme.Colors.danger)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(AppTheme.Colors.danger.opacity(0.08))
                    .cornerRadius(4)
                    .padding(.top, 2)
            }
        }
    }
    
    // MARK: - Upload Row
    // Single composable row used for ALL upload fields — documents and biometrics.
    // States:
    //   • Not uploaded  → purple "Not Uploaded" label + upload icon
    //   • Uploaded      → green "Uploaded" label + checkmark + red ✕ clear button
    //   • Needs reupload → red "Re-upload" label + warning icon + ✕ clear button
    //
    // Tapping the row (except the ✕) opens the native Photos picker.
    // Tapping ✕ clears the selection and resets the uploaded flag.
    @ViewBuilder
    private func uploadRow(
        title:          String,
        isUploaded:     Binding<Bool>,
        pickerItem:     Binding<PhotosPickerItem?>,
        isVerifying:    Binding<Bool>? = nil,
        ocrError:       Binding<String?>? = nil,
        documentType:   DocumentType? = nil,
        needsReupload:  Bool    = false,
        rejectionNotes: String? = nil,
        isVerified:     Bool    = false
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 0) {
                
                // ── Left: picker trigger (whole row except the ✕)
                PhotosPicker(
                    selection: pickerItem,
                    matching: .images,
                    photoLibrary: .shared()
                ) {
                    HStack {
                        Text(title)
                            .foregroundColor(AppTheme.Colors.textPrimary)
                        Spacer()
                        
                        if isVerifying?.wrappedValue == true {
                            HStack(spacing: 6) {
                                Text("Verifying...")
                                    .font(.system(size: 13))
                                    .foregroundColor(AppTheme.Colors.primary)
                                ProgressView()
                                    .scaleEffect(0.6)
                                    .tint(AppTheme.Colors.primary)
                            }
                        } else if isUploaded.wrappedValue {
                            // Uploaded state
                            HStack(spacing: 4) {
                                Text(isVerified ? "Verified ✓" : "Uploaded ✓")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(AppTheme.Colors.success)
                            }
                        } else if needsReupload {
                            // Re-upload required
                            HStack(spacing: 4) {
                                Text("Re-upload")
                                    .font(.footnote)
                                    .foregroundColor(AppTheme.Colors.danger)
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(AppTheme.Colors.danger)
                                    .font(.subheadline)
                            }
                        } else {
                            // Not uploaded — initial state for ALL sections including biometrics
                            HStack(spacing: 6) {
                                Text("Not Uploaded")
                                    .font(.footnote)
                                    .foregroundColor(AppTheme.Colors.textSecondary)
                                Image(systemName: "arrow.up.circle")
                                    .font(.system(size: 16))
                                    .foregroundColor(AppTheme.Colors.primary)
                            }
                        }
                    }
                    .contentShape(Rectangle())
                }
                .disabled(isVerifying?.wrappedValue == true)
                .onChange(of: pickerItem.wrappedValue) { _, item in
                    guard let item = item else {
                        isUploaded.wrappedValue = false
                        ocrError?.wrappedValue = nil
                        return
                    }
                    
                    if let docType = documentType {
                        // OCR Flow
                        ocrError?.wrappedValue = nil
                        isVerifying?.wrappedValue = true
                        isUploaded.wrappedValue = false
                        
                        Task {
                            if let data = try? await item.loadTransferable(type: Data.self),
                               let image = UIImage(data: data) {
                                let result = await DocumentOCRVerifier.shared.verifyDocument(image, type: docType)
                                await MainActor.run {
                                    isVerifying?.wrappedValue = false
                                    switch result {
                                    case .valid(let extractedText):
                                        isUploaded.wrappedValue = true
                                        if let text = extractedText {
                                            if docType == .aadhaarFront || docType == .aadhaarBack {
                                                extractedAadhaar = text
                                            } else if docType == .panCard {
                                                extractedPan = text
                                            }
                                        }
                                    case .invalid(let reason):
                                        ocrError?.wrappedValue = reason
                                        ocrAlertMessage = reason
                                        showOCRAlert = true
                                        pickerItem.wrappedValue = nil // Clear invalid item
                                    }
                                }
                            } else {
                                await MainActor.run {
                                    isVerifying?.wrappedValue = false
                                    ocrError?.wrappedValue = "Failed to load image."
                                    ocrAlertMessage = "Failed to load image."
                                    showOCRAlert = true
                                    pickerItem.wrappedValue = nil
                                }
                            }
                        }
                    } else {
                        // Immediate upload (e.g. signature)
                        isUploaded.wrappedValue = true
                    }
                }
                
                // ── Right: ✕ clear button — only shown when something is uploaded or error occurs
                if isUploaded.wrappedValue || (needsReupload && pickerItem.wrappedValue != nil) || ocrError?.wrappedValue != nil {
                    Button {
                        // Clear selection and reset uploaded flag
                        pickerItem.wrappedValue  = nil
                        isUploaded.wrappedValue  = false
                        ocrError?.wrappedValue = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundColor(Color.gray.opacity(0.45))
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 10)
                }
            }
            
            // ── OCR Error message
            if let errorMsg = ocrError?.wrappedValue {
                Text(errorMsg)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(AppTheme.Colors.danger)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(AppTheme.Colors.danger.opacity(0.08))
                    .cornerRadius(4)
                    .padding(.top, 2)
            }
            
            // ── Rejection note (shown only when re-upload is required)
            if needsReupload, let notes = rejectionNotes, ocrError?.wrappedValue == nil {
                Text("Note: \(notes)")
                    .font(.caption2.bold())
                    .foregroundColor(AppTheme.Colors.danger)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(AppTheme.Colors.danger.opacity(0.08))
                    .cornerRadius(4)
                    .padding(.top, 2)
            }
        }
    }
    
    // MARK: - Success Screen
    private var successStateView: some View {
        VStack(spacing: 24) {
            Spacer()
            ZStack {
                Circle()
                    .fill(AppTheme.Colors.primaryLight)
                    .frame(width: 100, height: 100)
                Image(systemName: "hourglass.badge.plus")
                    .font(.system(size: 48))
                    .foregroundColor(AppTheme.Colors.primary)
            }
            VStack(spacing: 10) {
                Text("KYC Submitted Successfully")
                    .font(.title2.bold())
                    .foregroundColor(AppTheme.Colors.textPrimary)
                Text("Your documents have been securely received. Our credit officers will verify them within 24 hours.")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Button {
                if let onFinish {
                    onFinish()
                } else {
                    dismiss()
                }
            } label: {
                Text("Back to Home")
                    .font(.callout.bold())
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(AppTheme.Colors.primary)
                    .cornerRadius(AppTheme.Radius.medium)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
    }
    
    // MARK: - Prefill from session
    private func prefillFromSession() {
        if let profile = viewModel.session.profile {
            occupation   = profile.occupation   ?? ""
            companyName  = profile.companyName  ?? ""
            ifscCode     = profile.ifscCode     ?? ""
            creditScore  = profile.creditScore.map { String($0) } ?? ""
            
            if !ifscCode.isEmpty {
                Task {
                    do {
                        let results = try await viewModel.searchBranches(query: ifscCode)
                        if let exact = results.first(where: { $0.ifscCode == ifscCode }) {
                            await MainActor.run {
                                self.verifiedBranchName = "\(exact.name)\(exact.city != nil ? ", " + exact.city! : "")"
                            }
                        }
                    } catch {
                        print("Failed to prefill branch verification: \(error)")
                    }
                }
            }
            
            permanentAddressLine1 = profile.permanentAddressLine1 ?? ""
            permanentAddressLine2 = profile.permanentAddressLine2 ?? ""
            permanentCity         = profile.permanentCity         ?? ""
            permanentState        = profile.permanentState        ?? ""
            permanentPincode      = profile.permanentPincode      ?? ""
            
            currentAddressLine1   = profile.currentAddressLine1   ?? ""
            currentAddressLine2   = profile.currentAddressLine2   ?? ""
            currentCity           = profile.currentCity           ?? ""
            currentState          = profile.currentState          ?? ""
            currentPincode        = profile.currentPincode        ?? ""
            
            // Check if current matches permanent to initialize the toggle
            if !permanentAddressLine1.isEmpty &&
                permanentAddressLine1 == currentAddressLine1 &&
                permanentAddressLine2 == currentAddressLine2 &&
                permanentCity == currentCity &&
                permanentState == currentState &&
                permanentPincode == currentPincode {
                isCurrentSameAsPermanent = true
            }
        }
        if let docs = viewModel.session.kycProfile?.documents {
            isAadhaarFrontUploaded = docs.contains { $0.documentType == "Aadhaar Card Front" } && !aadhaarNeedsReupload
            isAadhaarBackUploaded  = docs.contains { $0.documentType == "Aadhaar Card Back"  } && !aadhaarNeedsReupload
            isPanUploaded          = docs.contains { $0.documentType == "PAN Card"            } && !panNeedsReupload
            isSelfieUploaded       = docs.contains { $0.documentType == "Live Photograph"     } && !selfieNeedsReupload
            isSignatureUploaded    = docs.contains { $0.documentType == "Digital Signature"   } && !signatureNeedsReupload
        }
    }
    
    // MARK: - Auto-fill City & State via MapKit
    private func autoFillCityState(for pincode: String, isPermanent: Bool) {
        guard pincode.count == 6 else { return }
        
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "\(pincode), India"
        
        let search = MKLocalSearch(request: request)
        search.start { response, error in
            guard error == nil, let placemark = response?.mapItems.first?.placemark else { return }
            
            let city  = placemark.locality ?? placemark.subAdministrativeArea ?? ""
            let state = placemark.administrativeArea ?? ""
            
            DispatchQueue.main.async {
                if isPermanent {
                    permanentCity  = city
                    permanentState = state
                } else {
                    currentCity  = city
                    currentState = state
                }
            }
        }
    }
        
    // MARK: - Submit
    private func submitKYCForm() {
        guard isFormValid else {
            errorMessage = "Cannot submit: Please fill all address fields and upload all required documents."
            return
        }
        
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        
        isSubmitting = true
        errorMessage = nil
            
            Task {
                do {
                    var profile = viewModel.session.profile ?? BorrowerProfile(
                        userId:    viewModel.session.profile?.userId    ?? UUID(),
                        firstName: viewModel.session.profile?.firstName ?? "User",
                        lastName:  viewModel.session.profile?.lastName  ?? ""
                    )
                    profile.occupation            = occupation
                    profile.companyName           = companyName.isEmpty ? nil : companyName
                    profile.ifscCode              = ifscCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : ifscCode.trimmingCharacters(in: .whitespacesAndNewlines)
                    profile.creditScore           = Int(creditScore.trimmingCharacters(in: .whitespacesAndNewlines))
                    
                    profile.permanentAddressLine1 = permanentAddressLine1
                    profile.permanentAddressLine2 = permanentAddressLine2.isEmpty ? nil : permanentAddressLine2
                    profile.permanentCity         = permanentCity
                    profile.permanentState        = permanentState
                    profile.permanentPincode      = permanentPincode
                    profile.permanentCountry      = "India"
                    
                    let line1 = isCurrentSameAsPermanent ? permanentAddressLine1 : currentAddressLine1
                    let line2 = isCurrentSameAsPermanent ? permanentAddressLine2 : currentAddressLine2
                    let cityVal = isCurrentSameAsPermanent ? permanentCity : currentCity
                    let stateVal = isCurrentSameAsPermanent ? permanentState : currentState
                    let pincodeVal = isCurrentSameAsPermanent ? permanentPincode : currentPincode
                    
                    profile.currentAddressLine1   = line1
                    profile.currentAddressLine2   = line2.isEmpty ? nil : line2
                    profile.currentCity           = cityVal
                    profile.currentState          = stateVal
                    profile.currentPincode        = pincodeVal
                    profile.currentCountry        = "India"
                    
                    if let aadhaar = extractedAadhaar { profile.aadharNumber = aadhaar }
                    if let pan = extractedPan { profile.panNumber = pan }
                    
                    // Upload Selfie
                    var finalSelfieUrl: String? = nil
                    if isSelfieUploaded, let selfieImage = capturedSelfieImage, let data = selfieImage.jpegData(compressionQuality: 0.8) {
                        finalSelfieUrl = try await viewModel.uploadMediaToS3(fileData: data, filename: "selfie.jpg").absoluteString
                    }
                    
                    // Upload Signature
                    var finalSignatureUrl: String? = nil
                    if isSignatureUploaded, let data = try? await signatureItem?.loadTransferable(type: Data.self) {
                        finalSignatureUrl = try await viewModel.uploadMediaToS3(fileData: data, filename: "signature.jpg").absoluteString
                    }
                    
                    profile.userPhotoUrl        = finalSelfieUrl ?? profile.userPhotoUrl
                    profile.digitalSignatureUrl = finalSignatureUrl ?? profile.digitalSignatureUrl
                    
                    try await viewModel.updateProfile(profile)
                    
                    // Upload Aadhaar Front
                    var aadhaarFrontUrl: URL? = nil
                    if isAadhaarFrontUploaded, let data = try? await aadhaarFrontItem?.loadTransferable(type: Data.self) {
                        aadhaarFrontUrl = try await viewModel.uploadMediaToS3(fileData: data, filename: "aadhaar_front.jpg")
                    }
                    
                    // Upload Aadhaar Back
                    var aadhaarBackUrl: URL? = nil
                    if isAadhaarBackUploaded, let data = try? await aadhaarBackItem?.loadTransferable(type: Data.self) {
                        aadhaarBackUrl = try await viewModel.uploadMediaToS3(fileData: data, filename: "aadhaar_back.jpg")
                    }
                    
                    // Upload PAN Card
                    var panUrl: URL? = nil
                    if isPanUploaded, let data = try? await panItem?.loadTransferable(type: Data.self) {
                        panUrl = try await viewModel.uploadMediaToS3(fileData: data, filename: "pan.jpg")
                    }
                    
                    if let frontUrl = aadhaarFrontUrl {
                        if let existingFront = viewModel.session.kycProfile?.documents.first(where: { $0.documentType == "Aadhaar Card Front" && $0.reuploadRequired }) {
                            try await viewModel.reuploadKYCDocument(documentId: existingFront.id, documentType: "Aadhaar Card Front", documentUrl: frontUrl, filename: "aadhaar_front.jpg")
                        } else {
                            try await viewModel.uploadKYCDocument(documentType: "Aadhaar Card Front", documentUrl: frontUrl, filename: "aadhaar_front.jpg")
                        }
                    }
                    
                    if let backUrl = aadhaarBackUrl {
                        if let existingBack = viewModel.session.kycProfile?.documents.first(where: { $0.documentType == "Aadhaar Card Back" && $0.reuploadRequired }) {
                            try await viewModel.reuploadKYCDocument(documentId: existingBack.id, documentType: "Aadhaar Card Back", documentUrl: backUrl, filename: "aadhaar_back.jpg")
                        } else {
                            try await viewModel.uploadKYCDocument(documentType: "Aadhaar Card Back", documentUrl: backUrl, filename: "aadhaar_back.jpg")
                        }
                    }
                    
                    if let pUrl = panUrl {
                        if let existingPan = viewModel.session.kycProfile?.documents.first(where: { $0.documentType == "PAN Card" && $0.reuploadRequired }) {
                            try await viewModel.reuploadKYCDocument(documentId: existingPan.id, documentType: "PAN Card", documentUrl: pUrl, filename: "pan.jpg")
                        } else {
                            try await viewModel.uploadKYCDocument(documentType: "PAN Card", documentUrl: pUrl, filename: "pan.jpg")
                        }
                    }
                    
                    withAnimation(.easeInOut(duration: 0.4)) {
                        isSubmitting      = false
                        showSuccessScreen = true
                    }
                } catch {
                    isSubmitting = false
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
    

    // MARK: - LineDrawingPlaceholder
    struct LineDrawingPlaceholder: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: rect.minX + rect.width * 0.1, y: rect.midY + rect.height * 0.15))
            path.addCurve(
                to: CGPoint(x: rect.minX + rect.width * 0.35, y: rect.minY + rect.height * 0.25),
                control1: CGPoint(x: rect.minX + rect.width * 0.15, y: rect.minY + rect.height * 0.8),
                control2: CGPoint(x: rect.minX + rect.width * 0.25, y: rect.minY + rect.height * 0.1)
            )
            path.addCurve(
                to: CGPoint(x: rect.minX + rect.width * 0.65, y: rect.midY + rect.height * 0.1),
                control1: CGPoint(x: rect.minX + rect.width * 0.45, y: rect.maxY - rect.height * 0.15),
                control2: CGPoint(x: rect.minX + rect.width * 0.55, y: rect.minY + rect.height * 0.15)
            )
            path.addCurve(
                to: CGPoint(x: rect.maxX - rect.width * 0.15, y: rect.midY),
                control1: CGPoint(x: rect.minX + rect.width * 0.75, y: rect.maxY - rect.height * 0.2),
                control2: CGPoint(x: rect.maxX - rect.width * 0.1, y: rect.midY + rect.height * 0.1)
            )
            return path
        }
    }

// MARK: - Previews
#Preview("KYC Form — New User") {
    NavigationStack { KYCFormView(viewModel: .previewNewUser) }
}

#Preview("KYC Form — Reupload Needed") {
    NavigationStack { KYCFormView(viewModel: .previewKYCReupload) }
}
