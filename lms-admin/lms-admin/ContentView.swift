//
//  ContentView.swift
//  lms-admin
//
//  Created by Kartik Kaushik on 19/05/26.
//

import SwiftUI

// MARK: - Content View
// The root view of the app. Shows the Manager HomeScreen with preview data.

struct ContentView: View {
    var body: some View {
        // Launch the Manager Tab View with sample data
        ManagerTabView(viewModel: ManagerViewModel.preview())
    }
}

#Preview {
    ContentView()
}
