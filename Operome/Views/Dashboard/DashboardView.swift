import SwiftUI
import Charts

struct DashboardView: View {
    @Environment(AppStore.self) private var store
    @State private var showNewCase = false
    @State private var showQuickEmergency = false
    @State private var showHandoverImport = false
    @State private var showSettings = false
    @State private var appeared = false
    @State private var navigationPath = NavigationPath()
    @State private var dashboardRecap: String?
    @State private var isGeneratingRecap = false
    @State private var recapError: String?

    private let columns = [
        GridItem(.flexible(), spacing: OperomeTheme.gridSpacing),
        GridItem(.flexible(), spacing: OperomeTheme.gridSpacing)
    ]

    var body: some View {
        @Bindable var store = store
        NavigationStack(path: $navigationPath) {
            ScrollView {
                VStack(spacing: 14) {
                    heroHeader
                    if !store.cases.isEmpty {
                        aiRecapCard
                    }
                    if !store.pendingHandoverCases.isEmpty {
                        handoverQueueCard
                    }
                    if !store.pendingPathologyCases.isEmpty || !store.pendingFollowUpCases.isEmpty {
                        actionNeededSection
                    }
                    if !store.recentCases.isEmpty {
                        recentCasesSection
                    }
                    specialtyGrid
                    roleHoursRow
                    chartsSection
                }
                .padding(.horizontal, OperomeTheme.screenPadding)
                .padding(.top, 4)
                .padding(.bottom, 20)
            }
            .redacted(reason: store.isLoading ? .placeholder : [])
            .operomeScrollSurface()
            .operomeNavigationChrome()
            .navigationTitle("Operome")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showSettings = true
                        Haptics.light()
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.body.weight(.semibold))
                    }
                    .accessibilityLabel("Settings and More")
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
            .navigationDestination(for: DashboardFilter.self) { filter in
                FilteredCasesView(filter: filter)
            }
            .navigationDestination(for: UUID.self) { caseID in
                CaseDetailView(caseID: caseID)
            }
            .refreshable { await store.refresh() }
            .sheet(isPresented: $showNewCase) {
                CaseEditorView()
            }
            .sheet(isPresented: $showQuickEmergency) {
                CaseEditorView(preset: .emergency)
            }
            .sheet(isPresented: $showHandoverImport) {
                HandoverImportSheet()
            }
            .sheet(isPresented: $showSettings) {
                MoreView(showDoneButton: true)
            }
            .task {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) {
                    appeared = true
                }
            }
        }
        .operomeScreenBackground()
    }

    private var metrics: DashboardMetrics { store.dashboardMetrics }

    private var aiRecapCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("AI Operative Recap", systemImage: "sparkles")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(OperomeTheme.accent)
                    Spacer()
                    Button {
                        Task { await loadRecap() }
                    } label: {
                        Text(dashboardRecap == nil ? "Generate" : "Refresh")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .tint(OperomeTheme.accent)
                    .disabled(isGeneratingRecap)
                }

                if isGeneratingRecap {
                    ProgressView("Summarizing recent activity…")
                        .font(.caption)
                } else if let recapError {
                    Text(recapError)
                        .font(.caption)
                        .foregroundStyle(OperomeTheme.danger)
                } else if let dashboardRecap {
                    Text(dashboardRecap)
                        .font(.subheadline)
                } else {
                    Text("Tap Generate for a 2-sentence on-device summary of your recent cases and autonomy.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func loadRecap() async {
        isGeneratingRecap = true
        recapError = nil
        defer { isGeneratingRecap = false }
        do {
            dashboardRecap = try await OperomeAIAnalyzer.shared.generateDashboardRecap(
                cases: store.cases,
                dashboard: store.dashboardMetrics,
                statistics: store.statistics
            )
            Haptics.success()
        } catch {
            recapError = error.localizedDescription
        }
    }

    private var heroHeader: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 12) {
                    ProfileAvatarView(name: store.preferences.residentName, size: 48)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(store.preferences.displayName)
                            .font(OperomeTheme.heroTitle)
                        if !store.preferences.residencyYear.isEmpty {
                            Text(store.preferences.residencyYear)
                                .font(OperomeTheme.captionLabel)
                                .foregroundStyle(OperomeTheme.accent)
                        }
                    }
                    Spacer(minLength: 0)
                }

                Text("Operative experience, clearly tracked.")
                    .font(OperomeTheme.cardTitle)
                    .foregroundStyle(.secondary)

                if metrics.totalCases > 0 {
                    HStack(alignment: .bottom, spacing: 12) {
                        filterLink(.all) {
                            HStack(spacing: 4) {
                                Text("\(metrics.totalCases)")
                                    .font(OperomeTheme.metricNumberCompact)
                                    .monospacedDigit()
                                    .contentTransition(.numericText())
                                Text("cases · \(DateFormatting.hours(metrics.totalOperativeHours)) in OT")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer(minLength: 8)
                        let spark = Array(metrics.monthlyVolume.suffix(6))
                        if !spark.isEmpty {
                            Chart(spark) { point in
                                BarMark(
                                    x: .value("Month", point.label),
                                    y: .value("Cases", point.value)
                                )
                                .foregroundStyle(OperomeTheme.accent.opacity(0.65))
                                .cornerRadius(2)
                            }
                            .chartXAxis(.hidden)
                            .chartYAxis(.hidden)
                            .frame(width: 76, height: 28)
                            .accessibilityHidden(true)
                        }
                    }
                } else {
                    Text("0 cases · 0 h in OT")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 10) {
                    pillLink(.thisMonth, title: "This month", value: "\(metrics.casesThisMonth)")
                    pillLink(.thisYear, title: "This year", value: "\(metrics.casesThisYear)", tint: OperomeTheme.secondaryAccent)
                    pillLink(.independent, title: "Independent", value: "\(metrics.independentCases)", tint: .orange)
                }
            }
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 12)
    }

    private var summaryGrid: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            metricLink(.all, title: "Total OT Cases", value: "\(metrics.totalCases)", symbol: "list.clipboard", tint: OperomeTheme.accent)
            metricLink(.all, title: "Operative Hours", value: DateFormatting.hours(metrics.totalOperativeHours), symbol: "clock.fill", tint: OperomeTheme.secondaryAccent)
            metricLink(.scrubbed, title: "Scrubbed", value: "\(metrics.scrubbedCases)", symbol: "hands.sparkles", tint: .mint)
            metricLink(.assisted, title: "Assisted", value: "\(metrics.assistedCases)", symbol: "person.2.fill", tint: .indigo)
        }
    }

    private var specialtyGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "By Category", subtitle: "Tap a category to view cases", systemImage: "square.grid.3x3.fill")
            LazyVGrid(columns: columns, spacing: 12) {
                metricLink(.cranial, title: "Cranial", value: "\(metrics.cranialCases)", symbol: Specialty.cranial.symbol, tint: Specialty.cranial.tint)
                metricLink(.spine, title: "Spine", value: "\(metrics.spineCases)", symbol: Specialty.spine.symbol, tint: Specialty.spine.tint)
                metricLink(.pediatric, title: "Pediatric", value: "\(metrics.pediatricCases)", symbol: Specialty.pediatrics.symbol, tint: Specialty.pediatrics.tint)
                metricLink(.vascular, title: "Vascular", value: "\(metrics.vascularCases)", symbol: Specialty.vascular.symbol, tint: Specialty.vascular.tint)
                metricLink(.trauma, title: "Trauma", value: "\(metrics.traumaCases)", symbol: Specialty.trauma.symbol, tint: Specialty.trauma.tint)
                metricLink(.functional, title: "Functional", value: "\(metrics.functionalCases)", symbol: Specialty.functional.symbol, tint: Specialty.functional.tint)
                metricLink(.tumor, title: "Tumor", value: "\(metrics.tumorCases)", symbol: Specialty.neuroOncology.symbol, tint: Specialty.neuroOncology.tint)
                metricLink(.independent, title: "Independent", value: "\(metrics.independentCases)", symbol: "checkmark.seal.fill", tint: .orange)
            }
        }
    }

    private var roleHoursRow: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Exposure Snapshot", subtitle: "Tap a role to view cases", systemImage: "waveform.path.ecg")
                HStack {
                    roleLink(.scrubbed, title: "Scrubbed", value: "\(metrics.scrubbedCases)")
                    Spacer()
                    roleLink(.assisted, title: "Assisted", value: "\(metrics.assistedCases)")
                    Spacer()
                    roleLink(.independent, title: "Independent", value: "\(metrics.independentCases)")
                }
            }
        }
    }

    private var chartsSection: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 340), spacing: 14, alignment: .top)], spacing: 14) {
            GlassCard {
                VStack(alignment: .leading, spacing: 14) {
                    SectionHeader(title: "Monthly OT Volume", subtitle: "Scrub or tap a bar to inspect", systemImage: "chart.bar.fill")
                    MonthlyVolumeChart(points: metrics.monthlyVolume, onSelect: navigateToFilter)
                }
            }

            GlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Procedures by Category", subtitle: "Tap a slice or legend item", systemImage: "chart.pie.fill")
                    CategoryPieChart(data: metrics.categoryBreakdown, onSelect: navigateToFilter)
                }
            }

            GlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Procedures Over Years", subtitle: "Tap a point to inspect", systemImage: "chart.line.uptrend.xyaxis")
                    YearlyLineChart(points: metrics.yearlyVolume, onSelect: navigateToFilter)
                }
            }

            GlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Surgical Role Distribution", subtitle: "Tap a bar to view cases", systemImage: "person.3.sequence")
                    RoleDistributionChart(data: metrics.roleDistribution, onSelect: navigateToFilter)
                }
            }

            GlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Consultant-wise Cases", subtitle: "Tap a bar to view cases", systemImage: "stethoscope")
                    ConsultantBarChart(data: metrics.consultantCounts, onSelect: navigateToFilter)
                }
            }
        }
    }

    private func navigateToFilter(_ filter: DashboardFilter) {
        navigationPath.append(filter)
    }

    @ViewBuilder
    private func metricLink(
        _ filter: DashboardFilter,
        title: String,
        value: String,
        symbol: String,
        tint: Color
    ) -> some View {
        if isZeroCount(value) {
            MetricTile(title: title, value: value, symbol: symbol, tint: tint)
        } else {
            NavigationLink(value: filter) {
                MetricTile(title: title, value: value, symbol: symbol, tint: tint, isInteractive: true)
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func pillLink(
        _ filter: DashboardFilter,
        title: String,
        value: String,
        tint: Color = OperomeTheme.accent
    ) -> some View {
        if value == "0" {
            StatPill(title: title, value: value, tint: tint)
        } else {
            NavigationLink(value: filter) {
                StatPill(title: title, value: value, tint: tint)
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func roleLink(_ filter: DashboardFilter, title: String, value: String) -> some View {
        if value == "0" {
            labeledValue(title, value)
        } else {
            NavigationLink(value: filter) {
                labeledValue(title, value)
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func filterLink<F: View>(_ filter: DashboardFilter, @ViewBuilder label: () -> F) -> some View {
        NavigationLink(value: filter, label: label)
            .buttonStyle(.plain)
    }

    private func labeledValue(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(OperomeTheme.metricNumberCompact)
            Text(title).font(OperomeTheme.captionLabel).foregroundStyle(.secondary)
        }
    }

    private func isZeroCount(_ value: String) -> Bool {
        value == "0" || value == "0 h" || value == "0.0 h"
    }

    private var actionNeededSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Action Needed", subtitle: "Close the loop on post-op records", systemImage: "checklist")
            LazyVGrid(columns: columns, spacing: 12) {
                if !store.pendingPathologyCases.isEmpty {
                    metricLink(
                        .pendingPathology,
                        title: "Pending Pathology",
                        value: "\(store.pendingPathologyCases.count)",
                        symbol: "microbe.fill",
                        tint: .purple
                    )
                }
                if !store.pendingFollowUpCases.isEmpty {
                    metricLink(
                        .pendingFollowUp,
                        title: "Follow-Up Due",
                        value: "\(store.pendingFollowUpCases.count)",
                        symbol: "calendar.badge.exclamationmark",
                        tint: .orange
                    )
                }
            }
        }
    }

    private var recentCasesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Recent Cases", subtitle: "Tap to review or update notes", systemImage: "clock.arrow.circlepath")
            VStack(spacing: 8) {
                ForEach(store.recentCases) { item in
                    NavigationLink(value: item.id) {
                        GlassCard(padding: 10) {
                            CaseRowView(item: item)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var handoverQueueCard: some View {
        let count = store.pendingHandoverCases.count
        return Button {
            showHandoverImport = true
            Haptics.light()
        } label: {
            GlassCard(backgroundTint: OperomeTheme.secondaryAccent) {
                HStack(spacing: 12) {
                    Image(systemName: "arrow.down.doc.fill")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(OperomeTheme.secondaryAccent)
                        .frame(width: 36, height: 36)
                        .background(OperomeTheme.secondaryAccent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(count) \(count == 1 ? "case" : "cases") from Handover")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        if let latest = store.pendingHandoverCases.first {
                            Text("\(latest.procedureName) · \(latest.diagnosis)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }

                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

private struct HandoverImportSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var selectedItem: HandoverOutboxCase?
    @State private var smartMappedDraft: SurgicalCaseDTO?
    @State private var smartMappedID: UUID?
    @State private var isMappingID: UUID?

    var body: some View {
        NavigationStack {
            List {
                if store.pendingHandoverCases.isEmpty {
                    EmptyStateView(
                        title: "All caught up",
                        message: "No unlogged surgeries waiting from Handover."
                    )
                } else {
                    ForEach(store.pendingHandoverCases) { item in
                        Button {
                            selectedItem = item
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.procedureName)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                if !item.diagnosis.isEmpty {
                                    Text(item.diagnosis)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                HStack(spacing: 8) {
                                    Text(DateFormatting.medium.string(from: item.surgeryDate))
                                    if !item.patientInitials.isEmpty {
                                        Text("· \(item.patientInitials)")
                                    }
                                    if item.age > 0 {
                                        Text("· \(item.age)y \(item.sexRaw)")
                                    }
                                    if !item.uhid.isEmpty {
                                        Text("· \(item.uhid)")
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                        .swipeActions(edge: .trailing) {
                            Button("Dismiss", role: .destructive) {
                                store.dismissHandoverCase(item.id)
                            }
                        }
                        .swipeActions(edge: .leading) {
                            if OperomeAIAnalyzer.shared.availability().isAvailable && store.preferences.aiEnabled {
                                Button {
                                    Task { await smartMapAndOpen(item) }
                                } label: {
                                    Label("Smart Map", systemImage: "sparkles")
                                }
                                .tint(OperomeTheme.accent)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Import from Handover")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $selectedItem) { item in
                CaseEditorView(
                    existing: store.draftFromHandover(item),
                    handoverCaseID: item.id
                )
            }
            .sheet(item: $smartMappedDraft) { draft in
                CaseEditorView(
                    existing: draft,
                    handoverCaseID: smartMappedID
                )
            }
        }
    }

    private func smartMapAndOpen(_ item: HandoverOutboxCase) async {
        isMappingID = item.id
        defer { isMappingID = nil }
        var draft = store.draftFromHandover(item)
        if let mapped = try? await OperomeAIAnalyzer.shared.mapHandoverCase(item) {
            if !mapped.normalizedProcedure.isEmpty { draft.procedureName = mapped.normalizedProcedure }
            if !mapped.normalizedDiagnosis.isEmpty { draft.diagnosis = mapped.normalizedDiagnosis }
            draft.specialty = mapped.specialty
            draft.urgency = mapped.urgency
            if let side = mapped.side { draft.side = side }
            if let role = mapped.suggestedRole { draft.role = role }
            if !mapped.notesSummary.isEmpty { draft.notes = mapped.notesSummary }
        }
        smartMappedID = item.id
        smartMappedDraft = draft
    }
}
