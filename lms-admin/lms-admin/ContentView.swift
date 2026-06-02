//
//  ContentView.swift
//  lms-admin
//

import SwiftUI

// MARK: - Content View
// The root view of the app. Shows the Manager HomeScreen with preview data.

struct ContentView: View {
    var dataStore: BankDataStore
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Profile Header Card
                    if let session = dataStore.currentSession {
                        VStack(spacing: 16) {
                            HStack(spacing: 16) {
                                Image(systemName: "person.badge.key.fill")
                                    .font(.system(size: 40))
                                    .foregroundStyle(.white)
                                    .padding(12)
                                    .background(AppTheme.Colors.primary)
                                    .clipShape(Circle())
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(session.employee.fullName)
                                        .font(AppTheme.Font.title3)
                                        .fontWeight(.bold)
                                        .foregroundStyle(AppTheme.Colors.textPrimary)
                                    
                                    HStack(spacing: 6) {
                                        Text(session.employee.role.rawValue.uppercased())
                                            .font(AppTheme.Font.caption2)
                                            .fontWeight(.bold)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(AppTheme.Colors.primaryLight)
                                            .foregroundStyle(AppTheme.Colors.primary)
                                            .clipShape(Capsule())
                                        
                                        Text("Code: \(session.employee.employeeCode)")
                                            .font(AppTheme.Font.footnote)
                                            .foregroundStyle(AppTheme.Colors.textSecondary)
                                    }
                                }
                                
                                Spacer()
                            }
                            
                            Divider()
                            
                            VStack(spacing: 10) {
                                InfoRow(icon: "envelope.fill", label: "Email", value: session.employee.email)
                                InfoRow(icon: "phone.fill", label: "Phone", value: session.employee.phoneNumber)
                                InfoRow(icon: "building.columns.fill", label: "Branch", value: session.employee.branchName)
                                InfoRow(icon: "map.fill", label: "Region", value: session.employee.region)
                            }
                        }
                        .cardStyle()
                        .shadow(color: Color.black.opacity(0.04), radius: 10, x: 0, y: 5)
                    }
                    
                    // Quick Analytics Section
                    VStack(alignment: .leading, spacing: 12) {
                        SectionLabel(text: "Console Overview")
                            .padding(.horizontal, 4)
                        
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                            AnalyticsBlock(
                                icon: "doc.text.magnifyingglass",
                                title: "KYC Pending",
                                value: "0 Application",
                                color: AppTheme.Colors.warning,
                                lightColor: AppTheme.Colors.warningLight
                            )
                            
                            AnalyticsBlock(
                                icon: "checkmark.shield.fill",
                                title: "Risk Assessments",
                                value: "0 Calculated",
                                color: AppTheme.Colors.success,
                                lightColor: AppTheme.Colors.successLight
                            )
                            
                            AnalyticsBlock(
                                icon: "clock.badge.checkmark",
                                title: "Pending Tasks",
                                value: "0 Assigned",
                                color: AppTheme.Colors.primary,
                                lightColor: AppTheme.Colors.primaryLight
                            )
                            
                            AnalyticsBlock(
                                icon: "arrow.triangle.2.circlepath.doc.on.clipboard",
                                title: "Audit Log Count",
                                value: "0 Logs",
                                color: AppTheme.Colors.textSecondary,
                                lightColor: Color(hex: "F2F2F2")
                            )
                        }
                    }
                    
                    Spacer()
                }
                .padding()
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle("Admin Console")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: performSignOut) {
                        HStack(spacing: 4) {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                        }
                        .foregroundStyle(AppTheme.Colors.danger)
                    }
                }
            }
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

// MARK: - Info Row
struct InfoRow: View {
    let icon: String
    let label: String
    let value: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .frame(width: 20)
            
            Text(label)
                .font(AppTheme.Font.subhead)
                .foregroundStyle(AppTheme.Colors.textSecondary)
            
            Spacer()
            
            Text(value)
                .font(AppTheme.Font.subhead)
                .fontWeight(.medium)
                .foregroundStyle(AppTheme.Colors.textPrimary)
        }
    }
}

// MARK: - Analytics Block
struct AnalyticsBlock: View {
    let icon: String
    let title: String
    let value: String
    let color: Color
    let lightColor: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(color)
                .padding(10)
                .background(lightColor)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(AppTheme.Font.caption)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                
                Text(value)
                    .font(AppTheme.Font.callout)
                    .fontWeight(.bold)
                    .foregroundStyle(AppTheme.Colors.textPrimary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    ContentView(dataStore: BankDataStore())
}
