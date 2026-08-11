import SwiftUI

struct SearchView: View {
    @Environment(AppStore.self) private var store
    @State private var viewModel = SearchViewModel()
    @State private var showFilters = false
    @FocusState private var searchFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchHeader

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
                        List(viewModel.results) { item in
                            NavigationLink(value: item.id) {
                                CaseRowView(item: item)
                            }
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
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
            .onAppear {
                viewModel.runImmediately(using: store)
            }
        }
        .operomeScreenBackground()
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
