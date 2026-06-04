//
//  ForgotPasswordView.swift
//  lms
//
//  Created by Kartik Kaushik on 21/05/26.
//

import SwiftUI

struct ForgotPasswordView: View {
    var viewModel: AuthViewModel
    @Binding var path: [AuthRoute]
    
    @State private var emailOrPhone = ""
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
                            .foregroundColor(AppTheme.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 16)
                    }
                    
                    // Input Form
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 2) {
                            Text("Email Address")
                            Text("*")
                                .foregroundColor(.red)
                        }
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(AppTheme.Colors.textSecondary)
                        
                        HStack(spacing: 12) {
                            Image(systemName: "envelope.badge.shield.half.filled")
                                .foregroundColor(isFieldFocused ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                .accessibilityHidden(true)
                            
                            TextField("Enter email", text: $emailOrPhone)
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
                    .buttonBorderShape(.roundedRectangle(radius: 12))
                    .disabled(emailOrPhone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isLoading)
                }
                .padding()
            }
            
//            Spacer()
            
//            // Footer
//            Button(action: {
//                if !path.isEmpty {
//                    path.removeLast()
//                }
//            }) {
//                HStack(spacing: 4) {
//                    Image(systemName: "chevron.left")
//                        .font(.footnote)
//                        .fontWeight(.bold)
//                    Text("Back to Sign In")
//                        .font(.footnote)
//                        .fontWeight(.bold)
//                }
//                .foregroundStyle(Color.indigoTwilight)
//            }
//            .padding(.bottom, 16)
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .onAppear {
            viewModel.clearError()
        }
    }
    
    private func sendResetCode() {
        isFieldFocused = false
        Task {
            let success = await viewModel.sendOTP(emailOrPhone: emailOrPhone)
            if success {
                path.append(.otpVerification(emailOrPhone: emailOrPhone, isSignUpFlow: false))
            }
        }
    }
}

#Preview {
    NavigationStack {
        ForgotPasswordView(viewModel: AuthViewModel(), path: .constant([]))
    }
}
