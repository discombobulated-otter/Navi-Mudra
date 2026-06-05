//
//  SignInView.swift
//  lms
//
//  Created by AI Agent on 21/05/26.
//

import SwiftUI

struct SignInView: View {
    var viewModel: AuthViewModel
    
    @State private var email = ""
    @State private var password = ""
    @State private var rememberMe = false
    @State private var showPassword = false
    @State private var showBiometricPrompt = false
    @FocusState private var focusedField: Field?
    
    enum Field {
        case email
        case password
    }
    
    var body: some View {
        VStack {
            ScrollView {
                VStack(spacing: 32) {
                    // Header Section
                    VStack(spacing: 12) {
                        Image(systemName: "nairasign.bank.building")
                            .font(.system(size: 64))
                            .foregroundStyle(AppTheme.Colors.primary)
                            .padding(.top, 24)
                            .accessibilityHidden(true)
                        
                        Text("Welcome to Navi Mudra")
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                        
                    }
                    
                    // Form Fields
                    VStack(spacing: 20) {
                        // Email Field
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 2) {
                                Text("Email Address")
                                Text("*")
                                    .foregroundStyle(.red)
                            }
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            HStack(spacing: 12) {
                                Image(systemName: "envelope.fill")
                                    .foregroundStyle(focusedField == .email ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                    .accessibilityHidden(true)
                                
                                TextField("someone@example.com",text: $email)
                                    .textInputAutocapitalization(.never)
                                    .keyboardType(.emailAddress)
                                    .focused($focusedField, equals: .email)
                                    .submitLabel(.next)
                                    .accessibilityLabel("Email Address")
                                    .onSubmit {
                                        focusedField = .password
                                    }
                            }
                            .padding()
                            .background(AppTheme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(focusedField == .email ? AppTheme.Colors.primary : Color.clear, lineWidth: 1.5)
                            )
                        }
                        
                        // Password Field
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 2) {
                                Text("Password")
                                Text("*")
                                    .foregroundStyle(.red)
                            }
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            HStack(spacing: 12) {
                                Image(systemName: "lock.fill")
                                    .foregroundStyle(focusedField == .password ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                    .accessibilityHidden(true)
                                
                                if showPassword {
                                    TextField("••••••••", text: $password)
                                        .focused($focusedField, equals: .password)
                                        .submitLabel(.done)
                                        .accessibilityLabel("Password")
                                        .onSubmit {
                                            performSignIn()
                                        }
                                } else {
                                    SecureField("••••••••", text: $password)
                                        .focused($focusedField, equals: .password)
                                        .submitLabel(.done)
                                        .accessibilityLabel("Password")
                                        .onSubmit {
                                            performSignIn()
                                        }
                                }
                                
                                Button(action: { showPassword.toggle() }) {
                                    Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                        .foregroundColor(AppTheme.Colors.textSecondary)
                                }
                                .accessibilityLabel("Password visibility")
                                .accessibilityValue(showPassword ? "Visible" : "Hidden")
                            }
                            .padding()
                            .background(AppTheme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(focusedField == .password ? AppTheme.Colors.primary : Color.clear, lineWidth: 1.5)
                            )
                        }
                    }
                    
                    // Remember Me & Forgot Password
                    HStack {
                        Toggle(isOn: $rememberMe) {
                            Text("Remember me")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.Colors.textPrimary)
                        }
                        .toggleStyle(CheckboxToggleStyle())
                        
                        Spacer()
                        
                        NavigationLink(value: AuthRoute.forgotPassword) {
                            Text("Forgot Password?")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundStyle(AppTheme.Colors.primary)
                        }
                    }
                    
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
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                    
                    // Sign In Button
                    Button(action: performSignIn) {
                        HStack {
                            Spacer()
                            if viewModel.isLoading {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Sign In")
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
                    .accessibilityHint("Signs into your account")
                    .disabled(email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty || viewModel.isLoading)
                }
                .padding()
            }
            
            Spacer()
            
            // Sign Up Option Footer
            HStack(spacing: 4) {
                Text("Don't have an account?")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                
                NavigationLink(value: AuthRoute.signUp) {
                    Text("Sign Up")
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
            
            if viewModel.isBiometricEnabled && !TokenManager.shared.hasTokens {
                Task {
                    _ = await viewModel.performBiometricLogin()
                }
            }
        }
        .alert("Enable Biometric Login", isPresented: $showBiometricPrompt) {
            Button("Not Now", role: .cancel) {
                viewModel.hasPromptedForBiometrics = true
            }
            Button("Enable") {
                viewModel.saveBiometricCredentials(email: email, password: password)
            }
        } message: {
            Text("Would you like to use Face ID / Touch ID for faster login next time?")
        }
    }
    
    private func performSignIn() {
        focusedField = nil
        Task {
            let success = await viewModel.signIn(email: email, password: password)
            if success && !viewModel.hasPromptedForBiometrics && BiometricAuthManager.shared.canEvaluatePolicy {
                showBiometricPrompt = true
            }
        }
    }
}

// MARK: - Checkbox Toggle Style
struct CheckboxToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button(action: {
            configuration.isOn.toggle()
        }) {
            HStack(spacing: 8) {
                Image(systemName: configuration.isOn ? "checkmark.square.fill" : "square")
                    .foregroundStyle(configuration.isOn ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                    .font(.body)
                    .accessibilityHidden(true)
                configuration.label
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(configuration.isOn ? "On" : "Off")
    }
}

#Preview {
    NavigationStack {
        SignInView(viewModel: AuthViewModel())
    }
}
