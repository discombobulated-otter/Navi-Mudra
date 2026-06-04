//
//  AdminForgotPasswordView.swift
//  lms-admin
//
//

import SwiftUI

struct AdminForgotPasswordView: View {
    var viewModel: AdminAuthViewModel
    @Binding var path: [AdminAuthRoute]
    
    @State private var email = ""
    @FocusState private var isFieldFocused: Bool
    
    var body: some View {
        VStack {
            ScrollView {
                VStack(spacing: 32) {
                    // Header Section
                    VStack(spacing: 12) {
                        Image(systemName: "lock.rotation")
                            .font(.system(size: 64))
                            .foregroundStyle(AppTheme.Colors.primary)
                            .padding(.top, 24)
                            .accessibilityHidden(true)
                        
                        Text("Forgot Password?")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                        
                        Text("Enter your email. We'll send you a 6-digit verification code to reset your password.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 16)
                    }
                    
                    // Input Form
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
                            Image(systemName: "envelope.badge.shield.half.filled")
                                .foregroundStyle(isFieldFocused ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                .accessibilityHidden(true)
                            
                            TextField("Enter email", text: $email)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.emailAddress)
                                .focused($isFieldFocused)
                                .submitLabel(.done)
                                .onSubmit {
                                    sendResetCode()
                                }
                        }
                        .padding()
                        .background(AppTheme.Colors.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(isFieldFocused ? AppTheme.Colors.primary : Color.clear, lineWidth: 1.5)
                        )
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
                        .transition(.opacity)
                    }
                    
                    // Send Code Button
                    Button(action: sendResetCode) {
                        HStack {
                            Spacer()
                            if viewModel.isLoading {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Send Code")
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
                    .disabled(email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isLoading)
                }
                .padding()
            }
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .onAppear {
            viewModel.clearError()
        }
    }
    
    private func sendResetCode() {
        isFieldFocused = false
        Task {
            let success = await viewModel.sendOTP(email: email)
            if success {
                path.append(.otpVerification(email: email))
            }
        }
    }
}

#Preview {
    NavigationStack {
        AdminForgotPasswordView(viewModel: AdminAuthViewModel(), path: .constant([]))
    }
}
