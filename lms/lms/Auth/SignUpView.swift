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
    @State private var dateOfBirth = Date()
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
                        
                        CustomInputField(title: "Middle Name (Optional)", icon: "person.fill", placeholder: "M.", text: $middleName, field: .middleName, focusedField: $focusedField, nextField: .lastName)
                        
                        CustomInputField(title: "Last Name", icon: "person.fill", placeholder: "Doe", text: $lastName, field: .lastName, focusedField: $focusedField, nextField: .educationQualification)
                    }
                    
                    // Date of Birth & Gender Rows side-by-side
                    HStack(alignment: .top, spacing: 16) {
                        // Date of Birth Section
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Date of Birth")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            HStack {
                                Image(systemName: "calendar")
                                    .foregroundStyle(AppTheme.Colors.textSecondary)
                                    .frame(width: 20)
                                
                                Spacer()
                                
                                DatePicker("", selection: $dateOfBirth, displayedComponents: .date)
                                    .labelsHidden()
                                    .tint(AppTheme.Colors.primary)
                            }
                            .padding(.horizontal, 16)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(AppTheme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 34))
                        }
                        
                        // Gender Section
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Gender")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            HStack {
                                Image(systemName: "person.circle.fill")
                                    .foregroundStyle(AppTheme.Colors.textSecondary)
                                    .frame(width: 20)
                                
                                Spacer()
                                
                                Picker("", selection: $gender) {
                                    ForEach(genders, id: \.self) {
                                        Text($0)
                                    }
                                }
                                .pickerStyle(.menu)
                                .tint(AppTheme.Colors.primary)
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
                        CustomInputField(title: "Education Qualification", icon: "graduationcap.fill", placeholder: "e.g. B.Tech", text: $educationQualification, field: .educationQualification, focusedField: $focusedField, nextField: .nationality)
                        
                        CustomInputField(title: "Nationality", icon: "globe", placeholder: "e.g. Indian", text: $nationality, field: .nationality, focusedField: $focusedField, nextField: .email)
                        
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
                            }
                            .buttonStyle(.plain)
                            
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
                        .disabled(viewModel.isLoading)
                        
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
            
            guard agreeToTerms else {
                viewModel.errorMessage = "You must agree to the Terms of Service."
                return
            }
            
            guard password == confirmPassword else {
                viewModel.errorMessage = "Passwords do not match."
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
            var onSubmit: (() -> Void)? = nil
            
            var body: some View {
                VStack(alignment: .leading, spacing: 8) {
                    Text(title)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                    
                    HStack(spacing: 34) {
                        Image(systemName: icon)
                            .foregroundStyle(focusedField.wrappedValue == field ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                            .frame(width: 20)
                        
                        if isSecure {
                            SecureField(placeholder, text: $text)
                                .focused(focusedField, equals: field)
                                .submitLabel(nextField == nil ? .done : .next)
                                .onSubmit {
                                    if let next = nextField {
                                        focusedField.wrappedValue = next
                                    }
                                    onSubmit?()
                                }
                        } else {
                            TextField(placeholder, text: $text)
                                .keyboardType(keyboardType)
                                .textInputAutocapitalization(autoCapitalization)
                                .focused(focusedField, equals: field)
                                .submitLabel(nextField == nil ? .done : .next)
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
