import SwiftUI

// MARK: - Officer View
// Displays a list of all officers reporting to the current manager.
// Shows officer details and performance metrics.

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
    

    
    var body: some View {
        VStack(spacing: 0) {
            

            // MARK: - Officers List
            ScrollView {
                VStack(spacing: 16) {
                    

                    // Officer Cards
                    // Officer Cards
                    ForEach(viewModel.officersUnderManager) { officer in
                        NavigationLink(destination: OfficerLoansView(viewModel: viewModel, officer: officer)) {
                            officerCard(for: officer)
                        }
                        .buttonStyle(.plain)
                    }
                    
                }
                .padding(18)
            }
        }
        .background(
            Color(red: 0.95, green: 0.93, blue: 0.99)
                .ignoresSafeArea()
        )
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
        .sheet(isPresented: $showingAddSheet) {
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
                        Button("Cancel") {
                            showingAddSheet = false
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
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
                        }
                        .disabled(newFirstName.isEmpty || newLastName.isEmpty || newEmail.isEmpty)
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
    }
    

    
    // MARK: - Officer Card
    
    private func officerCard(for officer: BankEmployee) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            
            // Top Section: Avatar, Name, Employee Code
            HStack(spacing: 14) {
                // Purple Avatar Circle
                ZStack {
                    Circle()
                        .fill(Color(red: 0.48, green: 0.18, blue: 0.95))
                        .frame(width: 50, height: 50)
                    
                    Text(initials(for: officer.fullName))
                        .font(.headline)
                        .foregroundStyle(.white)
                }
                
                // Name and details
                VStack(alignment: .leading, spacing: 4) {
                    Text(officer.fullName)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    
                    HStack(spacing: 6) {
                        Image(systemName: "briefcase.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                        Text(officer.employeeCode)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                
                Spacer()
                
                // Branch Badge
                Text(officer.branchName)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.15))
                    )
                
                Image(systemName: "chevron.right")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 8)
            }
            
            Divider()
            
            // Middle Section: Contact Info
            HStack(spacing: 20) {
                contactLabel(icon: "envelope.fill", text: officer.email)
                contactLabel(icon: "phone.fill", text: officer.phoneNumber)
            }
            
            // Bottom Section: Performance Metrics Grid
            HStack(spacing: 12) {
                metricBox(
                    title: "Applications",
                    value: "\(officer.handledApplications)",
                    icon: "doc.text.fill",
                    color: Color(red: 0.48, green: 0.18, blue: 0.95)
                )
                
                metricBox(
                    title: "Approval Rate",
                    value: String(format: "%.0f%%", officer.approvalRate),
                    icon: "checkmark.seal.fill",
                    color: Color(red: 0.18, green: 0.75, blue: 0.35)
                )
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 10, y: 3)
        )
    }
    
    // MARK: - Helpers
    
    private func contactLabel(icon: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
            
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
    
    private func metricBox(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundStyle(color)
                
                Text(title)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            
            Text(value)
                .font(.subheadline)
                .fontWeight(.bold)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(uiColor: .systemGray6))
        )
    }
    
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
