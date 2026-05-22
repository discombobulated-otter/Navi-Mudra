//
//  AdminOTPVerificationView.swift
//  lms-admin
//

import SwiftUI

struct AdminOTPVerificationView: View {
    var viewModel: AdminAuthViewModel
    @Binding var path: [AdminAuthRoute]
    
    let email: String
    
    @State private var otpCode = ""
    @FocusState private var isFocused: Bool
    
    // Resend timer state
    @State private var timeRemaining = 30
    @State private var isTimerActive = true
    
    var body: some View {
        VStack {
            ScrollView {
                VStack(spacing: 32) {
                    // Header Section
                    VStack(spacing: 12) {
                        Image(systemName: "envelope.badge.shield.half.filled")
                            .font(.system(size: 64))
                            .foregroundStyle(AppTheme.Colors.primary)
                            .padding(.top, 40)
                        
                        Text("MFA Verification")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                        
                        Text("We have sent a 6-digit verification code to:")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                        
                        Text(email)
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
            let success = await viewModel.sendOTP(email: email)
            if success {
                startTimer()
            }
        }
    }
}

#Preview {
    NavigationStack {
        AdminOTPVerificationView(
            viewModel: AdminAuthViewModel(),
            path: .constant([]),
            email: "admin@bank.com"
        )
    }
}
