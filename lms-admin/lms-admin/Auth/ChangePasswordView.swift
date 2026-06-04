//
//  ChangePasswordView.swift
//  lms-admin
//

import SwiftUI

public struct ChangePasswordView: View {
    @Bindable var authViewModel: AdminAuthViewModel
    let onSuccess: () -> Void
    
    @State private var currentPassword = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    
    @State private var isCurrentPasswordVisible = false
    @State private var isNewPasswordVisible = false
    @State private var isConfirmPasswordVisible = false
    
    public init(authViewModel: AdminAuthViewModel, onSuccess: @escaping () -> Void) {
        self.authViewModel = authViewModel
        self.onSuccess = onSuccess
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.Colors.background.ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        
                        // Header
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Change Password")
                                .font(AppTheme.Font.title)
                                .foregroundStyle(AppTheme.Colors.textPrimary)
                            
                            Text("Since this is your first time logging in, you must change your temporary password to continue.")
                                .font(AppTheme.Font.body)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                        }
                        .padding(.top, 40)
                        .padding(.bottom, 16)
                        
                        // Error Message
                        if let error = authViewModel.errorMessage {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .accessibilityHidden(true)
                                Text(error)
                                    .font(AppTheme.Font.caption)
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(AppTheme.Colors.danger.opacity(0.1))
                            .foregroundStyle(AppTheme.Colors.danger)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                        
                        // Current Password
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Current Password")
                                .font(AppTheme.Font.caption)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            HStack {
                                if isCurrentPasswordVisible {
                                    TextField("Enter current password", text: $currentPassword)
                                } else {
                                    SecureField("Enter current password", text: $currentPassword)
                                }
                                
                                Button {
                                    isCurrentPasswordVisible.toggle()
                                } label: {
                                    Image(systemName: isCurrentPasswordVisible ? "eye.slash.fill" : "eye.fill")
                                        .foregroundStyle(AppTheme.Colors.textSecondary)
                                }
                                .accessibilityLabel("Current password visibility")
                                .accessibilityValue(isCurrentPasswordVisible ? "Visible" : "Hidden")
                            }
                            .padding()
                            .background(AppTheme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )
                        }
                        
                        // New Password
                        VStack(alignment: .leading, spacing: 8) {
                            Text("New Password")
                                .font(AppTheme.Font.caption)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            HStack {
                                if isNewPasswordVisible {
                                    TextField("Enter new password", text: $newPassword)
                                } else {
                                    SecureField("Enter new password", text: $newPassword)
                                }
                                
                                Button {
                                    isNewPasswordVisible.toggle()
                                } label: {
                                    Image(systemName: isNewPasswordVisible ? "eye.slash.fill" : "eye.fill")
                                        .foregroundStyle(AppTheme.Colors.textSecondary)
                                }
                                .accessibilityLabel("New password visibility")
                                .accessibilityValue(isNewPasswordVisible ? "Visible" : "Hidden")
                            }
                            .padding()
                            .background(AppTheme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )
                        }
                        
                        // Confirm Password
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Confirm New Password")
                                .font(AppTheme.Font.caption)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                            
                            HStack {
                                if isConfirmPasswordVisible {
                                    TextField("Confirm new password", text: $confirmPassword)
                                } else {
                                    SecureField("Confirm new password", text: $confirmPassword)
                                }
                                
                                Button {
                                    isConfirmPasswordVisible.toggle()
                                } label: {
                                    Image(systemName: isConfirmPasswordVisible ? "eye.slash.fill" : "eye.fill")
                                        .foregroundStyle(AppTheme.Colors.textSecondary)
                                }
                                .accessibilityLabel("Confirm password visibility")
                                .accessibilityValue(isConfirmPasswordVisible ? "Visible" : "Hidden")
                            }
                            .padding()
                            .background(AppTheme.Colors.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )
                        }
                        
                        // Submit Button
                        Button {
                            Task {
                                guard newPassword == confirmPassword else {
                                    authViewModel.errorMessage = "New passwords do not match."
                                    return
                                }
                                _ = await authViewModel.changePassword(current: currentPassword, new: newPassword)
                                if authViewModel.errorMessage == nil {
                                    onSuccess()
                                }
                            }
                        } label: {
                            HStack {
                                if authViewModel.isLoading {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Text("Change Password & Continue")
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(AppTheme.Colors.primary)
                            .foregroundStyle(.white)
                            .font(.headline)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .disabled(authViewModel.isLoading || currentPassword.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty)
                        .opacity(authViewModel.isLoading || currentPassword.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty ? 0.6 : 1)
                        .padding(.top, 16)
                        
                        Spacer()
                    }
                    .padding(24)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .onDisappear {
                authViewModel.clearError()
            }
        }
    }
}

#Preview {
    ChangePasswordView(authViewModel: AdminAuthViewModel(), onSuccess: {})
}
