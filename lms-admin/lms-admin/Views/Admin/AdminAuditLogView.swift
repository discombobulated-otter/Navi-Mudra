//  AdminAuditLogView.swift
//  lms-admin
//
//  Searchable, filterable, paginated audit log for the System Administrator.
//  Filters: search text, entity type, actor role, action type, and date range.
//  Data is fetched live from GET /admin/audit-logs.
//

import SwiftUI

// MARK: - Admin Audit Log View

struct AdminAuditLogView: View {
    @State var viewModel: AdminViewModel

    // Filter state
    @State private var filters        = AdminViewModel.AuditFilters()
    @State private var searchText     = ""
    @State private var showFilterSheet = false

    // Debounce search so we don't fire on every keystroke
    @State private var searchTask: Task<Void, Never>?

    // Export state
    @State private var showExportOptions = false
    @State private var isExporting = false
    @State private var exportedFileURL: URL? = nil

    var activeFilterCount: Int {
        (filters.entityType != nil ? 1 : 0) +
        (filters.actorRole  != nil ? 1 : 0) +
        (filters.action != nil && filters.action != .all ? 1 : 0) +
        (filters.dateFilter != .allTime ? 1 : 0)
    }

    // MARK: Body

    var body: some View {
        ZStack {
            AppTheme.Colors.background.ignoresSafeArea()

            VStack(spacing: 0) {

                // ── Search + Filter button ──────────────────────────────
                HStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                        TextField("Search logs…", text: $searchText)
                            .autocorrectionDisabled()
                            .autocapitalization(.none)
                            .onChange(of: searchText) { _, newValue in
                                searchTask?.cancel()
                                searchTask = Task {
                                    try? await Task.sleep(for: .milliseconds(500))
                                    guard !Task.isCancelled else { return }
                                    filters.search = newValue
                                    await viewModel.loadAuditLogs(filters: filters)
                                }
                            }
                    }
                    .padding(12)
                    .background(AppTheme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .black.opacity(0.04), radius: 6)

                    HStack(spacing: 12) {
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
                                            .frame(width: 12, height: 12)
                                        Text("\(activeFilterCount)")
                                            .font(.system(size: 8, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                    .offset(x: 4, y: -4)
                                }
                            }
                        }
                    }

                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 8)

                // ── Active filter chips ─────────────────────────────────
                if activeFilterCount > 0 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            if let et = filters.entityType {
                                filterChip(label: et.displayName, color: et.color) {
                                    filters.entityType = nil
                                    reload()
                                }
                            }
                            if let r = filters.actorRole {
                                filterChip(label: r.displayName, color: r.color) {
                                    filters.actorRole = nil
                                    reload()
                                }
                            }
                            if let a = filters.action, a != .all {
                                filterChip(label: a.displayName, color: AppTheme.Colors.primary) {
                                    filters.action = nil
                                    reload()
                                }
                            }
                            if filters.dateFilter != .allTime {
                                filterChip(label: filters.dateFilter.rawValue, color: AppTheme.Colors.primary) {
                                    filters.dateFilter = .allTime
                                    reload()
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

                // ── Log count ───────────────────────────────────────────
                HStack {
                    if viewModel.isLoadingAuditLogs && viewModel.auditLogs.isEmpty {
                        ProgressView()
                            .scaleEffect(0.7)
                            .padding(.trailing, 4)
                    }
                    Text("\(viewModel.auditLogs.count) of \(viewModel.auditLogsTotal) logs")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 6)

                // ── Log entries ─────────────────────────────────────────
                ScrollView {
                    LazyVStack(spacing: 10) {
                        if viewModel.auditLogs.isEmpty && !viewModel.isLoadingAuditLogs {
                            ContentUnavailableView(
                                "No Logs Found",
                                systemImage: "doc.text.magnifyingglass",
                                description: Text("Try adjusting your search or filters.")
                            )
                            .padding(.top, 60)
                        } else {
                            ForEach(viewModel.auditLogs) { entry in
                                AuditLogRow(entry: entry)
                            }

                            // Load More
                            if viewModel.hasMoreAuditLogs {
                                Button {
                                    Task { await viewModel.loadMoreAuditLogs(filters: filters) }
                                } label: {
                                    HStack(spacing: 8) {
                                        if viewModel.isLoadingAuditLogs {
                                            ProgressView().scaleEffect(0.8)
                                        }
                                        Text(viewModel.isLoadingAuditLogs ? "Loading…" : "Load More")
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                    }
                                    .foregroundStyle(AppTheme.Colors.primary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(AppTheme.Colors.surface)
                                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.card))
                                    .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
                                }
                                .disabled(viewModel.isLoadingAuditLogs)
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 30)
                }
                .refreshable {
                    await viewModel.loadAuditLogs(filters: filters)
                }
            }
        }
        .navigationTitle("Audit Logs")
        .toolbarTitleDisplayMode(.inlineLarge)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: { showExportOptions = true }) {
                    if isExporting {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundStyle(AppTheme.Colors.primary)
                    }
                }
                .disabled(isExporting)
            }
        }
        .task {
            await viewModel.loadAuditLogs(filters: filters)
        }
        .sheet(isPresented: $showFilterSheet) {
            AuditFilterSheet(filters: $filters) {
                reload()
            }
        }
        .confirmationDialog(
            "Export Audit Logs",
            isPresented: $showExportOptions,
            titleVisibility: .visible
        ) {
            Button("First 50") { exportLogs(limit: 50) }
            Button("First 100") { exportLogs(limit: 100) }
            Button("First 500") { exportLogs(limit: 500) }
            Button("Max (5,000)") { exportLogs(limit: 5000) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Select how many records to export. Current filters will be applied.")
        }
        .sheet(item: Binding<URLWrapper?>(
            get: { exportedFileURL.map { URLWrapper(url: $0) } },
            set: { if $0 == nil { exportedFileURL = nil } }
        )) { wrapper in
            ShareSheet(activityItems: [wrapper.url])
                .presentationDetents([.medium, .large])
        }
    }
    
    // MARK: - Actions
    
    private func exportLogs(limit: Int) {
        guard !isExporting else { return }
        isExporting = true
        
        Task {
            do {
                let fileURL = try await viewModel.exportAuditLogsCSV(filters: filters, limit: limit)
                DispatchQueue.main.async {
                    self.exportedFileURL = fileURL
                    self.isExporting = false
                }
            } catch {
                DispatchQueue.main.async {
                    self.isExporting = false
                    print("Failed to export logs: \(error)")
                }
            }
        }
    }

    // MARK: Helpers

    private func reload() {
        Task { await viewModel.loadAuditLogs(filters: filters) }
    }

    private func clearFilters() {
        filters = AdminViewModel.AuditFilters()
        searchText = ""
        reload()
    }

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
                            .fill(entry.entityTypeEnum.color.opacity(0.12))
                            .frame(width: 42, height: 42)
                        Image(systemName: entry.entityTypeEnum.icon)
                            .font(.system(size: 16))
                            .foregroundStyle(entry.entityTypeEnum.color)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(entry.actionDisplayName)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                            .lineLimit(1)

                        HStack(spacing: 6) {
                            Text(entry.actorName)
                                .font(.caption)
                                .foregroundStyle(AppTheme.Colors.textSecondary)

                            // Role badge
                            Text(entry.actorRoleEnum.displayName)
                                .font(.caption2)
                                .fontWeight(.bold)
                                .foregroundStyle(entry.actorRoleEnum.color)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(entry.actorRoleEnum.color.opacity(0.12))
                                .clipShape(Capsule())
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text(relativeTime(entry.createdAt))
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
                        if let ref = entry.entityRef {
                            HStack(spacing: 6) {
                                Image(systemName: entry.entityTypeEnum.icon)
                                    .font(.caption2)
                                    .foregroundStyle(entry.entityTypeEnum.color)
                                Text(ref)
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(AppTheme.Colors.textPrimary)
                            }
                        }

                        if let detail = entry.details {
                            Text(detail)
                                .font(.caption)
                                .foregroundStyle(AppTheme.Colors.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        if let ip = entry.ipAddress {
                            Label(ip, systemImage: "network")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }

                        Text(fullDateTime(entry.createdAt))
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
        if s < 60     { return "Just now" }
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

    @Binding var filters: AdminViewModel.AuditFilters
    var onApply: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                // Entity Type
                Section(header: Label("Entity Type", systemImage: "square.grid.2x2")) {
                    filterRow(label: "All Types", isSelected: filters.entityType == nil) {
                        filters.entityType = nil
                    }
                    ForEach(AuditEntityType.allCases, id: \.self) { type in
                        entityTypeRow(type: type)
                    }
                }

                // Actor Role
                Section(header: Label("Actor Role", systemImage: "person.badge.shield.checkmark")) {
                    filterRow(label: "All Roles", isSelected: filters.actorRole == nil) {
                        filters.actorRole = nil
                    }
                    ForEach(AuditActorRole.allCases, id: \.self) { role in
                        roleRow(role: role)
                    }
                }

                // Action Type
                Section(header: Label("Action", systemImage: "bolt.circle")) {
                    filterRow(label: "All Actions", isSelected: filters.action == nil || filters.action == .all) {
                        filters.action = nil
                    }
                    ForEach(AuditActionFilter.allCases.filter { $0 != .all }, id: \.self) { action in
                        actionRow(action: action)
                    }
                }

                // Date Range
                Section(header: Label("Date Range", systemImage: "calendar")) {
                    ForEach(AuditDateFilter.allCases, id: \.self) { filter in
                        filterRow(label: filter.rawValue, isSelected: filters.dateFilter == filter) {
                            filters.dateFilter = filter
                        }
                    }
                }

                // Clear All
                Section {
                    Button(action: {
                        filters = AdminViewModel.AuditFilters()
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
                ToolbarItem(placement: .topBarLeading) {
                    Button("Reset") {
                        filters = AdminViewModel.AuditFilters()
                    }
                    .foregroundStyle(AppTheme.Colors.danger)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Apply") {
                        onApply()
                        dismiss()
                    }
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
        Button(action: { filters.entityType = type }) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(type.color.opacity(0.12))
                        .frame(width: 30, height: 30)
                    Image(systemName: type.icon)
                        .font(.caption)
                        .foregroundStyle(type.color)
                }
                Text(type.displayName)
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                Spacer()
                if filters.entityType == type {
                    Image(systemName: "checkmark")
                        .foregroundStyle(AppTheme.Colors.primary)
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func roleRow(role: AuditActorRole) -> some View {
        Button(action: { filters.actorRole = role }) {
            HStack {
                Text(role.displayName)
                    .foregroundStyle(role.color)
                    .fontWeight(.medium)
                Spacer()
                if filters.actorRole == role {
                    Image(systemName: "checkmark")
                        .foregroundStyle(AppTheme.Colors.primary)
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func actionRow(action: AuditActionFilter) -> some View {
        Button(action: { filters.action = action }) {
            HStack {
                Text(action.displayName)
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                Spacer()
                if filters.action == action {
                    Image(systemName: "checkmark")
                        .foregroundStyle(AppTheme.Colors.primary)
                        .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - Helpers for Export

struct URLWrapper: Identifiable {
    let id = UUID()
    let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    let applicationActivities: [UIActivity]? = nil

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: activityItems,
            applicationActivities: applicationActivities
        )
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Preview

#Preview {
    NavigationStack {
        AdminAuditLogView(viewModel: AdminViewModel.preview())
    }
}
