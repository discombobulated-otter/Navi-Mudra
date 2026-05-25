import SwiftUI

// MARK: - Officer View
// Displays a list of all officers reporting to the current manager.
// Shows team analytics and a compact list of officers.

struct OfficerView: View {
    @Environment(\.dismiss) private var dismiss
    
    // The shared view model with all employee data
    @State var viewModel: ManagerViewModel
    
    var isPresentedAsTab: Bool = false
    
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 24) {
                    
                    // MARK: - Team Analytics Overview
                    teamAnalyticsHeader
                    
                    // MARK: - Officers List
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Team Members")
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 4)
                        
                        LazyVStack(spacing: 12) {
                            ForEach(viewModel.officersUnderManager) { officer in
                                NavigationLink(destination: OfficerLoansView(viewModel: viewModel, officer: officer)) {
                                    officerRow(for: officer)
                                }
                                .buttonStyle(.plain)
                            }
                        }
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
    }
    
    // MARK: - Team Analytics Header
    
    private var teamAnalyticsHeader: some View {
        let officers = viewModel.officersUnderManager
        let allApps = officers.flatMap { viewModel.applications(forOfficer: $0.id) }
        let totalVolume = allApps.reduce(0) { $0 + $1.requestedAmount }
        
        return VStack(alignment: .leading, spacing: 16) {
            Text("Team Analytics")
                .font(.headline)
                .foregroundStyle(.primary)
            
            HStack(spacing: 12) {
                // Total Officers Metric
                metricCard(
                    title: "Active Officers",
                    value: "\(officers.count)",
                    icon: "person.2.fill",
                    color: Color(red: 0.48, green: 0.18, blue: 0.95)
                )
                
                // Total Apps Metric
                metricCard(
                    title: "Total Apps",
                    value: "\(allApps.count)",
                    icon: "doc.on.doc.fill",
                    color: Color(red: 0.18, green: 0.75, blue: 0.35)
                )
            }
            
            // Total Volume Metric
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Total Pipeline Volume")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    Text(ManagerViewModel.formatIndianAmount(totalVolume))
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(.primary)
                }
                Spacer()
                Image(systemName: "chart.bar.fill")
                    .font(.title)
                    .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.5))
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(uiColor: .systemBackground))
                    .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
            )
        }
    }
    
    // MARK: - Officer Row
    
    private func officerRow(for officer: BankEmployee) -> some View {
        let appsForOfficer = viewModel.applications(forOfficer: officer.id)
        let appsCount = appsForOfficer.count
        let totalVolume = appsForOfficer.reduce(0) { $0 + $1.requestedAmount }
        
        return HStack(spacing: 16) {
            // Avatar
            ZStack {
                Circle()
                    .fill(Color(red: 0.48, green: 0.18, blue: 0.95).opacity(0.15))
                    .frame(width: 48, height: 48)
                
                Text(initials(for: officer.fullName))
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.95))
            }
            
            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(officer.fullName)
                    .font(.headline)
                    .foregroundStyle(.primary)
                
                HStack(spacing: 8) {
                    Text("\(appsCount) Apps")
                        .font(.caption)
                        .fontWeight(.medium)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.1))
                        .foregroundStyle(.blue)
                        .cornerRadius(4)
                    
                    Text(ManagerViewModel.formatIndianAmount(totalVolume))
                        .font(.caption)
                        .fontWeight(.medium)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.1))
                        .foregroundStyle(.green)
                        .cornerRadius(4)
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(.tertiary)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.03), radius: 5, y: 1)
        )
    }
    
    // MARK: - Helpers
    
    private func metricCard(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(color)
                
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(.secondary)
            }
            
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(uiColor: .systemBackground))
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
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
