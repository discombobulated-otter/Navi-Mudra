//  AdminAuditLogView.swift
//  lms-admin
//
//  Searchable, filterable audit log for the System Administrator.
//  Filters: search text, entity type, actor role, and date range.
//

import SwiftUI

// MARK: - Admin Audit Log View

struct AdminAuditLogView: View {
    @State var viewModel: AdminViewModel

    @State private var searchText: String        = ""
    @State private var selectedEntityType: AuditEntityType? = nil
    @State private var selectedRole: AuditActorRole?        = nil
    @State private var selectedDate: AuditDateFilter        = .allTime
    @State private var showFilterSheet: Bool                = false

    // MARK: Computed filtered logs

    var filteredLogs: [AdminAuditEntry] {
        var logs = viewModel.auditLogs

        if !searchText.isEmpty {
            logs = logs.filter {
                $0.actorName.localizedCaseInsensitiveContains(searchText)  ||
                $0.action.localizedCaseInsensitiveContains(searchText)     ||
                $0.entityRef.localizedCaseInsensitiveContains(searchText)  ||
                ($0.details?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
        if let et = selectedEntityType {
            logs = logs.filter { $0.entityType == et }
        }
        if let r = selectedRole {
            logs = logs.filter { $0.actorRole == r }
        }
        if let startDate = selectedDate.startDate() {
            logs = logs.filter { $0.timestamp >= startDate }
        }
        return logs.sorted { $0.timestamp > $1.timestamp }
    }

    var activeFilterCount: Int {
        (selectedEntityType != nil ? 1 : 0) +
        (selectedRole != nil ? 1 : 0) +
        (selectedDate != .allTime ? 1 : 0)
    }

    // MARK: Body

    var body: some View {
        ZStack {
            AppTheme.Colors.background.ignoresSafeArea()

            VStack(spacing: 0) {
                // Search + Filter button
                HStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                        TextField("Search logs…", text: $searchText)
                            .autocorrectionDisabled()
                            .autocapitalization(.none)
                    }
                    .padding(12)
                    .background(AppTheme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .black.opacity(0.04), radius: 6)

                    Button(action: { showFilterSheet = true }) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: "line.3.horizontal.decrease.circle.fill")
                                .font(.title2)
                                .foregroundStyle(
                                    activeFilterCount > 0
                                        ? AppTheme.Colors.primary
                                        : AppTheme.Colors.textSecondary
                                )
                            if activeFilterCount > 0 {
                                ZStack {
                                    Circle()
                                        .fill(AppTheme.Colors.danger)
                                        .frame(width: 16, height: 16)
                                    Text("\(activeFilterCount)")
                                        .font(.system(size: 9, weight: .black))
                                        .foregroundStyle(.white)
                                }
                                .offset(x: 6, y: -6)
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 8)

                // Active filter chips
                if activeFilterCount > 0 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            if let et = selectedEntityType {
                                filterChip(label: et.rawValue, color: et.color) {
                                    selectedEntityType = nil
                                }
                            }
                            if let r = selectedRole {
                                filterChip(label: r.rawValue, color: r.color) {
                                    selectedRole = nil
                                }
                            }
                            if selectedDate != .allTime {
                                filterChip(label: selectedDate.rawValue, color: AppTheme.Colors.primary) {
                                    selectedDate = .allTime
                                }
                            }
                            Button(action: clearFilters) {
                                Text("Clear All")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundStyle(AppTheme.Colors.danger)
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, 8)
                    }
                }

                // Log count + summary
                HStack {
                    Text("\(filteredLogs.count) of \(viewModel.auditLogs.count) logs")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 6)

                // Log entries
                ScrollView {
                    LazyVStack(spacing: 10) {
                        if filteredLogs.isEmpty {
                            ContentUnavailableView(
                                "No Logs Found",
                                systemImage: "doc.text.magnifyingglass",
                                description: Text("Try adjusting your search or filters.")
                            )
                            .padding(.top, 60)
                        } else {
                            ForEach(filteredLogs) { entry in
                                AuditLogRow(entry: entry)
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 30)
                }
            }
        }
        .navigationTitle("Audit Logs")
        .toolbarTitleDisplayMode(.inlineLarge)
        .sheet(isPresented: $showFilterSheet) {
            AuditFilterSheet(
                selectedEntityType: $selectedEntityType,
                selectedRole:       $selectedRole,
                selectedDate:       $selectedDate
            )
        }
    }

    // MARK: Helpers

    private func filterChip(label: String, color: Color, onRemove: @escaping () -> Void) -> some View {
        HStack(spacing: 5) {
            Text(label)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(color)
            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(color)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color.opacity(0.12))
        .clipShape(Capsule())
    }

    private func clearFilters() {
        selectedEntityType = nil
        selectedRole       = nil
        selectedDate       = .allTime
    }
}

// MARK: - Audit Log Row

struct AuditLogRow: View {
    let entry: AdminAuditEntry
    @State private var isExpanded: Bool = false

    var body: some View {
        Button(action: {
            withAnimation(.spring(duration: 0.3)) { isExpanded.toggle() }
        }) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    // Entity icon
                    ZStack {
                        Circle()
                            .fill(entry.entityType.color.opacity(0.12))
                            .frame(width: 42, height: 42)
                        Image(systemName: entry.entityType.icon)
                            .font(.system(size: 16))
                            .foregroundStyle(entry.entityType.color)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(entry.action)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                            .lineLimit(1)

                        HStack(spacing: 6) {
                            Text(entry.actorName)
                                .font(.caption)
                                .foregroundStyle(AppTheme.Colors.textSecondary)

                            // Role badge
                            Text(entry.actorRole.rawValue)
                                .font(.caption2)
                                .fontWeight(.bold)
                                .foregroundStyle(entry.actorRole.color)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(entry.actorRole.color.opacity(0.12))
                                .clipShape(Capsule())
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text(relativeTime(entry.timestamp))
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }

                // Expanded detail
                if isExpanded {
                    Divider()

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Image(systemName: entry.entityType.icon)
                                .font(.caption2)
                                .foregroundStyle(entry.entityType.color)
                            Text(entry.entityRef)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(AppTheme.Colors.textPrimary)
                        }

                        if let detail = entry.details {
                            Text(detail)
                                .font(.caption)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Text(fullDateTime(entry.timestamp))
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            .padding(14)
            .background(AppTheme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
            .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
        }
        .buttonStyle(.plain)
    }

    private func relativeTime(_ date: Date) -> String {
        let s = Date().timeIntervalSince(date)
        if s < 3600   { return "\(Int(s / 60))m ago" }
        if s < 86400  { return "\(Int(s / 3600))h ago" }
        return "\(Int(s / 86400))d ago"
    }

    private func fullDateTime(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f.string(from: date)
    }
}

// MARK: - Audit Filter Sheet

struct AuditFilterSheet: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var selectedEntityType: AuditEntityType?
    @Binding var selectedRole: AuditActorRole?
    @Binding var selectedDate: AuditDateFilter

    var body: some View {
        NavigationStack {
            Form {
                // Entity Type
                Section(header: Label("Entity Type", systemImage: "square.grid.2x2")) {
                    filterRow(label: "All Types", isSelected: selectedEntityType == nil) {
                        selectedEntityType = nil
                    }
                    ForEach(AuditEntityType.allCases, id: \.self) { type in
                        entityTypeRow(type: type)
                    }
                }

                // Actor Role
                Section(header: Label("Actor Role", systemImage: "person.badge.shield.checkmark")) {
                    filterRow(label: "All Roles", isSelected: selectedRole == nil) {
                        selectedRole = nil
                    }
                    ForEach(AuditActorRole.allCases, id: \.self) { role in
                        roleRow(role: role)
                    }
                }

                // Date Range
                Section(header: Label("Date Range", systemImage: "calendar")) {
                    ForEach(AuditDateFilter.allCases, id: \.self) { filter in
                        filterRow(label: filter.rawValue, isSelected: selectedDate == filter) {
                            selectedDate = filter
                        }
                    }
                }

                // Clear All
                Section {
                    Button(action: {
                        selectedEntityType = nil
                        selectedRole       = nil
                        selectedDate       = .allTime
                    }) {
                        HStack {
                            Spacer()
                            Text("Clear All Filters")
                                .foregroundStyle(AppTheme.Colors.danger)
                                .fontWeight(.medium)
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Filter Logs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                        .foregroundStyle(AppTheme.Colors.primary)
                }
            }
        }
        .presentationDetents([.large])
    }

    // MARK: Row Builders

    private func filterRow(label: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(label)
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(AppTheme.Colors.primary)
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func entityTypeRow(type: AuditEntityType) -> some View {
        Button(action: { selectedEntityType = type }) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(type.color.opacity(0.12))
                        .frame(width: 30, height: 30)
                    Image(systemName: type.icon)
                        .font(.caption)
                        .foregroundStyle(type.color)
                }
                Text(type.rawValue)
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                Spacer()
                if selectedEntityType == type {
                    Image(systemName: "checkmark")
                        .foregroundStyle(AppTheme.Colors.primary)
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func roleRow(role: AuditActorRole) -> some View {
        Button(action: { selectedRole = role }) {
            HStack {
                Text(role.rawValue)
                    .foregroundStyle(role.color)
                    .fontWeight(.medium)
                Spacer()
                if selectedRole == role {
                    Image(systemName: "checkmark")
                        .foregroundStyle(AppTheme.Colors.primary)
                        .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        AdminAuditLogView(viewModel: AdminViewModel.preview())
    }
}
