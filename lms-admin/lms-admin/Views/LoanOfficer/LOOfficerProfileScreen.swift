import SwiftUI

// MARK: - LO Officer Profile Screen
// Shows officer info, settings links, and logout, identical in styling to Manager Profile.

struct LOOfficerProfileScreen: View {
    let officer: BankEmployee
    @Environment(BankDataStore.self) private var dataStore
    @Environment(\.dismiss) private var dismiss
    @State private var showLogoutAlert = false

    var body: some View {
        List {
            Section {
                HStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(Color(red: 0.48, green: 0.18, blue: 0.95))
                            .frame(width: 60, height: 60)
                        
                        Text(String(officer.fullName.prefix(1)))
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundStyle(.white)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(officer.fullName)
                            .font(.headline)
                        Text("Loan Officer")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 8)
            }
            
            Section("Contact Information") {
                profileDetailRow(icon: "envelope.fill", label: "Email", value: officer.email)
            }
            
            Section("Branch Details") {
                profileDetailRow(icon: "building.2.fill", label: "Branch", value: officer.branchName)
                profileDetailRow(icon: "mappin.and.ellipse", label: "Region", value: officer.region)
                profileDetailRow(icon: "number.circle.fill", label: "Employee Code", value: officer.employeeCode)
            }
            
            Section {
                Button(action: {
                    showLogoutAlert = true
                }) {
                    HStack {
                        Spacer()
                        HStack(spacing: 8) {
                            Text("Log Out")
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                        }
                        .foregroundStyle(.red)
                        .fontWeight(.medium)
                        Spacer()
                    }
                }
            }
        }
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Logout", isPresented: $showLogoutAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Logout", role: .destructive) {
                performSignOut()
            }
        } message: {
            Text("Are you sure you want to logout of your workspace?")
        }
    }

    private func profileDetailRow(icon: String, label: String, value: String) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
                .frame(width: 24)
            Text(label)
                .foregroundStyle(.primary)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
        }
    }

    private func performSignOut() {
        withAnimation(.easeInOut(duration: 0.4)) {
            dataStore.endSession()
        }
        let token = TokenManager.shared.accessToken
        TokenManager.shared.clearTokens()
        
        if let token = token, !token.hasPrefix("dummy-") {
            Task {
                do {
                    let _: NetworkService.EmptyData = try await NetworkService.shared.request(
                        path: "auth/logout",
                        method: "POST",
                        requiresAuth: true
                    )
                } catch {
                    print("Backend logout failed: \(error)")
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        LOOfficerProfileScreen(officer: BankEmployee(
            userId: UUID(),
            employeeCode: "LO-001",
            firstName: "Neha", lastName: "Sharma",
            email: "neha.sharma@bank.com",
            phoneNumber: "+91 98765 43210",
            branchName: "Mumbai HQ",
            branchId: "BR001",
            region: "West",
            role: .officer
        ))
        .environment(BankDataStore())
    }
}
