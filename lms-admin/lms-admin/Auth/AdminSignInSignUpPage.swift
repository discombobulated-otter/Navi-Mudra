//
//  AdminSignInSignUpPage.swift
//  lms-admin
//

import SwiftUI

public struct AdminSignInSignUpPage: View {
    @State private var path: [AdminAuthRoute] = []
    @State private var viewModel: AdminAuthViewModel
    
    public var onSignInSuccess: (() -> Void)?
    
    /// Pass an external viewModel from lms_adminApp so dummyRole is visible there.
    /// Falls back to creating its own instance when used in previews.
    public init(
        viewModel: AdminAuthViewModel? = nil,
        onSignInSuccess: (() -> Void)? = nil
    ) {
        self._viewModel = State(wrappedValue: viewModel ?? AdminAuthViewModel())
        self.onSignInSuccess = onSignInSuccess
    }
    
    public var body: some View {
        NavigationStack(path: $path) {
            AdminSignInView(viewModel: viewModel, path: $path)
                .navigationDestination(for: AdminAuthRoute.self) { route in
                    switch route {
                    case .signIn:
                        AdminSignInView(viewModel: viewModel, path: $path)
                    case .forgotPassword:
                        AdminForgotPasswordView(viewModel: viewModel, path: $path)
                    case .otpVerification(let email):
                        AdminOTPVerificationView(viewModel: viewModel, path: $path, email: email)
                    }
                }
        }
        .transition(.asymmetric(
            insertion: .move(edge: .leading).combined(with: .opacity),
            removal: .move(edge: .trailing).combined(with: .opacity)
        ))
        .animation(.default, value: viewModel.isAuthenticated)
        .onChange(of: viewModel.isAuthenticated) { oldValue, newValue in
            if newValue {
                onSignInSuccess?()
            }
        }
        .onAppear {
            viewModel.resetStates()
        }
    }
}

#Preview {
    AdminSignInSignUpPage()
}
