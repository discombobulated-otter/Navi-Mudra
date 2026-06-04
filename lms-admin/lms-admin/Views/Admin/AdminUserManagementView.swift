//
//  AdminUserManagementView.swift
//  lms-admin
//
//  Admin user management: add, view, suspend, and deactivate
//  managers, loan officers, and borrowers.
//

import SwiftUI

// MARK: - Segment Enum

enum UserSegment: String, CaseIterable {
    case managers  = "Managers"
    case officers  = "Officers"
    case borrowers = "Borrowers"
    case branches  = "Branches"

    var role: AdminUserRole? {
        switch self {
        case .managers:  return .manager
        case .officers:  return .officer
        case .borrowers: return .borrower
        case .branches:  return nil
        }
    }

    var addLabel: String {
        switch self {
        case .managers:  return "Add Manager"
        case .officers:  return "Add Officer"
        case .borrowers: return "Add Borrower"
        case .branches:  return "Add Branch"
        }
    }
}

// MARK: - Admin User Management View

struct AdminUserManagementView: View {
    @State var viewModel: AdminViewModel

    @State private var segment: UserSegment = .managers
    @State private var searchText: String   = ""
    @State private var showAddUser: Bool    = false

    var filteredUsers: [AdminUser] {
        guard let role = segment.role else { return [] }
        let base = viewModel.users.filter { $0.role == role }
        guard !searchText.isEmpty else { return base }
        return base.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.email.localizedCaseInsensitiveContains(searchText)
        }
    }

    var filteredBranches: [AdminBranch] {
        guard segment == .branches else { return [] }
        guard !searchText.isEmpty else { return viewModel.branches }
        return viewModel.branches.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.ifscCode.localizedCaseInsensitiveContains(searchText) ||
            ($0.city?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            AppTheme.Colors.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 18) {
                    // Search Bar
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            .accessibilityHidden(true)
                        TextField(
                            segment == .branches
                                ? "Search branch name or IFSC…"
                                : "Search by name or email…",
                            text: $searchText
                        )
                        .font(AppTheme.Font.body)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        
                        if !searchText.isEmpty {
                            Button { searchText = "" } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(AppTheme.Colors.textSecondary)
                            }
                            .accessibilityLabel("Clear search")
                        }
                    }
                    .padding()
                    .background(AppTheme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 50))
                    .shadow(color: Color.black.opacity(0.01), radius: 4, x: 0, y: 2)

                    // Segment Picker
                    Picker("Segment", selection: $segment) {
                        ForEach(UserSegment.allCases, id: \.self) { s in
                            Text(s.rawValue).tag(s)
                        }
                    }
                    .pickerStyle(.segmented)

                    if segment == .branches {
                        // ── Branch count label
                        HStack {
                            Text("\(filteredBranches.count) branches")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        .padding(.horizontal, 2)
                        .padding(.bottom, -8)

                        // ── Branch list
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
                    } else {
                        // ── User count label
                        HStack {
                            Text("\(filteredUsers.count) \(segment.rawValue.lowercased())")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        .padding(.horizontal, 2)
                        .padding(.bottom, -8)

                        // ── User list
                        LazyVStack(spacing: 10) {
                            if filteredUsers.isEmpty {
                                if viewModel.isLoadingUsers {
                                    ProgressView()
                                        .padding(.top, 60)
                                } else {
                                    ContentUnavailableView(
                                        "No \(segment.rawValue) Found",
                                        systemImage: "person.slash",
                                        description: Text("Try adjusting your search.")
                                    )
                                    .padding(.top, 60)
                                }
                            } else {
                                ForEach(filteredUsers) { user in
                                    NavigationLink(destination: AdminUserDetailView(user: user, viewModel: viewModel)) {
                                        AdminUserRowCard(user: user) { newStatus in
                                            Task {
                                                await viewModel.updateUserStatus(id: user.id, status: newStatus)
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 100) // Space for FAB
            }

            // FAB Add Button
            Button(action: { showAddUser = true }) {
                HStack(spacing: 8) {
                    Image(systemName: "plus")
                        .fontWeight(.bold)
                        .accessibilityHidden(true)
                    Text(segment.addLabel)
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
        .navigationTitle("Users")
        .toolbarTitleDisplayMode(.inlineLarge)
        .task {
            guard !viewModel.hasLoadedUserManagement else { return }
            await viewModel.loadEmployees()
            await viewModel.loadBranches()
            viewModel.hasLoadedUserManagement = true
        }
        .refreshable {
            await viewModel.loadEmployees()
            await viewModel.loadBranches()
        }
        .sheet(isPresented: $showAddUser) {
            if segment == .borrowers {
                AdminAddBorrowerSheet(isPresented: $showAddUser, viewModel: viewModel)
            } else if segment == .branches {
                AddBranchSheet(viewModel: viewModel, isPresented: $showAddUser)
            } else {
                AdminAddUserSheet(segment: segment, viewModel: viewModel, isPresented: $showAddUser)
            }
        }
        .overlay(alignment: .bottom) {
            if viewModel.showToast {
                AdminToastView(message: viewModel.toastMessage)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .padding(.bottom, 90)
                    .animation(.spring(duration: 0.3), value: viewModel.showToast)
            }
        }
    }
}

// MARK: - User Row Card

struct AdminUserRowCard: View {
    let user: AdminUser
    let onStatusChange: (AdminUserStatus) -> Void

    var body: some View {
        HStack(spacing: 14) {
            // Avatar
            ZStack {
                Circle()
                    .fill(user.role.color.opacity(0.14))
                    .frame(width: 48, height: 48)
                Text(user.name.prefix(1))
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundStyle(user.role.color)
            }

            // Details
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(user.name)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                    if let code = user.employeeCode {
                        Text(code)
                            .font(.caption2)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                    }
                }
                Text(user.email)
                    .font(.caption)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                Text(user.branch)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            Spacer()

            // Status badge
            HStack(spacing: 4) {
                Circle()
                    .fill(user.status.color)
                    .frame(width: 6, height: 6)
                Text(user.status.rawValue)
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundStyle(user.status.color)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(user.status.color.opacity(0.12))
            .clipShape(Capsule())
        }
        .padding(14)
        .background(AppTheme.Colors.surface)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 3)
        .contextMenu {
            if user.status != .active {
                Button { onStatusChange(.active) } label: {
                    Label("Reactivate", systemImage: "checkmark.circle")
                }
            }
            if user.status != .suspended {
                Button { onStatusChange(.suspended) } label: {
                    Label("Suspend", systemImage: "pause.circle")
                }
            }
            if user.status != .deactivated {
                Button(role: .destructive) { onStatusChange(.deactivated) } label: {
                    Label("Deactivate", systemImage: "xmark.circle")
                }
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            if user.status != .deactivated {
                Button(role: .destructive) { onStatusChange(.deactivated) } label: {
                    Label("Deactivate", systemImage: "xmark.circle")
                }
            }
            if user.status == .active {
                Button { onStatusChange(.suspended) } label: {
                    Label("Suspend", systemImage: "pause.circle")
                }
                .tint(AppTheme.Colors.warning)
            } else if user.status == .suspended {
                Button { onStatusChange(.active) } label: {
                    Label("Reactivate", systemImage: "checkmark.circle")
                }
                .tint(AppTheme.Colors.success)
            }
        }
    }
}

// MARK: - Add User Sheet

struct AdminAddUserSheet: View {
    let segment: UserSegment
    @State var viewModel: AdminViewModel
    @Binding var isPresented: Bool

    @State private var name: String         = ""
    @State private var email: String        = ""
    @State private var branch: String       = ""
    @State private var selectedBranchIndex: Int = 0
    @State private var selectedRole: AdminUserRole = .officer
    @State private var isSubmitting: Bool   = false

    private var isEmployee: Bool { segment != .borrowers }

    private var isFormValid: Bool {
        let trimName  = name.trimmingCharacters(in: .whitespaces)
        let trimEmail = email.trimmingCharacters(in: .whitespaces)
        let trimBranch = branch.trimmingCharacters(in: .whitespaces)
        let isBranchValid = isEmployee ? (viewModel.branches.isEmpty ? !trimBranch.isEmpty : true) : true
        return !trimName.isEmpty
            && !trimEmail.isEmpty
            && trimEmail.contains("@")
            && isBranchValid
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Personal Information")) {
                    TextField("Full Name", text: $name)
                        .autocorrectionDisabled()
                    TextField("Email Address", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                if isEmployee {
                    Section(header: Text("Work Details")) {
                        if viewModel.branches.isEmpty {
                            TextField("Branch Name", text: $branch)
                                .autocorrectionDisabled()
                        } else {
                            Picker("Select Branch", selection: $selectedBranchIndex) {
                                ForEach(0..<viewModel.branches.count, id: \.self) { idx in
                                    let b = viewModel.branches[idx]
                                    Text("\(b.name) (\(b.ifscCode))").tag(idx)
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Role")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            Picker("Role", selection: $selectedRole) {
                                Text("Branch Manager").tag(AdminUserRole.manager)
                                Text("Loan Officer").tag(AdminUserRole.officer)
                            }
                            .pickerStyle(.segmented)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(isEmployee ? "Add Employee" : "Add Borrower")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: { isPresented = false }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            .padding(8)
                            .background(Color.black.opacity(0.04))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: submit) {
                        if isSubmitting {
                            ProgressView()
                        } else {
                            Image(systemName: "checkmark")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(8)
                                .background(isFormValid ? AppTheme.Colors.primary : AppTheme.Colors.primary.opacity(0.4))
                                .clipShape(Circle())
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Submit")
                    .disabled(!isFormValid || isSubmitting)
                }
            }
        }
    }

    private func submit() {
        isSubmitting = true
        print("i am click ")
        Task {
            let finalBranch: String
            let finalIfsc: String
            if viewModel.branches.isEmpty {
                finalBranch = branch
                finalIfsc = ""
            } else {
                let selected = viewModel.branches[selectedBranchIndex]
                finalBranch = selected.name
                finalIfsc = selected.ifscCode
            }
            await viewModel.addEmployee(name: name, email: email, role: selectedRole, branch: finalBranch, ifscCode: finalIfsc)
            isSubmitting = false
            isPresented = false
        }
        print("task done")
    }
}

// MARK: - Toast View (shared across admin tabs)

struct AdminToastView: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.subheadline)
            .fontWeight(.medium)
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(AppTheme.Colors.success)
            .clipShape(Capsule())
            .shadow(color: AppTheme.Colors.success.opacity(0.35), radius: 12, y: 4)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        AdminUserManagementView(viewModel: AdminViewModel.preview())
    }
}

// MARK: - User Detail View

struct AdminUserDetailView: View {
    let user: AdminUser
    @State var viewModel: AdminViewModel

    // Local copy so status badge updates reactively after action
    @State private var currentUser: AdminUser

    init(user: AdminUser, viewModel: AdminViewModel) {
        self.user = user
        self._viewModel = State(wrappedValue: viewModel)
        self._currentUser = State(wrappedValue: user)
    }

    @State private var showDeleteConfirmation = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            // Avatar + Name header
            Section {
                HStack(spacing: 18) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [currentUser.role.color.opacity(0.7), currentUser.role.color],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 70, height: 70)
                        Text(currentUser.name.prefix(1))
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text(currentUser.name)
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                        HStack(spacing: 6) {
                            Image(systemName: currentUser.status.icon)
                                .font(.caption)
                                .foregroundStyle(currentUser.status.color)
                                .accessibilityHidden(true)
                            Text(currentUser.status.rawValue)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(currentUser.status.color)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(currentUser.status.color.opacity(0.1))
                        .clipShape(Capsule())
                    }
                }
                .padding(.vertical, 8)
            }

            // Account Details
            Section(header: Label("Account Details", systemImage: "person.text.rectangle")) {
                LabeledContent("Role") {
                    HStack(spacing: 6) {
                        Image(systemName: currentUser.role.icon)
                            .font(.caption)
                            .accessibilityHidden(true)
                        Text(currentUser.role.rawValue)
                    }
                    .foregroundStyle(currentUser.role.color)
                    .fontWeight(.semibold)
                    .font(.subheadline)
                }
                LabeledContent("Email") {
                    Text(currentUser.email)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .font(.subheadline)
                }
                if let code = currentUser.employeeCode {
                    LabeledContent("Employee Code") {
                        Text(code)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                    }
                }
                LabeledContent("Branch") {
                    Text(currentUser.branch)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .font(.subheadline)
                }
                LabeledContent("Joined") {
                    Text(currentUser.joinedDate, style: .date)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .font(.subheadline)
                }
            }
            // ── Danger Zone (for deactivated accounts, but NOT borrowers)
            if currentUser.status == .deactivated && !currentUser.isBorrower {
                Section {
                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        Label("Permanently Delete Account", systemImage: "person.crop.circle.badge.xmark.fill")
                            .foregroundStyle(Color.red)
                    }
                } footer: {
                    Text("Deletes all personal data while retaining financial loan records as required by law. This cannot be undone.")
                        .font(.caption)
                }
            }
        }
        .navigationTitle(currentUser.name)
        .toolbarTitleDisplayMode(.inlineLarge)
//        .background(AppTheme.Colors.background.ignoresSafeArea())
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if currentUser.status != .active {
                        Button {
                            updateStatus(.active)
                        } label: {
                            Label("Reactivate", systemImage: "checkmark.circle")
                        }
                    }
                    if currentUser.status != .suspended {
                        Button {
                            updateStatus(.suspended)
                        } label: {
                            Label("Suspend", systemImage: "pause.circle")
                        }
                    }
                    if currentUser.status != .deactivated {
                        Button(role: .destructive) {
                            updateStatus(.deactivated)
                        } label: {
                            Label("Deactivate", systemImage: "xmark.circle")
                        }
                    }
                    if !currentUser.isBorrower {
                        Divider()
                        Button(role: .destructive) {
                            showDeleteConfirmation = true
                        } label: {
                            Label("Delete Account Permanently", systemImage: "trash.fill")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.title3)
                        .foregroundStyle(.black)
                        .accessibilityHidden(true)
                }
            }
        }
        .overlay(alignment: .bottom) {
            if viewModel.showToast {
                AdminToastView(message: viewModel.toastMessage)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .padding(.bottom, 24)
                    .animation(.spring(duration: 0.3), value: viewModel.showToast)
            }
        }
        .alert("Permanently Delete Account?", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                Task {
                    await viewModel.deleteUser(id: currentUser.id)
                    dismiss()
                }
            }
        } message: {
            Text("This will permanently erase \(currentUser.name)'s personal data. Financial and loan records will be retained for regulatory compliance. This action cannot be undone.")
        }
    }

    private func updateStatus(_ status: AdminUserStatus) {
        Task {
            await viewModel.updateUserStatus(id: currentUser.id, status: status)
            withAnimation { currentUser.status = status }
        }
    }
}
