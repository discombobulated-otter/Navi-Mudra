//
//  AdminBranchManagementView.swift
//  lms-admin
//
//  Created on 2026-05-27.
//

import SwiftUI

struct AdminBranchManagementView: View {
    @State var viewModel: AdminViewModel
    @State private var showAddBranchSheet = false
    @State private var searchText = ""

    var filteredBranches: [AdminBranch] {
        if searchText.isEmpty {
            return viewModel.branches
        }
        return viewModel.branches.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.ifscCode.localizedCaseInsensitiveContains(searchText) ||
            ($0.city?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            AppTheme.Colors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                // Search Bar
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .accessibilityHidden(true)
                    TextField("Search branch name or IFSC…", text: $searchText)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
                .padding(12)
                .background(AppTheme.Colors.surface)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(color: .black.opacity(0.04), radius: 6)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)

                // List View
                ScrollView {
                    LazyVStack(spacing: 12) {
                        if filteredBranches.isEmpty {
                            if viewModel.isLoadingBranches {
                                ProgressView()
                                    .padding(.top, 60)
                            } else {
                                ContentUnavailableView(
                                    "No Branches Found",
                                    systemImage: "building.2.crop.left.fill",
                                    description: Text("Add branch codes to get started.")
                                )
                                .padding(.top, 60)
                            }
                        } else {
                            ForEach(filteredBranches) { branch in
                                BranchRowCard(branch: branch) {
                                    Task {
                                        await viewModel.deleteBranch(id: branch.id)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 100) // FAB space
                }
            }

            // Add Branch FAB
            Button(action: { showAddBranchSheet = true }) {
                HStack(spacing: 8) {
                    Image(systemName: "plus")
                        .fontWeight(.bold)
                        .accessibilityHidden(true)
                    Text("Add Branch")
                        .fontWeight(.semibold)
                }
                .font(.subheadline)
                .foregroundStyle(.white)
                .padding(.horizontal, 22)
                .padding(.vertical, 14)
                .background(AppTheme.Colors.primary)
                .clipShape(Capsule())
                .shadow(color: AppTheme.Colors.primary.opacity(0.4), radius: 12, y: 4)
            }
            .padding(.trailing, 20)
            .padding(.bottom, 28)
        }
        .navigationTitle("Branch Configuration")
        .toolbarTitleDisplayMode(.inlineLarge)
        .task {
            await viewModel.loadBranches()
        }
        .sheet(isPresented: $showAddBranchSheet) {
            AddBranchSheet(viewModel: viewModel, isPresented: $showAddBranchSheet)
        }
    }
}

// MARK: - Branch Row Card
struct BranchRowCard: View {
    let branch: AdminBranch
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(AppTheme.Colors.primary.opacity(0.12))
                    .frame(width: 46, height: 46)
                Image(systemName: "building.columns.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(AppTheme.Colors.primary)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(branch.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                HStack(spacing: 6) {
                    Text(branch.ifscCode)
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundStyle(AppTheme.Colors.success)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(AppTheme.Colors.success.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 4))

                    if let city = branch.city, !city.isEmpty {
                        Text("•")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(city)
                            .font(.caption)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                    }
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .padding(14)
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
        .contextMenu {
            Button(role: .destructive, action: onDelete) {
                Label("Delete Branch", systemImage: "trash")
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive, action: onDelete) {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}

// MARK: - Add Branch Sheet
struct AddBranchSheet: View {
    @State var viewModel: AdminViewModel
    @Binding var isPresented: Bool

    @State private var name: String = ""
    @State private var ifscCode: String = ""
    @State private var city: String = ""
    @State private var state: String = ""
    @State private var isSubmitting = false

    private var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        !ifscCode.trimmingCharacters(in: .whitespaces).isEmpty &&
        ifscCode.count >= 4
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Branch Information")) {
                    TextField("Branch Name", text: $name)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.words)
                    
                    TextField("IFSC Code", text: $ifscCode)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.characters)
                        .onChange(of: ifscCode) { _, newValue in
                            ifscCode = newValue.uppercased().filter { $0.isLetter || $0.isNumber }
                        }
                }

                Section(header: Text("Location Details (Optional)")) {
                    TextField("City", text: $city)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.words)
                    
                    TextField("State", text: $state)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.words)
                }

                Section {
                    Button(action: submit) {
                        HStack {
                            Spacer()
                            if isSubmitting {
                                ProgressView().tint(.white)
                            } else {
                                Text("Configure Branch")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.white)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(isFormValid ? AppTheme.Colors.primary : Color.gray.opacity(0.4))
                    .disabled(!isFormValid || isSubmitting)
                }
            }
            .navigationTitle("New Branch Code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: { isPresented = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            .symbolRenderingMode(.hierarchical)
                    }
                    .accessibilityLabel("Close")
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func submit() {
        isSubmitting = true
        Task {
            await viewModel.addBranch(
                name: name.trimmingCharacters(in: .whitespaces),
                ifscCode: ifscCode.trimmingCharacters(in: .whitespaces),
                city: city.trimmingCharacters(in: .whitespaces).isEmpty ? nil : city.trimmingCharacters(in: .whitespaces),
                state: state.trimmingCharacters(in: .whitespaces).isEmpty ? nil : state.trimmingCharacters(in: .whitespaces)
            )
            isSubmitting = false
            isPresented = false
        }
    }
}
