//
//  SignUpView.swift
//  lms
//
//  Created by AI Agent on 21/05/26.
//

import SwiftUI

struct SignUpView: View {
    var viewModel: AuthViewModel
    @Binding var path: [AuthRoute]
    
    @State private var firstName = ""
    @State private var middleName = ""
    @State private var lastName = ""
    @State private var dateOfBirth: Date = {
        Calendar.current.date(byAdding: .year, value: -18, to: Date()) ?? Date()
    }()
    @State private var gender = "Select"
    @State private var educationQualification = ""
    @State private var nationality = ""
    @State private var email = ""
    @State private var phone = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var agreeToTerms = false
    @State private var showTermsSheet = false
    
    let genders = ["Select", "Male", "Female", "Other"]
    let educationOptions = ["High School", "Diploma", "B.Tech", "B.E.", "B.Sc", "B.Com", "B.A.", "M.Tech", "M.E.", "M.Sc", "MBA", "Ph.D.", "Other"]
    let nationalityOptions = ["Indian", "American", "British", "Canadian", "Australian", "German", "French", "Japanese", "Singaporean", "Other"]
    
    private var isOver18: Bool {
        guard let cutoffDate = Calendar.current.date(byAdding: .year, value: -18, to: Date()) else {
            return false
        }
        // User must be born on or before the cutoff date (which is exactly 18 years ago)
        return dateOfBirth <= cutoffDate
    }
    
    private var isFormValid: Bool {
        !firstName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !lastName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        isOver18 &&
        gender != "Select" &&
        !educationQualification.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !nationality.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !password.isEmpty &&
        !confirmPassword.isEmpty &&
        agreeToTerms
    }
    
    @FocusState private var focusedField: Field?
    
    enum Field {
        case firstName
        case middleName
        case lastName
        case educationQualification
        case nationality
        case email
        case phone
        case password
        case confirmPassword
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Form Fields
                VStack(spacing: 20) {
                    Group {
                        CustomInputField(title: "First Name", icon: "person.fill", placeholder: "John", text: $firstName, field: .firstName, focusedField: $focusedField, nextField: .middleName)
                        
                        CustomInputField(title: "Middle Name (Optional)", icon: "person.fill", placeholder: "M.", text: $middleName, field: .middleName, focusedField: $focusedField, nextField: .lastName, isRequired: false)
                        
                        CustomInputField(title: "Last Name", icon: "person.fill", placeholder: "Doe", text: $lastName, field: .lastName, focusedField: $focusedField, nextField: .educationQualification)
                    }
                    
                    // Date of Birth & Gender Rows side-by-side
                    HStack(alignment: .top, spacing: 16) {
                        // Date of Birth Section
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 2) {
                                Text("Date of Birth")
                                Text("*")
                                    .foregroundStyle(.red)
                            }
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            HStack {
                                Image(systemName: "calendar")
                                    .foregroundStyle(AppTheme.Colors.textSecondary)
                                    .frame(width: 20)
                                    .accessibilityHidden(true)
                                
                                Spacer()
                                
                                DatePicker("", selection: $dateOfBirth, displayedComponents: .date)
                                    .labelsHidden()
                                    .tint(AppTheme.Colors.primary)
                                    .accessibilityLabel("Date of Birth")
                            }
                            .padding(.horizontal, 16)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(AppTheme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 34))
                            .overlay(
                                RoundedRectangle(cornerRadius: 34)
                                    .stroke(!isOver18 ? Color.red : Color.clear, lineWidth: 1.5)
                            )
                            
                            if !isOver18 {
                                Text("You must be 18+")
                                    .font(.caption2.bold())
                                    .foregroundStyle(.red)
                                    .padding(.horizontal, 4)
                            }
                        }
                        
                        // Gender Section
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 2) {
                                Text("Gender")
                                Text("*")
                                    .foregroundStyle(.red)
                            }
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            HStack {
                                Image(systemName: "person.circle.fill")
                                    .foregroundStyle(AppTheme.Colors.textSecondary)
                                    .frame(width: 20)
                                    .accessibilityHidden(true)
                                
                                Spacer()
                                
                                Picker("", selection: $gender) {
                                    ForEach(genders, id: \.self) {
                                        Text($0)
                                    }
                                }
                                .pickerStyle(.menu)
                                .tint(AppTheme.Colors.primary)
                                .accessibilityLabel("Gender")
                            }
                            .padding(.leading, 16)
                            .padding(.trailing, 8)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(AppTheme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 34))
                        }
                    }
                    
                    Group {
                        SuggestiveInputField(
                            title: "Education Qualification",
                            icon: "graduationcap.fill",
                            placeholder: "e.g. B.Tech",
                            text: $educationQualification,
                            suggestions: educationOptions,
                            field: .educationQualification,
                            focusedField: $focusedField,
                            nextField: .nationality
                        )
                        
                        SuggestiveInputField(
                            title: "Nationality",
                            icon: "globe",
                            placeholder: "e.g. Indian",
                            text: $nationality,
                            suggestions: nationalityOptions,
                            field: .nationality,
                            focusedField: $focusedField,
                            nextField: .email
                        )
                    }
                    
                    Group {
                        CustomInputField(title: "Email Address", icon: "envelope.fill", placeholder: "john.doe@example.com", text: $email, field: .email, focusedField: $focusedField, nextField: .phone, autoCapitalization: .never)
                        
                        CustomInputField(title: "Phone Number", icon: "phone.fill", placeholder: "10-digit number", text: $phone, field: .phone, focusedField: $focusedField, nextField: .password, keyboardType: .phonePad)
                        
                        CustomInputField(title: "Password", icon: "lock.fill", placeholder: "Minimum 6 characters", text: $password, field: .password, focusedField: $focusedField, nextField: .confirmPassword, isSecure: true)
                        
                        CustomInputField(title: "Confirm Password", icon: "lock.shield.fill", placeholder: "Repeat password", text: $confirmPassword, field: .confirmPassword, focusedField: $focusedField, nextField: nil, isSecure: true) {
                            performSignUp()
                        }
                    }
                        
                        // Terms & Conditions
                        HStack(spacing: 8) {
                            Button(action: { agreeToTerms.toggle() }) {
                                Image(systemName: agreeToTerms ? "checkmark.square.fill" : "square")
                                    .foregroundStyle(agreeToTerms ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                    .font(.body)
                                    .accessibilityHidden(true)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Agree to Terms")
                            .accessibilityValue(agreeToTerms ? "Selected" : "Not selected")
                            
                            HStack(spacing: 4) {
                                Text("I agree to the")
                                    .font(.footnote)
                                    .foregroundStyle(AppTheme.Colors.textSecondary)
                                
                                Button(action: { showTermsSheet = true }) {
                                    Text("Terms of Service & Privacy Policy")
                                        .font(.footnote)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(AppTheme.Colors.primary)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 4)
                        
                        // Error Display
                        if let errorMessage = viewModel.errorMessage {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.circle.fill")
                                    .foregroundStyle(.red)
                                    .accessibilityHidden(true)
                                Text(errorMessage)
                                    .font(.footnote)
                                    .foregroundStyle(.red)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(.horizontal, 4)
                            .transition(.opacity)
                        }
                        
                        // Sign Up Button
                        Button(action: performSignUp) {
                            HStack {
                                Spacer()
                                if viewModel.isLoading {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Text("Sign Up")
                                        .font(.headline)
                                        .fontWeight(.bold)
                                }
                                Spacer()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(AppTheme.Colors.primary)
                        .controlSize(.large)
                        .buttonBorderShape(.roundedRectangle(radius: 34))
                        .accessibilityHint("Creates your account")
                        .disabled(!isFormValid || viewModel.isLoading)
                        
                        // Link back to Sign In
                        HStack(spacing: 4) {
                            Text("Already have an account?")
                                .font(.footnote)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            Button(action: {
                                if !path.isEmpty {
                                    path.removeLast()
                                }
                            }) {
                                Text("Sign In")
                                    .font(.footnote)
                                    .fontWeight(.bold)
                                    .foregroundStyle(AppTheme.Colors.primary)
                            }
                        }
                        .padding(.top, 8)
                        .padding(.bottom, 32)
                    }
                    .padding()
                }
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle("Create Account")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                viewModel.clearError()
            }
            .sheet(isPresented: $showTermsSheet) {
                TermsAndConditionsView(agreeToTerms: $agreeToTerms)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
        }
        
        private func performSignUp() {
            focusedField = nil
            
            guard !firstName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                viewModel.errorMessage = "First name is required."
                return
            }
            
            guard !lastName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                viewModel.errorMessage = "Last name is required."
                return
            }
            
            guard isOver18 else {
                viewModel.errorMessage = "You must be 18+ to register."
                return
            }
            
            guard gender != "Select" else {
                viewModel.errorMessage = "Please select your gender."
                return
            }
            
            guard !educationQualification.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                viewModel.errorMessage = "Please enter or select your education qualification."
                return
            }
            
            guard !nationality.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                viewModel.errorMessage = "Please enter or select your nationality."
                return
            }
            
            guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                viewModel.errorMessage = "Email address is required."
                return
            }
            
            guard !phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                viewModel.errorMessage = "Phone number is required."
                return
            }
            
            guard !password.isEmpty else {
                viewModel.errorMessage = "Password is required."
                return
            }
            
            guard password.count >= 6 else {
                viewModel.errorMessage = "Password must be at least 6 characters."
                return
            }
            
            guard password == confirmPassword else {
                viewModel.errorMessage = "Passwords do not match."
                return
            }
            
            guard agreeToTerms else {
                viewModel.errorMessage = "You must agree to the Terms of Service."
                return
            }
            
            Task {
                let success = await viewModel.signUp(
                    firstName: firstName,
                    middleName: middleName,
                    lastName: lastName,
                    dateOfBirth: dateOfBirth,
                    gender: gender,
                    educationQualification: educationQualification,
                    nationality: nationality,
                    email: email,
                    phone: phone,
                    password: password
                )
                if success {
                    // Navigate to OTP verification page
                    path.append(.otpVerification(emailOrPhone: email, isSignUpFlow: true))
                }
            }
        }
    }
        
        #Preview {
            NavigationStack {
                SignUpView(viewModel: AuthViewModel(), path: .constant([]))
            }
        }
        
        struct CustomInputField: View {
            let title: String
            let icon: String
            let placeholder: String
            @Binding var text: String
            let field: SignUpView.Field
            var focusedField: FocusState<SignUpView.Field?>.Binding
            let nextField: SignUpView.Field?
            var keyboardType: UIKeyboardType = .default
            var autoCapitalization: TextInputAutocapitalization = .sentences
            var isSecure: Bool = false
            var isRequired: Bool = true
            var onSubmit: (() -> Void)? = nil
            
            @State private var showPassword = false
            
            var body: some View {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 2) {
                        Text(title)
                        if isRequired {
                            Text("*")
                                .foregroundStyle(.red)
                        }
                    }
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    
                    HStack(spacing: 34) {
                        Image(systemName: icon)
                            .foregroundStyle(focusedField.wrappedValue == field ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                            .frame(width: 20)
                            .accessibilityHidden(true)
                        
                        if isSecure {
                            if showPassword {
                                TextField(placeholder, text: $text)
                                    .focused(focusedField, equals: field)
                                    .submitLabel(nextField == nil ? .done : .next)
                                    .accessibilityLabel(title)
                                    .onSubmit {
                                        if let next = nextField {
                                            focusedField.wrappedValue = next
                                        }
                                        onSubmit?()
                                    }
                            } else {
                                SecureField(placeholder, text: $text)
                                    .focused(focusedField, equals: field)
                                    .submitLabel(nextField == nil ? .done : .next)
                                    .accessibilityLabel(title)
                                    .onSubmit {
                                        if let next = nextField {
                                            focusedField.wrappedValue = next
                                        }
                                        onSubmit?()
                                    }
                            }
                            
                            Button(action: { showPassword.toggle() }) {
                                Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                    .foregroundStyle(AppTheme.Colors.textSecondary)
                            }
                            .accessibilityLabel("Password visibility")
                            .accessibilityValue(showPassword ? "Visible" : "Hidden")
                        } else {
                            TextField(placeholder, text: $text)
                                .keyboardType(keyboardType)
                                .textInputAutocapitalization(autoCapitalization)
                                .focused(focusedField, equals: field)
                                .submitLabel(nextField == nil ? .done : .next)
                                .accessibilityLabel(title)
                                .onSubmit {
                                    if let next = nextField {
                                        focusedField.wrappedValue = next
                                    }
                                    onSubmit?()
                                }
                        }
                    }
                    .padding()
                    .background(AppTheme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 34))
                    .overlay(
                        RoundedRectangle(cornerRadius: 34)
                            .stroke(focusedField.wrappedValue == field ? AppTheme.Colors.primary : Color.clear, lineWidth: 1.5)
                    )
                }
            }
        }
        
        struct SuggestiveInputField: View {
            let title: String
            let icon: String
            let placeholder: String
            @Binding var text: String
            let suggestions: [String]
            let field: SignUpView.Field
            var focusedField: FocusState<SignUpView.Field?>.Binding
            let nextField: SignUpView.Field?
            
            var isRequired: Bool = true
            
            @State private var showSuggestions = false
            
            private var filteredSuggestions: [String] {
                if text.isEmpty {
                    return suggestions
                } else {
                    return suggestions.filter { $0.localizedCaseInsensitiveContains(text) && $0.lowercased() != text.lowercased() }
                }
            }
            
            var body: some View {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 2) {
                        Text(title)
                        if isRequired {
                            Text("*")
                                .foregroundStyle(.red)
                        }
                    }
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 34) {
                            Image(systemName: icon)
                                .foregroundStyle(focusedField.wrappedValue == field ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                .frame(width: 20)
                                .accessibilityHidden(true)
                            
                            TextField(placeholder, text: $text)
                                .focused(focusedField, equals: field)
                                .submitLabel(nextField == nil ? .done : .next)
                                .accessibilityLabel(title)
                                .onSubmit {
                                    if let next = nextField {
                                        focusedField.wrappedValue = next
                                    }
                                }
                        }
                        .padding()
                        .background(AppTheme.Colors.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 34))
                        .overlay(
                            RoundedRectangle(cornerRadius: 34)
                                .stroke(focusedField.wrappedValue == field ? AppTheme.Colors.primary : Color.clear, lineWidth: 1.5)
                        )
                        
                        // Suggestions List Container
                        if showSuggestions && !filteredSuggestions.isEmpty {
                            VStack(alignment: .leading, spacing: 0) {
                                ScrollView(.vertical) {
                                    VStack(alignment: .leading, spacing: 0) {
                                        ForEach(filteredSuggestions, id: \.self) { suggestion in
                                            Button(action: {
                                                text = suggestion
                                                withAnimation(.easeInOut(duration: 0.2)) {
                                                    showSuggestions = false
                                                }
                                                focusedField.wrappedValue = nextField
                                            }) {
                                                HStack {
                                                    Text(suggestion)
                                                        .font(.subheadline)
                                                        .foregroundStyle(AppTheme.Colors.textPrimary)
                                                    Spacer()
                                                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                                                        .font(.caption2)
                                                        .foregroundStyle(AppTheme.Colors.textSecondary)
                                                        .accessibilityHidden(true)
                                                }
                                                .padding(.horizontal, 16)
                                                .padding(.vertical, 12)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                                .background(Color.black.opacity(0.01))
                                            }
                                            .buttonStyle(.plain)
                                            
                                            if suggestion != filteredSuggestions.last {
                                                Divider()
                                                    .padding(.horizontal, 16)
                                            }
                                        }
                                    }
                                }
                                .frame(maxHeight: 180)
                            }
                            .background(AppTheme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                            .padding(.top, 4)
                            .transition(.opacity)
                        }
                    }
                }
                .onChange(of: focusedField.wrappedValue) { _, newValue in
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showSuggestions = (newValue == field)
                    }
                }
                .onChange(of: text) { _, _ in
                    if focusedField.wrappedValue == field {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showSuggestions = true
                        }
                    }
                }
            }
        }
