//
//  OTPVerificationView.swift
//  lms
//
//  Created by AI Agent on 21/05/26.
//

import SwiftUI

struct OTPVerificationView: View {
    var viewModel: AuthViewModel
    @Binding var path: [AuthRoute]
    
    let emailOrPhone: String
    let isSignUpFlow: Bool
    
    @State private var otpCode = ""
    @FocusState private var isFocused: Bool
    
    // Resend timer state
    @State private var timeRemaining = 30
    @State private var isTimerActive = true
    
    // Reset password state (used only if !isSignUpFlow)
    @State private var newPassword = ""
    @State private var confirmNewPassword = ""
    @FocusState private var activeResetField: ResetField?
    
    enum ResetField {
        case password, confirmPassword
    }
    
    var body: some View {
        VStack {
            ScrollView {
                VStack(spacing: 32) {
                    if !viewModel.otpVerified {
                        // MARK: - OTP Verification Section
                        VStack(spacing: 12) {
                            Image(systemName: "envelope.badge.shield.half.filled")
                                .font(.system(size: 64))
                                .foregroundStyle(AppTheme.Colors.primary)
                                .padding(.top, 24)
                                .accessibilityHidden(true)
                            
                            Text("Verify Your Identity")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundStyle(AppTheme.Colors.textPrimary)
                            
                            Text("We have sent a 6-digit verification code to:")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            Text(emailOrPhone)
                                .font(.headline)
                                .foregroundStyle(AppTheme.Colors.textPrimary)
                                .padding(.bottom, 12)
                        }
                        
                        // 6-Digit Entry Fields
                        VStack(spacing: 16) {
                            ZStack {
                                // Invisible text field for capturing keyboard entry (autofill friendly)
                                TextField("", text: $otpCode)
                                    .keyboardType(.numberPad)
                                    .textContentType(.oneTimeCode)
                                    .focused($isFocused)
                                    .opacity(0.01)
                                    .frame(width: 1, height: 1)
                                
                                // Beautiful 6 boxes layout
                                HStack(spacing: 12) {
                                    ForEach(0..<6, id: \.self) { index in
                                        Text(getDigit(at: index))
                                            .font(.title2)
                                            .fontWeight(.bold)
                                            .foregroundStyle(AppTheme.Colors.textPrimary)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 56)
                                            .background(AppTheme.Colors.surface)
                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .stroke(getBorderColor(at: index), lineWidth: 1.5)
                                            )
                                            .contentShape(Rectangle())
                                            .onTapGesture {
                                                isFocused = true
                                            }
                                    }
                                }
                            }
                            
                            Text("Tap the boxes to type")
                                .font(.caption)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                        }
                        .padding(.horizontal, 8)
                        
                        // Error message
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
                        
                        // Timer & Resend Button
                        HStack {
                            Text("Didn't receive the code?")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            if timeRemaining > 0 {
                                Text("Resend in \(timeRemaining)s")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(AppTheme.Colors.primary)
                            } else {
                                Button(action: resendOTP) {
                                    Text("Resend Code")
                                        .font(.subheadline)
                                        .fontWeight(.bold)
                                        .foregroundStyle(AppTheme.Colors.primary)
                                }
                                .disabled(viewModel.isLoading)
                            }
                        }
                        .padding(.top, 8)
                        
                        // Verify Button
                        Button(action: verifyOTP) {
                            HStack {
                                Spacer()
                                if viewModel.isLoading {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Text("Verify & Proceed")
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
                        .disabled(otpCode.count < 6 || viewModel.isLoading)
                        
                    } else if !isSignUpFlow && !viewModel.resetPasswordSuccess {
                        // MARK: - Reset Password Form (Forgot Password path only)
                        VStack(spacing: 24) {
                            VStack(spacing: 12) {
                                Image(systemName: "lock.shield.fill")
                                    .font(.system(size: 64))
                                    .foregroundStyle(AppTheme.Colors.primary)
                                    .padding(.top, 24)
                                    .accessibilityHidden(true)
                                
                                Text("Create New Password")
                                    .font(.largeTitle)
                                    .fontWeight(.bold)
                                    .foregroundStyle(AppTheme.Colors.textPrimary)
                                
                                Text("Your identity has been verified. Choose a strong new password below.")
                                    .font(.subheadline)
                                    .foregroundStyle(AppTheme.Colors.textSecondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 16)
                            }
                            
                            VStack(spacing: 20) {
                                // New Password
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack(spacing: 2) {
                                        Text("New Password")
                                        Text("*")
                                            .foregroundStyle(.red)
                                    }
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(AppTheme.Colors.textSecondary)
                                    
                                    HStack(spacing: 12) {
                                        Image(systemName: "lock.fill")
                                            .foregroundStyle(activeResetField == .password ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                            .accessibilityHidden(true)
                                        SecureField("Minimum 6 characters", text: $newPassword)
                                            .focused($activeResetField, equals: .password)
                                            .submitLabel(.next)
                                            .onSubmit { activeResetField = .confirmPassword }
                                    }
                                    .padding()
                                    .background(AppTheme.Colors.surface)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(activeResetField == .password ? AppTheme.Colors.primary : Color.clear, lineWidth: 1.5)
                                    )
                                }
                                
                                // Confirm New Password
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack(spacing: 2) {
                                        Text("Confirm New Password")
                                        Text("*")
                                            .foregroundStyle(.red)
                                    }
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(AppTheme.Colors.textSecondary)
                                    
                                    HStack(spacing: 12) {
                                        Image(systemName: "lock.shield.fill")
                                            .foregroundStyle(activeResetField == .confirmPassword ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                            .accessibilityHidden(true)
                                        SecureField("Repeat password", text: $confirmNewPassword)
                                            .focused($activeResetField, equals: .confirmPassword)
                                            .submitLabel(.done)
                                            .onSubmit { performResetPassword() }
                                    }
                                    .padding()
                                    .background(AppTheme.Colors.surface)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(activeResetField == .confirmPassword ? AppTheme.Colors.primary : Color.clear, lineWidth: 1.5)
                                    )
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
                                .transition(.opacity)
                            }
                            
                            // Reset Password Button
                            Button(action: performResetPassword) {
                                HStack {
                                    Spacer()
                                    if viewModel.isLoading {
                                        ProgressView()
                                            .tint(.white)
                                    } else {
                                        Text("Reset Password")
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
                            .disabled(newPassword.isEmpty || confirmNewPassword.isEmpty || viewModel.isLoading)
                        }
                        .padding()
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                        
                    } else if isSignUpFlow {
                        // Registration flow verified - show beautiful loading state
                        VStack(spacing: 24) {
                            Spacer()
                            ProgressView()
                                .tint(AppTheme.Colors.primary)
                                .scaleEffect(1.5)
                            Text("Setting up your dashboard...")
                                .font(.headline)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            Spacer()
                        }
                        .frame(maxWidth: .infinity, minHeight: 300)
                        
                    } else {
                        // Forgot password flow - password reset successfully
                        VStack(spacing: 24) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 80))
                                .foregroundStyle(AppTheme.Colors.primary)
                                .padding(.top, 48)
                                .accessibilityHidden(true)
                            
                            Text("Password Reset Successfully!")
                                .font(.title)
                                .fontWeight(.bold)
                                .foregroundStyle(AppTheme.Colors.textPrimary)
                                .multilineTextAlignment(.center)
                            
                            Text("Your password has been changed. Use your new password to sign in.")
                                .font(.body)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 24)
                            
                            Button(action: navigateToSignIn) {
                                Text("Back to Sign In")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(AppTheme.Colors.primary)
                            .controlSize(.large)
                            .buttonBorderShape(.roundedRectangle(radius: 12))
                        }
                        .padding()
                        .transition(.scale.combined(with: .opacity))
                    }
            
                }
                .padding()
            }
        }
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .onAppear {
            isFocused = true
            startTimer()
            viewModel.clearError()
        }
        .onChange(of: otpCode) { oldValue, newValue in
            // Filter non-numbers
            let filtered = newValue.filter { $0.isNumber }
            if filtered != newValue {
                otpCode = filtered
            }
            // Max length 6
            if otpCode.count > 6 {
                otpCode = String(otpCode.prefix(6))
            }
            // Auto trigger verification when 6 digits are typed
            if otpCode.count == 6 {
                verifyOTP()
            }
        }
    }
    
    // MARK: - Logic Methods
    
    private func getDigit(at index: Int) -> String {
        guard index < otpCode.count else { return "" }
        let startIndex = otpCode.startIndex
        let charIndex = otpCode.index(startIndex, offsetBy: index)
        return String(otpCode[charIndex])
    }
    
    private func getBorderColor(at index: Int) -> Color {
        if isFocused {
            if index == otpCode.count {
                return AppTheme.Colors.primary
            }
            if index == 5 && otpCode.count == 6 {
                return AppTheme.Colors.primary
            }
        }
        return Color.clear
    }
    
    private func startTimer() {
        timeRemaining = 30
        isTimerActive = true
        Task {
            while timeRemaining > 0 && isTimerActive {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if isTimerActive {
                    timeRemaining -= 1
                }
            }
        }
    }
    
    private func verifyOTP() {
        isFocused = false
        Task {
            _ = await viewModel.verifyOTP(otp: otpCode)
        }
    }
    
    private func resendOTP() {
        otpCode = ""
        isFocused = true
        Task {
            let success = await viewModel.sendOTP(emailOrPhone: emailOrPhone)
            if success {
                startTimer()
            }
        }
    }
    
    private func performResetPassword() {
        activeResetField = nil
        Task {
            _ = await viewModel.resetPassword(password: newPassword, confirmPassword: confirmNewPassword)
        }
    }
    
    private func navigateToSignIn() {
        viewModel.resetStates()
        // Pop all views back to SignIn view which is the root
        path.removeAll()
    }
}

#Preview {
    NavigationStack {
        OTPVerificationView(
            viewModel: AuthViewModel(),
            path: .constant([]),
            emailOrPhone: "user@example.com",
            isSignUpFlow: false
        )
    }
}
