//
//  lmsApp.swift
//  lms
//
//  Created by Kartik Kaushik on 19/05/26.
//

import SwiftUI

@main
struct lmsApp: App {

    @State private var dataStore = BorrowerDataStore()
    @State private var viewModel: BorrowerViewModel

    init() {
        let store = BorrowerDataStore()
        let userId = UUID()
        let profile = store.createBorrowerProfile(userId: userId, firstName: "Arjun", lastName: "Mehta")
        self._dataStore = State(wrappedValue: store)
        let vm = BorrowerViewModel(borrower: profile, dataStore: store)
        vm.session.isLoggedIn = false
        self._viewModel = State(wrappedValue: vm)
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if viewModel.session.isLoggedIn {
                    ContentView(viewModel: viewModel)
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                } else {
                    SignInSignUpPage(onSignInSuccess: {
                        withAnimation(.easeInOut(duration: 0.4)) {
                            viewModel.session.isLoggedIn = true
                        }
                    })
                    .transition(.opacity.combined(with: .scale(scale: 1.05)))
                }
            }
            .animation(.easeInOut(duration: 0.4), value: viewModel.session.isLoggedIn)
        }
    }
}
