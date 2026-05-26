import SwiftUI

// MARK: - Officer View
// Displays a list of all officers reporting to the current manager.
// Shows officer details and performance metrics using native iOS elements.

struct OfficerView: View {
    @Environment(\.dismiss) private var dismiss
    
    // The shared view model with all employee data
    @State var viewModel: ManagerViewModel
    
    var isPresentedAsTab: Bool = false
    
    @State private var showingAddSheet = false
    @State private var newFirstName = ""
    @State private var newLastName = ""
    @State private var newEmail = ""
    @State private var newPhone = ""
    @State private var newBranch = "Mumbai Central"
    
    // Derived Analytics
    private var totalAppsCount: Int {
        viewModel.officersUnderManager.reduce(0) { sum, officer in
            sum + viewModel.applications(forOfficer: officer.id).count
        }
    }
    
    private var totalPipelineVolume: Double {
        viewModel.officersUnderManager.reduce(0) { sum, officer in
            sum + viewModel.applications(forOfficer: officer.id).reduce(0) { $0 + $1.requestedAmount }
        }
    }
    
    var body: some View {
        List {
            // MARK: - Team Analytics Section
            Section {
                // Side-by-side cards (Active Officers & Total Apps)
                HStack(spacing: 16) {
                    // Active Officers
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "person.2.fill")
                                .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                            Text("Active Officers")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text("\(viewModel.officerCount)")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    
                    Divider()
                    
                    // Total Apps
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "doc.fill")
                                .foregroundStyle(Color(red: 0.18, green: 0.75, blue: 0.35))
                            Text("Total Apps")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text("\(totalAppsCount)")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                
                // Full-width card (Total Pipeline Volume)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Total Pipeline Volume")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack {
                        Text(ManagerViewModel.formatIndianAmount(totalPipelineVolume))
                            .font(.title2)
                            .fontWeight(.bold)
                        Spacer()
                        Image(systemName: "chart.bar.fill")
                            .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.6))
                            .font(.title2)
                    }
                }
                .padding(.top, 8) // Slight padding to separate from the top HStack
            } header: {
                Text("Team Analytics")
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .textCase(nil)
            }
            
            // MARK: - Team Members Section
            Section {
                ForEach(viewModel.officersUnderManager) { officer in
                    let apps = viewModel.applications(forOfficer: officer.id)
                    let officerAppsCount = apps.count
                    let officerVolume = apps.reduce(0) { $0 + $1.requestedAmount }
                    
                    NavigationLink(destination: OfficerLoansView(viewModel: viewModel, officer: officer)) {
                        HStack(spacing: 16) {
                            // Avatar
                            ZStack {
                                Circle()
                                    .fill(Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.15))
                                    .frame(width: 44, height: 44)
                                Text(initials(for: officer.fullName))
                                    .font(.headline)
                                    .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                            }
                            
                            // Name & Badges
                            VStack(alignment: .leading, spacing: 6) {
                                Text(officer.fullName)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                
                                HStack(spacing: 8) {
                                    Text("\(officerAppsCount) Apps")
                                        .font(.caption2)
                                        .fontWeight(.bold)
                                        .foregroundStyle(Color(red: 0.2, green: 0.6, blue: 1.0))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 3)
                                        .background(Color(red: 0.2, green: 0.6, blue: 1.0).opacity(0.1))
                                        .cornerRadius(4)
                                    
                                    Text(ManagerViewModel.formatIndianAmount(officerVolume))
                                        .font(.caption2)
                                        .fontWeight(.bold)
                                        .foregroundStyle(Color(red: 0.18, green: 0.75, blue: 0.35))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 3)
                                        .background(Color(red: 0.18, green: 0.75, blue: 0.35).opacity(0.1))
                                        .cornerRadius(4)
                                }
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }
            } header: {
                Text("Team Members")
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .textCase(nil)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Officers")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: { showingAddSheet = true }) {
                    Image(systemName: "person.badge.plus")
                        .fontWeight(.semibold)
                        .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                }
            }
        }
        .fullScreenCover(isPresented: $showingAddSheet) {
            NavigationStack {
                Form {
                    Section("Personal Info") {
                        TextField("First Name", text: $newFirstName)
                        TextField("Last Name", text: $newLastName)
                    }
                    Section("Contact Info") {
                        TextField("Email Address", text: $newEmail)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                        TextField("Phone Number", text: $newPhone)
                            .keyboardType(.phonePad)
                    }
                    Section("Branch Info") {
                        TextField("Branch Name", text: $newBranch)
                    }
                }
                .navigationTitle("Add Officer")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(action: {
                            showingAddSheet = false
                        }) {
                            Image(systemName: "xmark")
                                .fontWeight(.semibold)
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(action: {
                            viewModel.addOfficer(
                                firstName: newFirstName,
                                lastName: newLastName,
                                email: newEmail,
                                phone: newPhone,
                                branch: newBranch
                            )
                            // Reset state
                            newFirstName = ""
                            newLastName = ""
                            newEmail = ""
                            newPhone = ""
                            showingAddSheet = false
                        }) {
                            Image(systemName: "checkmark")
                                .fontWeight(.bold)
                        }
                        .disabled(newFirstName.isEmpty || newLastName.isEmpty || newEmail.isEmpty)
                    }
                }
            }
        }
    }
    
    // MARK: - Helpers
    
    private func initials(for name: String) -> String {
        let components = name.split(separator: " ")
        if components.count >= 2 {
            let first = components[0].first.map(String.init) ?? ""
            let last = components[1].first.map(String.init) ?? ""
            return (first + last).uppercased()
        } else if let first = name.first {
            return String(first).uppercased()
        }
        return "??"
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        OfficerView(viewModel: ManagerViewModel.preview())
    }
}
