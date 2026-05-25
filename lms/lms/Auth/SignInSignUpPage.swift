//
//  SignInSignUpPage.swift
//  lms
//
//  Created by Kartik Kaushik on 21/05/26.
//

import SwiftUI

public struct SignInSignUpPage: View {
    @State private var path: [AuthRoute] = []
    @State private var viewModel = AuthViewModel()
    
    public var onSignInSuccess: ((Bool) -> Void)?
    
    public init(onSignInSuccess: ((Bool) -> Void)? = nil) {
        self.onSignInSuccess = onSignInSuccess
    }
    
    public var body: some View {
        Group {
            if viewModel.isAuthenticated && onSignInSuccess == nil {
                // Mock dashboard shown upon successful login
                DashboardView(viewModel: viewModel)
            } else {
                NavigationStack(path: $path) {
                    SignInView(viewModel: viewModel)
                        .navigationDestination(for: AuthRoute.self) { route in
                            switch route {
                            case .signIn:
                                SignInView(viewModel: viewModel)
                            case .signUp:
                                SignUpView(viewModel: viewModel, path: $path)
                            case .forgotPassword:
                                ForgotPasswordView(viewModel: viewModel, path: $path)
                            case .otpVerification(let emailOrPhone, let isSignUpFlow):
                                OTPVerificationView(viewModel: viewModel, path: $path, emailOrPhone: emailOrPhone, isSignUpFlow: isSignUpFlow)
                            }
                        }
                }
                .transition(.asymmetric(
                    insertion: .move(edge: .leading).combined(with: .opacity),
                    removal: .move(edge: .trailing).combined(with: .opacity)
                ))
            }
        }
        .animation(.default, value: viewModel.isAuthenticated)
        .onChange(of: viewModel.isAuthenticated) { oldValue, newValue in
            if newValue {
                onSignInSuccess?(viewModel.shouldShowKYCAfterSignUp)
            }
        }
    }
}

// MARK: - Mock Dashboard View
struct DashboardView: View {
    var viewModel: AuthViewModel
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Image(systemName: "person.crop.circle.badge.checkmark.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(AppTheme.Colors.primary)
                    .padding(.top, 48)
                
                VStack(spacing: 8) {
                    Text("Welcome to LMS")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundStyle(Color.primary)
                    
                    Text("You have successfully signed in!")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                }
                
                Spacer()
                
                Button(action: {
                    withAnimation {
                        viewModel.isAuthenticated = false
                        viewModel.resetStates()
                    }
                }) {
                    HStack {
                        Spacer()
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                        Text("Sign Out")
                            .font(.headline)
                            .fontWeight(.bold)
                        Spacer()
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.Colors.primary)
                .controlSize(.large)
                .buttonBorderShape(.roundedRectangle(radius: 12))
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle("Dashboard")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

#Preview {
    SignInSignUpPage()
}
