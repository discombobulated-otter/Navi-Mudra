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
        self._viewModel = State(wrappedValue: BorrowerViewModel(borrower: profile, dataStore: store))
    }

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .environment(viewModel)
        }
    }
}
