import SwiftUI
import Charts

struct DashboardView: View {
    @Environment(AppStore.self) private var store
    @State private var showNewCase = false
    @State private var appeared = false
    @State private var navigationPath = NavigationPath()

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
                    summaryGrid
                    specialtyGrid
                    roleHoursRow
                    chartsSection
                }
                .padding(.horizontal, OperomeTheme.screenPadding)
                .padding(.top, 4)
                .padding(.bottom, 20)
            }
            .operomeScrollSurface()
            .operomeNavigationChrome()
            .navigationTitle("Operome")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNewCase = true
                        Haptics.light()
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
            .refreshable { await store.refresh() }
            .sheet(isPresented: $showNewCase) {
                CaseEditorView()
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
                    filterLink(.all) {
                        HStack(spacing: 4) {
                            Text("\(metrics.totalCases)")
                                .font(OperomeTheme.metricNumberCompact)
                            Text("cases · \(DateFormatting.hours(metrics.totalOperativeHours)) in OT")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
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
        LazyVStack(spacing: 16) {
            GlassCard {
                VStack(alignment: .leading, spacing: 14) {
                    SectionHeader(title: "Monthly OT Volume", subtitle: "Tap a bar to view cases", systemImage: "chart.bar.fill")
                    MonthlyVolumeChart(points: metrics.monthlyVolume, onSelect: navigateToFilter)
                        .frame(height: 160)
                }
            }

            GlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Procedures by Category", subtitle: "Tap a slice to view cases", systemImage: "chart.pie.fill")
                    CategoryPieChart(data: metrics.categoryBreakdown, onSelect: navigateToFilter)
                        .frame(height: 180)
                }
            }

            GlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Procedures Over Years", subtitle: "Tap a point to view cases", systemImage: "chart.line.uptrend.xyaxis")
                    YearlyLineChart(points: metrics.yearlyVolume, onSelect: navigateToFilter)
                        .frame(height: 160)
                }
            }

            GlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Surgical Role Distribution", subtitle: "Tap a bar to view cases", systemImage: "person.3.sequence")
                    RoleDistributionChart(data: metrics.roleDistribution, onSelect: navigateToFilter)
                        .frame(height: 180)
                }
            }

            GlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Consultant-wise Cases", subtitle: "Tap a bar to view cases", systemImage: "stethoscope")
                    ConsultantBarChart(data: metrics.consultantCounts, onSelect: navigateToFilter)
                        .frame(height: 160)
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
}
