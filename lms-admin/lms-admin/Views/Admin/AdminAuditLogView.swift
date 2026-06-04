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

            ScrollView {
                VStack(spacing: 18) {

                    // ── Search + Filter button ──────────────────────────────
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                        TextField("Search logs…", text: $searchText)
                            .font(AppTheme.Font.body)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .onChange(of: searchText) { _, newValue in
                                searchTask?.cancel()
                                searchTask = Task {
                                    try? await Task.sleep(for: .milliseconds(500))
                                    guard !Task.isCancelled else { return }
                                    filters.search = newValue
                                    await viewModel.loadAuditLogs(filters: filters)
                                }
                            }
                        
                        if !searchText.isEmpty {
                            Button { searchText = "" } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(AppTheme.Colors.textSecondary)
                            }
                        }
                        
                        Button { showFilterSheet = true } label: {
                            ZStack(alignment: .topTrailing) {
                                Image(systemName: "slider.horizontal.3")
                                    .foregroundStyle(AppTheme.Colors.primary)
                                if activeFilterCount > 0 {
                                    Circle()
                                        .fill(AppTheme.Colors.danger)
                                        .frame(width: 8, height: 8)
                                        .offset(x: 4, y: -4)
                                }
                            }
                        }
                    }
                    .padding()
                    .background(AppTheme.Colors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 50))
                    .shadow(color: Color.black.opacity(0.01), radius: 4, x: 0, y: 2)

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
                            .padding(.horizontal, 2)
                        }
                        .padding(.top, -6)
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
                    .padding(.horizontal, 2)
                    .padding(.top, -6)

                    // ── Log entries ─────────────────────────────────────────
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
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 30)
            }
            .refreshable {
                await viewModel.loadAuditLogs(filters: filters)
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
                            .foregroundStyle(.black)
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
                await MainActor.run {
                    self.exportedFileURL = fileURL
                    self.isExporting = false
                }
            } catch {
                await MainActor.run {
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
            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {

                        // SECTION 1: Entity Type
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .center) {
                                Text("Entity Type")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(AppTheme.Colors.textPrimary)

                                Spacer()

                                if filters.entityType != nil {
                                    Button(action: {
                                        filters.entityType = nil
                                    }) {
                                        Text("Clear")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.red)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            // Active entity chip
                            if let et = filters.entityType {
                                activeChip(label: et.displayName) {
                                    filters.entityType = nil
                                }
                            }

                            let columns = [
                                GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12)
                            ]
                            LazyVGrid(columns: columns, spacing: 12) {
                                ForEach(AuditEntityType.allCases, id: \.self) { type in
                                    auditFilterChip(
                                        label: type.displayName,
                                        isSelected: filters.entityType == type
                                    ) {
                                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                            if filters.entityType == type {
                                                filters.entityType = nil
                                            } else {
                                                filters.entityType = type
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Divider()

                        // SECTION 2: Actor Role
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .center) {
                                Text("Actor Role")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(AppTheme.Colors.textPrimary)

                                Spacer()

                                if filters.actorRole != nil {
                                    Button(action: {
                                        filters.actorRole = nil
                                    }) {
                                        Text("Clear")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.red)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            // Active role chip
                            if let r = filters.actorRole {
                                activeChip(label: r.displayName) {
                                    filters.actorRole = nil
                                }
                            }

                            let columns = [
                                GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12)
                            ]
                            LazyVGrid(columns: columns, spacing: 12) {
                                ForEach(AuditActorRole.allCases, id: \.self) { role in
                                    auditFilterChip(
                                        label: role.displayName,
                                        isSelected: filters.actorRole == role
                                    ) {
                                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                            if filters.actorRole == role {
                                                filters.actorRole = nil
                                            } else {
                                                filters.actorRole = role
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Divider()

                        // SECTION 3: Action Type
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .center) {
                                Text("Action")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(AppTheme.Colors.textPrimary)

                                Spacer()

                                if filters.action != nil && filters.action != .all {
                                    Button(action: {
                                        filters.action = nil
                                    }) {
                                        Text("Clear")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.red)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            // Active action chip
                            if let a = filters.action, a != .all {
                                activeChip(label: a.displayName) {
                                    filters.action = nil
                                }
                            }

                            let columns = [
                                GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12)
                            ]
                            LazyVGrid(columns: columns, spacing: 12) {
                                ForEach(AuditActionFilter.allCases.filter { $0 != .all }, id: \.self) { action in
                                    auditFilterChip(
                                        label: action.displayName,
                                        isSelected: filters.action == action
                                    ) {
                                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                            if filters.action == action {
                                                filters.action = nil
                                            } else {
                                                filters.action = action
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Divider()

                        // SECTION 4: Date Range
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .center) {
                                Text("Date Range")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(AppTheme.Colors.textPrimary)

                                Spacer()

                                if filters.dateFilter != .allTime {
                                    Button(action: {
                                        filters.dateFilter = .allTime
                                    }) {
                                        Text("Clear")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.red)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            // Active date chip
                            if filters.dateFilter != .allTime {
                                activeChip(label: filters.dateFilter.rawValue) {
                                    filters.dateFilter = .allTime
                                }
                            }

                            let columns = [
                                GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12)
                            ]
                            LazyVGrid(columns: columns, spacing: 12) {
                                ForEach(AuditDateFilter.allCases, id: \.self) { dateFilter in
                                    auditFilterChip(
                                        label: dateFilter.rawValue,
                                        isSelected: filters.dateFilter == dateFilter
                                    ) {
                                        withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                            filters.dateFilter = dateFilter
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                }

                // BOTTOM BUTTONS
                VStack(spacing: 0) {
                    HStack(spacing: 12) {
                        Button(action: {
                            withAnimation {
                                filters = AdminViewModel.AuditFilters()
                            }
                        }) {
                            Text("Clear All")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(AppTheme.Colors.primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(
                                    AppTheme.Colors.primary.opacity(0.08)
                                )
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)

                        Button(action: {
                            onApply()
                            dismiss()
                        }) {
                            Text("Apply Filters")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(AppTheme.Colors.primary)
                                .clipShape(Capsule())
                                .shadow(
                                    color: AppTheme.Colors.primary.opacity(0.18),
                                    radius: 8,
                                    x: 0,
                                    y: 4
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle("Filter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            .padding(8)
                            .background(Color.black.opacity(0.04))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        onApply()
                        dismiss()
                    } label: {
                        Image(systemName: "checkmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(8)
                            .background(AppTheme.Colors.primary)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .presentationDetents([.large])
    }

    // MARK: - Chip Helpers

    private func activeChip(label: String, onRemove: @escaping () -> Void) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(AppTheme.Colors.primary)

            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .black))
                    .foregroundStyle(AppTheme.Colors.primary.opacity(0.6))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(AppTheme.Colors.primary.opacity(0.08))
        .clipShape(Capsule())
        .padding(.top, -2)
        .padding(.bottom, 2)
    }

    private func auditFilterChip(label: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(label)
                    .font(.system(size: 13, weight: isSelected ? .bold : .semibold))
                    .foregroundStyle(isSelected ? .white : AppTheme.Colors.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .padding(.horizontal, 10)
            .background(
                Group {
                    if isSelected {
                        AppTheme.Colors.primary
                    } else {
                        AppTheme.Colors.surface
                    }
                }
            )
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(
                        isSelected ? AppTheme.Colors.primary : Color.black.opacity(0.03),
                        lineWidth: 1
                    )
            )
            .shadow(
                color: Color.black.opacity(isSelected ? 0.08 : 0.015),
                radius: 3,
                x: 0,
                y: 1.5
            )
            .animation(.none, value: isSelected)
        }
        .buttonStyle(.plain)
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
