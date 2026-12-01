import SwiftUI

struct TimelineView: View {
    @Environment(AppStore.self) private var store
    @State private var selectedFilter: TimelineQuickFilter = .all
    @State private var showNewCase = false
    @State private var showQuickEmergency = false
    @State private var isSelecting = false
    @State private var selectedIDs: Set<UUID> = []
    @State private var batchExportURL: URL?
    @State private var showBatchShare = false
    @State private var showBatchDeleteConfirm = false

    enum TimelineQuickFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case starred = "Starred"
        case emergency = "Emergency"
        case complications = "Complications"
        case pendingPathology = "Pending Pathology"

        var id: String { rawValue }
    }

    private var filteredCases: [SurgicalCaseDTO] {
        switch selectedFilter {
        case .all:
            return store.cases
        case .starred:
            return store.cases.filter(\.isStarred)
        case .emergency:
            return store.cases.filter { $0.urgency == .emergency }
        case .complications:
            return store.cases.filter(\.hasComplicationFlag)
        case .pendingPathology:
            return store.cases.filter { CaseMetrics.isPendingPathology($0) }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if !store.cases.isEmpty {
                    filterStrip
                }

                Group {
                    if store.cases.isEmpty {
                        EmptyStateView(
                            title: "No cases yet",
                            message: "Your operative timeline will appear here as you log cases.",
                            systemImage: "timeline.selection",
                            actionTitle: "Log First Case"
                        ) {
                            showNewCase = true
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if filteredCases.isEmpty {
                        EmptyStateView(
                            title: "No matching cases",
                            message: "Try switching the filter above.",
                            systemImage: "line.3.horizontal.decrease.circle"
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        List {
                            ForEach(grouped, id: \.key) { group in
                                Section {
                                    ForEach(Array(group.cases.enumerated()), id: \.element.id) { index, item in
                                        if isSelecting {
                                            Button {
                                                toggleSelection(item.id)
                                            } label: {
                                                HStack(spacing: 8) {
                                                    Image(systemName: selectedIDs.contains(item.id) ? "checkmark.circle.fill" : "circle")
                                                        .font(.title3)
                                                        .foregroundStyle(selectedIDs.contains(item.id) ? OperomeTheme.accent : .secondary)
                                                        .padding(.leading, OperomeTheme.screenPadding)
                                                    TimelineRow(
                                                        item: item,
                                                        isFirst: index == 0,
                                                        isLast: index == group.cases.count - 1
                                                    )
                                                }
                                            }
                                            .buttonStyle(.plain)
                                            .listRowBackground(Color.clear)
                                            .listRowSeparator(.hidden)
                                            .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 16))
                                        } else {
                                            ZStack {
                                                NavigationLink(value: item.id) {
                                                    EmptyView()
                                                }
                                                .opacity(0)

                                                TimelineRow(
                                                    item: item,
                                                    isFirst: index == 0,
                                                    isLast: index == group.cases.count - 1
                                                )
                                            }
                                            .listRowBackground(Color.clear)
                                            .listRowSeparator(.hidden)
                                            .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                                Button {
                                                    Task {
                                                        var updated = item
                                                        updated.isStarred.toggle()
                                                        _ = await store.save(updated)
                                                    }
                                                } label: {
                                                    Label(item.isStarred ? "Unstar" : "Star", systemImage: item.isStarred ? "star.slash" : "star.fill")
                                                }
                                                .tint(.yellow)
                                            }
                                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                                Button(role: .destructive) {
                                                    Task { await store.delete(id: item.id) }
                                                } label: {
                                                    Label("Delete", systemImage: "trash")
                                                }
                                                Button {
                                                    Task { await store.duplicate(item) }
                                                } label: {
                                                    Label("Duplicate", systemImage: "plus.square.on.square")
                                                }
                                                .tint(OperomeTheme.secondaryAccent)
                                            }
                                        }
                                    }
                                } header: {
                                    Text(group.key)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                }
                            }
                        }
                        .listStyle(.plain)
                        .safeAreaPadding(.bottom, isSelecting ? 72 : 16)
                        .operomeScrollSurface()
                        .refreshable { await store.refresh() }
                    }
                }
            }
            .operomeNavigationChrome()
            .navigationTitle("Timeline")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                if !filteredCases.isEmpty {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(isSelecting ? "Done" : "Select") {
                            withAnimation {
                                isSelecting.toggle()
                                if !isSelecting { selectedIDs.removeAll() }
                            }
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showNewCase = true
                            Haptics.light()
                        } label: {
                            Label("New Case", systemImage: "plus.circle")
                        }

                        Button {
                            showQuickEmergency = true
                            Haptics.light()
                        } label: {
                            Label("Quick Emergency", systemImage: "bolt.fill")
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.body.weight(.semibold))
                    }
                    .accessibilityLabel("Add new case")
                }
            }
            .safeAreaInset(edge: .bottom) {
                if isSelecting && !selectedIDs.isEmpty {
                    batchActionBar
                }
            }
            .navigationDestination(for: UUID.self) { id in
                CaseDetailView(caseID: id)
            }
            .sheet(isPresented: $showNewCase) {
                CaseEditorView()
            }
            .sheet(isPresented: $showQuickEmergency) {
                CaseEditorView(preset: .emergency)
            }
            .sheet(isPresented: $showBatchShare) {
                if let batchExportURL {
                    ShareSheet(items: [batchExportURL])
                }
            }
            .confirmationDialog("Move \(selectedIDs.count) cases to Recently Deleted?", isPresented: $showBatchDeleteConfirm, titleVisibility: .visible) {
                Button("Delete \(selectedIDs.count) Cases", role: .destructive) {
                    Task { await deleteSelected() }
                }
                Button("Cancel", role: .cancel) {}
            }
        }
        .operomeScreenBackground()
    }

    private var batchActionBar: some View {
        HStack(spacing: 16) {
            Text("\(selectedIDs.count) selected")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)

            Spacer()

            Button {
                Task { await starSelected() }
            } label: {
                Label("Star", systemImage: "star.fill")
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.bordered)

            Button {
                Task { await exportSelected() }
            } label: {
                Label("Export", systemImage: "square.and.arrow.up")
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.bordered)

            Button(role: .destructive) {
                showBatchDeleteConfirm = true
            } label: {
                Label("Delete", systemImage: "trash")
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.bordered)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    private func toggleSelection(_ id: UUID) {
        if selectedIDs.contains(id) {
            selectedIDs.remove(id)
        } else {
            selectedIDs.insert(id)
        }
        Haptics.light()
    }

    private func starSelected() async {
        let targets = store.cases.filter { selectedIDs.contains($0.id) }
        for var item in targets {
            item.isStarred = true
            _ = await store.save(item)
        }
        store.showToast("Starred \(targets.count) cases")
        isSelecting = false
        selectedIDs.removeAll()
    }

    private func exportSelected() async {
        let targets = store.cases.filter { selectedIDs.contains($0.id) }
        guard !targets.isEmpty else { return }
        if let url = try? await ExportService.exportPDF(
            cases: targets,
            residentName: store.preferences.pdfSubtitle,
            includeLearning: true,
            includeOutcomes: true,
            redactPatientIDs: true
        ) {
            batchExportURL = url
            showBatchShare = true
        }
    }

    private func deleteSelected() async {
        let ids = Array(selectedIDs)
        for id in ids {
            await store.delete(id: id)
        }
        isSelecting = false
        selectedIDs.removeAll()
    }

    private var filterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(TimelineQuickFilter.allCases) { filter in
                    Button {
                        selectedFilter = filter
                        Haptics.light()
                    } label: {
                        Text(filter.rawValue)
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(
                                selectedFilter == filter
                                    ? OperomeTheme.accent.opacity(0.18)
                                    : Color.secondary.opacity(0.10),
                                in: Capsule()
                            )
                            .foregroundStyle(selectedFilter == filter ? OperomeTheme.accent : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, OperomeTheme.screenPadding)
            .padding(.vertical, 8)
        }
    }

    private var grouped: [(key: String, cases: [SurgicalCaseDTO])] {
        let formatter = DateFormatting.monthYear
        let dict = Dictionary(grouping: filteredCases) { formatter.string(from: $0.date) }
        return dict.keys
            .sorted { lhs, rhs in
                guard let l = dict[lhs]?.first?.date, let r = dict[rhs]?.first?.date else { return lhs > rhs }
                return l > r
            }
            .map { key in
                (key, (dict[key] ?? []).sorted { $0.date > $1.date })
            }
    }
}

struct TimelineRow: View {
    let item: SurgicalCaseDTO
    var isFirst: Bool
    var isLast: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(spacing: 0) {
                Rectangle()
                    .fill(item.specialty.tint.opacity(isFirst ? 0 : 0.30))
                    .frame(width: 2)
                Circle()
                    .fill(item.specialty.tint)
                    .frame(width: 10, height: 10)
                    .padding(.vertical, 4)
                Rectangle()
                    .fill(item.specialty.tint.opacity(isLast ? 0 : 0.30))
                    .frame(width: 2)
            }
            .frame(width: 10)

            GlassCard(padding: 12) {
                CaseRowView(item: item, showLeadingAccentBar: false)
            }
        }
    }
}
