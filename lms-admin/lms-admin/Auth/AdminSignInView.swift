//
//  AdminSignInView.swift
//  lms-admin
//

import SwiftUI

struct AdminSignInView: View {
    var viewModel: AdminAuthViewModel
    @Binding var path: [AdminAuthRoute]
    
    @State private var email = ""
    @State private var password = ""
    @State private var rememberMe = false
    @State private var showPassword = false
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
                        Image("AppLogo")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 100, height: 100)
                            .clipShape(RoundedRectangle(cornerRadius: 22))
                            .shadow(color: AppTheme.Colors.primary.opacity(0.3), radius: 12, y: 4)
                            .padding(.top, 40)
                            .accessibilityHidden(true)
                        
                        Text("LMS Admin Portal")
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
                                
                                TextField("you@bank.com", text: $email)
                                    .textInputAutocapitalization(.never)
                                    .keyboardType(.emailAddress)
                                    .focused($focusedField, equals: .email)
                                    .submitLabel(.next)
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
                                        .onSubmit {
                                            performSignIn()
                                        }
                                } else {
                                    SecureField("••••••••", text: $password)
                                        .focused($focusedField, equals: .password)
                                        .submitLabel(.done)
                                        .onSubmit {
                                            performSignIn()
                                        }
                                }
                                
                                Button(action: { showPassword.toggle() }) {
                                    Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                        .foregroundStyle(AppTheme.Colors.textSecondary)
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
                    
                    // Remember Me Toggle & Forgot Password
                    HStack {
                        Toggle(isOn: $rememberMe) {
                            Text("Remember device")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.Colors.textPrimary)
                        }
                        .toggleStyle(AdminCheckboxToggleStyle())
                        
                        Spacer()
                        
                        Button(action: {
                            path.append(.forgotPassword)
                        }) {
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
                    .buttonBorderShape(.roundedRectangle(radius: 50))
                    .disabled(email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty || viewModel.isLoading)
                    Spacer(minLength: 32)
                }
                .padding()
            }
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .onAppear {
            viewModel.clearError()
        }
    }
    
    private func performSignIn() {
        focusedField = nil
        Task {
            _ = await viewModel.signIn(email: email, password: password)
        }
    }
}

// MARK: - Admin Checkbox Toggle Style
struct AdminCheckboxToggleStyle: ToggleStyle {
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
    }
}

#Preview {
    NavigationStack {
        AdminSignInView(viewModel: AdminAuthViewModel(), path: .constant([]))
    }
}
