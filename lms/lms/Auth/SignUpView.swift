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
    
    @State private var fullName = ""
    @State private var email = ""
    @State private var phone = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var agreeToTerms = false
    @State private var showTermsSheet = false
    
    @FocusState private var focusedField: Field?
    
    enum Field {
        case fullName
        case email
        case phone
        case password
        case confirmPassword
    }
    
    var body: some View {
        VStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 8) {
                        Text("Create Account")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                        
                        Text("Join us to start learning and tracking your loans")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 12)
                    
                    // Fields
                    VStack(spacing: 16) {
                        // Full Name
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Full Name")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            HStack(spacing: 12) {
                                Image(systemName: "person.fill")
                                    .foregroundStyle(focusedField == .fullName ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                TextField("John Doe", text: $fullName)
                                    .focused($focusedField, equals: .fullName)
                                    .submitLabel(.next)
                                    .onSubmit { focusedField = .email }
                            }
                            .padding()
                            .background(AppTheme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(focusedField == .fullName ? AppTheme.Colors.primary : Color.clear, lineWidth: 1.5)
                            )
                        }
                        
                        // Email
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Email Address")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            HStack(spacing: 12) {
                                Image(systemName: "envelope.fill")
                                    .foregroundStyle(focusedField == .email ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                TextField("john.doe@example.com", text: $email)
                                    .textInputAutocapitalization(.never)
                                    .keyboardType(.emailAddress)
                                    .focused($focusedField, equals: .email)
                                    .submitLabel(.next)
                                    .onSubmit { focusedField = .phone }
                            }
                            .padding()
                            .background(AppTheme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(focusedField == .email ? AppTheme.Colors.primary : Color.clear, lineWidth: 1.5)
                            )
                        }
                        
                        // Phone Number
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Phone Number")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            HStack(spacing: 12) {
                                Image(systemName: "phone.fill")
                                    .foregroundStyle(focusedField == .phone ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                TextField("10-digit number", text: $phone)
                                    .keyboardType(.phonePad)
                                    .focused($focusedField, equals: .phone)
                                    .submitLabel(.next)
                                    .onSubmit { focusedField = .password }
                            }
                            .padding()
                            .background(AppTheme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(focusedField == .phone ? AppTheme.Colors.primary : Color.clear, lineWidth: 1.5)
                            )
                        }
                        
                        // Password
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Password")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            HStack(spacing: 12) {
                                Image(systemName: "lock.fill")
                                    .foregroundStyle(focusedField == .password ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                SecureField("Minimum 6 characters", text: $password)
                                    .focused($focusedField, equals: .password)
                                    .submitLabel(.next)
                                    .onSubmit { focusedField = .confirmPassword }
                            }
                            .padding()
                            .background(AppTheme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(focusedField == .password ? AppTheme.Colors.primary : Color.clear, lineWidth: 1.5)
                            )
                        }
                        
                        // Confirm Password
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Confirm Password")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            HStack(spacing: 12) {
                                Image(systemName: "lock.shield.fill")
                                    .foregroundStyle(focusedField == .confirmPassword ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                SecureField("Repeat password", text: $confirmPassword)
                                    .focused($focusedField, equals: .confirmPassword)
                                    .submitLabel(.done)
                                    .onSubmit { performSignUp() }
                            }
                            .padding()
                            .background(AppTheme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(focusedField == .confirmPassword ? AppTheme.Colors.primary : Color.clear, lineWidth: 1.5)
                            )
                        }
                    }
                    
                    // Terms & Conditions - tappable row that opens sheet
                    Button {
                        focusedField = nil
                        if agreeToTerms {
                            agreeToTerms = false
                        } else {
                            agreeToTerms = true
                            showTermsSheet = true
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: agreeToTerms ? "checkmark.square.fill" : "square")
                                .foregroundStyle(agreeToTerms ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                .font(.body)
                            
                            Text("I agree to the ")
                                .font(.footnote)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            + Text("Terms of Service & Privacy Policy")
                                .font(.footnote)
                                .fontWeight(.bold)
                                .foregroundStyle(AppTheme.Colors.primary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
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
                    .buttonBorderShape(.roundedRectangle(radius: 12))
                    .disabled(viewModel.isLoading)
                }
                .padding()
            }
            
            Spacer()
            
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
            .padding(.bottom, 16)
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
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
                fullName: fullName,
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
