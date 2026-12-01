import SwiftUI

struct SearchView: View {
    @Environment(AppStore.self) private var store
    @State private var viewModel = SearchViewModel()
    @State private var showFilters = false
    @State private var isParsingSmartSearch = false
    @FocusState private var searchFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchHeader
                if viewModel.hasActiveFilters {
                    activeFilterChips
                }

                Group {
                    if viewModel.results.isEmpty && viewModel.text.isEmpty && !viewModel.hasActiveFilters {
                        suggestionState
                    } else if viewModel.results.isEmpty {
                        EmptyStateView(
                            title: "No matches",
                            message: "Try a different keyword or relax your filters.",
                            systemImage: "magnifyingglass"
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        List {
                            Section {
                                ForEach(viewModel.results) { item in
                                    NavigationLink(value: item.id) {
                                        CaseRowView(item: item)
                                    }
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                                }
                            } header: {
                                Text("\(viewModel.results.count) \(viewModel.results.count == 1 ? "matching case" : "matching cases")")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .listStyle(.plain)
                        .operomeScrollSurface()
                    }
                }
            }
            .operomeNavigationChrome()
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showFilters) {
                FilterSheet(viewModel: viewModel) {
                    viewModel.runImmediately(using: store)
                }
            }
            .navigationDestination(for: UUID.self) { id in
                CaseDetailView(caseID: id)
            }
            .onChange(of: viewModel.text) { _, _ in
                viewModel.run(using: store)
            }
            .onChange(of: viewModel.dateFrom) { _, _ in viewModel.runImmediately(using: store) }
            .onChange(of: viewModel.dateTo) { _, _ in viewModel.runImmediately(using: store) }
            .onChange(of: viewModel.hospital) { _, _ in viewModel.runImmediately(using: store) }
            .onChange(of: viewModel.procedure) { _, _ in viewModel.runImmediately(using: store) }
            .onChange(of: viewModel.consultant) { _, _ in viewModel.runImmediately(using: store) }
            .onChange(of: viewModel.specialty) { _, _ in viewModel.runImmediately(using: store) }
            .onChange(of: viewModel.role) { _, _ in viewModel.runImmediately(using: store) }
            .onChange(of: viewModel.urgency) { _, _ in viewModel.runImmediately(using: store) }
            .onChange(of: viewModel.hasComplications) { _, _ in viewModel.runImmediately(using: store) }
            .onChange(of: viewModel.starredOnly) { _, _ in viewModel.runImmediately(using: store) }
            .onChange(of: viewModel.pendingPathologyOnly) { _, _ in viewModel.runImmediately(using: store) }
            .onChange(of: viewModel.pendingFollowUpOnly) { _, _ in viewModel.runImmediately(using: store) }
            .onChange(of: viewModel.whoGrade) { _, _ in viewModel.runImmediately(using: store) }
            .onChange(of: viewModel.equipment) { _, _ in viewModel.runImmediately(using: store) }
            .onAppear {
                viewModel.runImmediately(using: store)
            }
        }
        .operomeScreenBackground()
    }

    private func runSmartSearch() async {
        let input = viewModel.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return }
        isParsingSmartSearch = true
        defer { isParsingSmartSearch = false }

        do {
            let parsed = try await OperomeAIAnalyzer.shared.parseSearchQuery(input)
            viewModel.clearFilters()
            viewModel.text = parsed.text
            viewModel.hospital = parsed.hospital ?? ""
            viewModel.consultant = parsed.consultant ?? ""
            viewModel.specialty = parsed.specialty
            viewModel.role = parsed.role
            viewModel.urgency = parsed.urgency
            viewModel.hasComplications = parsed.hasComplications
            viewModel.runImmediately(using: store)
            searchFocused = false
            Haptics.success()
        } catch {
            // Fall back to standard keyword search if AI parsing fails
            viewModel.runImmediately(using: store)
        }
    }

    private var searchHeader: some View {
        HStack(spacing: 10) {
            OperomeSearchBar(
                text: $viewModel.text,
                prompt: "Diagnosis, procedure, consultant…"
            ) {
                viewModel.runImmediately(using: store)
                searchFocused = false
            }
            .focused($searchFocused)

            Button {
                Task { await runSmartSearch() }
            } label: {
                Group {
                    if isParsingSmartSearch {
                        ProgressView()
                    } else {
                        Image(systemName: "sparkles")
                            .font(.title3)
                            .foregroundStyle(OperomeTheme.accent)
                    }
                }
                .frame(width: 44, height: 44)
                .background(.ultraThinMaterial, in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(isParsingSmartSearch || viewModel.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityLabel("Smart AI Filter")

            Button {
                showFilters = true
            } label: {
                Image(systemName: viewModel.hasActiveFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                    .font(.title3)
                    .foregroundStyle(viewModel.hasActiveFilters ? OperomeTheme.accent : .secondary)
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Filters")
        }
        .padding(.horizontal, OperomeTheme.screenPadding)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    private var activeFilterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if let specialty = viewModel.specialty {
                    filterChip(specialty.rawValue) { viewModel.specialty = nil }
                }
                if let role = viewModel.role {
                    filterChip(role.rawValue) { viewModel.role = nil }
                }
                if let urgency = viewModel.urgency {
                    filterChip(urgency.rawValue) { viewModel.urgency = nil }
                }
                if let hasComplications = viewModel.hasComplications {
                    filterChip(hasComplications ? "Complications: Yes" : "Complications: No") { viewModel.hasComplications = nil }
                }
                if viewModel.starredOnly {
                    filterChip("Starred") { viewModel.starredOnly = false }
                }
                if viewModel.pendingPathologyOnly {
                    filterChip("Pending Pathology") { viewModel.pendingPathologyOnly = false }
                }
                if viewModel.pendingFollowUpOnly {
                    filterChip("Follow-Up Due") { viewModel.pendingFollowUpOnly = false }
                }
                if let whoGrade = viewModel.whoGrade {
                    filterChip("WHO \(whoGrade.rawValue)") { viewModel.whoGrade = nil }
                }
                if let equipment = viewModel.equipment {
                    filterChip(equipment.rawValue) { viewModel.equipment = nil }
                }
                if !viewModel.consultant.isEmpty {
                    filterChip("Dr: \(viewModel.consultant)") { viewModel.consultant = "" }
                }
                if !viewModel.hospital.isEmpty {
                    filterChip(viewModel.hospital) { viewModel.hospital = "" }
                }
                if viewModel.dateFrom != nil || viewModel.dateTo != nil {
                    filterChip("Date Range") {
                        viewModel.dateFrom = nil
                        viewModel.dateTo = nil
                    }
                }
                Button("Clear All") {
                    viewModel.clearFilters()
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(OperomeTheme.danger)
            }
            .padding(.horizontal, OperomeTheme.screenPadding)
            .padding(.bottom, 8)
        }
    }

    private func filterChip(_ title: String, onRemove: @escaping () -> Void) -> some View {
        Button(action: onRemove) {
            HStack(spacing: 4) {
                Text(title)
                Image(systemName: "xmark")
                    .font(.caption2.weight(.bold))
            }
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(OperomeTheme.accent.opacity(0.15), in: Capsule())
            .foregroundStyle(OperomeTheme.accent)
        }
        .buttonStyle(.plain)
    }

    private var suggestionState: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                GlassCard {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeader(title: "Search Your Logbook", subtitle: "Type above or tap a recent procedure", systemImage: "magnifyingglass")
                        Text("Search diagnosis, procedure, consultant, hospital, case number, initials, and learning notes. Use the filter button for dates, role, and complications.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                if !store.recentProcedures.isEmpty {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Recent Procedures")
                            FlowLayout {
                                ForEach(store.recentProcedures, id: \.self) { name in
                                    Button(name) {
                                        viewModel.procedure = name
                                        viewModel.text = name
                                        viewModel.runImmediately(using: store)
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, OperomeTheme.screenPadding)
            .padding(.bottom, 16)
        }
        .operomeScrollSurface()
    }
}

struct FilterSheet: View {
    @Bindable var viewModel: SearchViewModel
    @Environment(\.dismiss) private var dismiss
    var onApply: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Date Range") {
                    DatePicker("From", selection: Binding(
                        get: { viewModel.dateFrom ?? .now },
                        set: { viewModel.dateFrom = $0 }
                    ), displayedComponents: .date)
                    Toggle("Enable From", isOn: Binding(
                        get: { viewModel.dateFrom != nil },
                        set: { viewModel.dateFrom = $0 ? (viewModel.dateFrom ?? .now) : nil }
                    ))
                    DatePicker("To", selection: Binding(
                        get: { viewModel.dateTo ?? .now },
                        set: { viewModel.dateTo = $0 }
                    ), displayedComponents: .date)
                    Toggle("Enable To", isOn: Binding(
                        get: { viewModel.dateTo != nil },
                        set: { viewModel.dateTo = $0 ? (viewModel.dateTo ?? .now) : nil }
                    ))
                }

                Section("Filters") {
                    TextField("Hospital", text: $viewModel.hospital)
                    TextField("Procedure", text: $viewModel.procedure)
                    TextField("Consultant", text: $viewModel.consultant)
                    Picker("Category", selection: $viewModel.specialty) {
                        Text("Any").tag(Specialty?.none)
                        ForEach(Specialty.allCases) { Text($0.rawValue).tag(Optional($0)) }
                    }
                    Picker("Role", selection: $viewModel.role) {
                        Text("Any").tag(SurgicalRole?.none)
                        ForEach(SurgicalRole.allCases) { Text($0.rawValue).tag(Optional($0)) }
                    }
                    Picker("Urgency", selection: $viewModel.urgency) {
                        Text("Any").tag(CaseUrgency?.none)
                        ForEach(CaseUrgency.allCases) { Text($0.rawValue).tag(Optional($0)) }
                    }
                    Picker("Complications", selection: $viewModel.hasComplications) {
                        Text("Any").tag(Bool?.none)
                        Text("Yes").tag(Optional(true))
                        Text("No").tag(Optional(false))
                    }
                    Picker("WHO Grade", selection: $viewModel.whoGrade) {
                        Text("Any").tag(WHOGrade?.none)
                        ForEach(WHOGrade.allCases) { Text($0.rawValue).tag(Optional($0)) }
                    }
                    Picker("Equipment", selection: $viewModel.equipment) {
                        Text("Any").tag(EquipmentFilter?.none)
                        ForEach(EquipmentFilter.allCases) { Text($0.rawValue).tag(Optional($0)) }
                    }
                }

                Section("Status") {
                    Toggle("Starred only", isOn: $viewModel.starredOnly)
                    Toggle("Pending pathology", isOn: $viewModel.pendingPathologyOnly)
                    Toggle("Follow-up due (30+ days)", isOn: $viewModel.pendingFollowUpOnly)
                }
            }
            .navigationTitle("Filters")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Reset") { viewModel.clearFilters() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        onApply()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
