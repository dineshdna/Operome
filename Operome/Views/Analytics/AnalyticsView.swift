import SwiftUI
import Charts

struct AnalyticsView: View {
    @Environment(AppStore.self) private var store
    @State private var selectedSection: AnalyticsSection = .volume
    @State private var selectedRange: AnalyticsRange = .allTime
    @State private var selectedSpecialty: Specialty?
    @State private var selectedLearningProcedure: String = ""
    @State private var navigationPath = NavigationPath()

    enum AnalyticsSection: String, CaseIterable, Identifiable {
        case volume = "Volume"
        case exposure = "Exposure"
        case outcomes = "Outcomes"
        case breakdown = "Breakdown"

        var id: String { rawValue }
    }

    enum AnalyticsRange: String, CaseIterable, Identifiable {
        case allTime = "All Time"
        case thisYear = "This Year"
        case last90Days = "90 Days"
        case last30Days = "30 Days"

        var id: String { rawValue }
    }

    private var scopedCases: [SurgicalCaseDTO] {
        let now = Date()
        let calendar = Calendar.current
        let ranged: [SurgicalCaseDTO] = switch selectedRange {
        case .allTime:
            store.cases
        case .thisYear:
            if let interval = calendar.dateInterval(of: .year, for: now) {
                store.cases.filter { interval.contains($0.date) }
            } else { store.cases }
        case .last90Days:
            if let start = calendar.date(byAdding: .day, value: -90, to: now) {
                store.cases.filter { $0.date >= start }
            } else { store.cases }
        case .last30Days:
            if let start = calendar.date(byAdding: .day, value: -30, to: now) {
                store.cases.filter { $0.date >= start }
            } else { store.cases }
        }
        if let selectedSpecialty {
            return ranged.filter { $0.specialty == selectedSpecialty }
        }
        return ranged
    }

    private var scopedStatistics: StatisticsSummary {
        if selectedRange == .allTime && selectedSpecialty == nil {
            return store.statistics
        }
        return AnalyticsEngine.statistics(from: scopedCases)
    }

    private var data: AnalyticsSnapshot {
        if selectedRange == .allTime && selectedSpecialty == nil {
            return store.analytics
        }
        return AnalyticsEngine.analytics(from: scopedCases, statistics: scopedStatistics)
    }

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ScrollView {
                VStack(spacing: 12) {
                    controlsHeader
                    AnalyticsAICard(
                        filteredCases: scopedCases,
                        filteredAnalytics: data,
                        filteredStatistics: scopedStatistics
                    )
                    learningCurvesLink

                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 340), spacing: 12, alignment: .top)],
                        spacing: 12
                    ) {
                        switch selectedSection {
                        case .volume:
                            volumeContent(data)
                        case .exposure:
                            exposureContent(data)
                        case .outcomes:
                            outcomesContent(data)
                        case .breakdown:
                            breakdownContent(data)
                        }
                    }
                }
                .padding(.horizontal, OperomeTheme.screenPadding)
                .padding(.top, 4)
                .padding(.bottom, 16)
            }
            .operomeScrollSurface()
            .operomeNavigationChrome()
            .navigationTitle("Analytics")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(for: DashboardFilter.self) { filter in
                FilteredCasesView(filter: filter)
            }
        }
        .operomeScreenBackground()
    }

    private var learningCurvesLink: some View {
        NavigationLink {
            LearningCurveView()
        } label: {
            GlassCard {
                HStack(spacing: 12) {
                    Image(systemName: "chart.xyaxis.line")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(OperomeTheme.secondaryAccent)
                        .frame(width: 36, height: 36)
                        .background(OperomeTheme.secondaryAccent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Procedure Learning Curves (CUSUM)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text("Track duration, blood loss & efficiency per procedure")
                            .font(.caption)
                            .foregroundStyle(.secondary)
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

    private var controlsHeader: some View {
        VStack(spacing: 10) {
            Picker("Section", selection: $selectedSection) {
                ForEach(AnalyticsSection.allCases) { section in
                    Text(section.rawValue).tag(section)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 8) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(AnalyticsRange.allCases) { range in
                            Button {
                                selectedRange = range
                                Haptics.light()
                            } label: {
                                Text(range.rawValue)
                                    .font(.caption.weight(.semibold))
                                    .lineLimit(1)
                                    .fixedSize(horizontal: true, vertical: false)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(
                                        selectedRange == range
                                            ? OperomeTheme.accent.opacity(0.18)
                                            : Color.secondary.opacity(0.10),
                                        in: Capsule()
                                    )
                                    .foregroundStyle(selectedRange == range ? OperomeTheme.accent : .primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Text("\(scopedCases.count) cases")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button {
                        selectedSpecialty = nil
                        Haptics.light()
                    } label: {
                        Text("All Specialties")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                selectedSpecialty == nil ? OperomeTheme.secondaryAccent.opacity(0.18) : Color.secondary.opacity(0.10),
                                in: Capsule()
                            )
                            .foregroundStyle(selectedSpecialty == nil ? OperomeTheme.secondaryAccent : .secondary)
                    }
                    .buttonStyle(.plain)

                    ForEach(Specialty.allCases) { spec in
                        Button {
                            selectedSpecialty = selectedSpecialty == spec ? nil : spec
                            Haptics.light()
                        } label: {
                            Text(spec.rawValue)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    selectedSpecialty == spec ? spec.tint.opacity(0.20) : Color.secondary.opacity(0.10),
                                    in: Capsule()
                                )
                                .foregroundStyle(selectedSpecialty == spec ? spec.tint : .secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func volumeContent(_ data: AnalyticsSnapshot) -> some View {
        if !data.insightHighlights.isEmpty {
            insightsSection(data.insightHighlights)
        }
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "OT Activity Heat Map", subtitle: "When you are in theatre", systemImage: "square.grid.3x3.topleft.filled")
                HeatmapView(cells: data.heatmap)
            }
        }
        chartCard("Cases per Month", systemImage: "calendar") {
            MonthlyVolumeChart(points: data.casesPerMonth)
        }
        chartCard("Operative Hours per Month", systemImage: "clock") {
            OperativeHoursChart(points: data.operativeHoursPerMonth)
        }
        chartCard("Cases per Year", systemImage: "chart.line.uptrend.xyaxis") {
            YearlyLineChart(points: data.casesPerYear)
        }
        chartCard("Cases by Weekday", systemImage: "calendar.day.timeline.left") {
            HorizontalCountChart(data: data.byWeekday, tint: OperomeTheme.accent)
        }
    }

    @ViewBuilder
    private func exposureContent(_ data: AnalyticsSnapshot) -> some View {
        exposureQualityCard(data)
        autonomyProgressionCard(data)
        procedureLearningCurveCard(data)
        chartCard("By Role", systemImage: "person.3") {
            RoleDistributionChart(data: data.byRole)
            drillDownChips(items: data.byRole.prefix(5)) { name in
                SurgicalRole(rawValue: name).map { .role($0) }
            }
        }
        chartCard("Average Duration Trend", systemImage: "timer") {
            DurationTrendChart(points: data.averageDurationPerMonth)
        }
        chartCard("Complexity Distribution", systemImage: "gauge.with.dots.needle.33percent") {
            RoleDistributionChart(data: data.complexityDistribution)
        }
        chartCard("Equipment Usage", systemImage: "waveform.path.ecg") {
            HorizontalCountChart(data: data.equipmentUsage, tint: OperomeTheme.secondaryAccent)
        }
    }

    @ViewBuilder
    private func outcomesContent(_ data: AnalyticsSnapshot) -> some View {
        chartCard("Post-op Outcomes", systemImage: "heart.text.square") {
            CategoryPieChart(data: data.byOutcome.filter { $0.count > 0 })
        }
        chartCard("Complication Categories", systemImage: "bandage") {
            HorizontalCountChart(
                data: data.complicationBreakdownByCategory.filter { $0.count > 0 },
                tint: OperomeTheme.danger
            )
        }
        chartCard("Complications", systemImage: "cross.case") {
            HorizontalCountChart(
                data: Array(data.complicationBreakdown.filter { $0.count > 0 }.prefix(12)),
                tint: OperomeTheme.danger
            )
        }
        outcomeListCard(data.byOutcome)
        complicationListCard(data.complicationBreakdown)
    }

    @ViewBuilder
    private func breakdownContent(_ data: AnalyticsSnapshot) -> some View {
        InteractiveAnatomyCard(
            cases: scopedCases,
            spinalRegions: data.spinalRegionBreakdown
        ) { filter in
            navigationPath.append(filter)
        }
        consultantSynergyCard(data)
        chartCard("By Specialty", systemImage: "square.grid.3x3") {
            CategoryPieChart(data: data.bySpecialty)
            drillDownChips(items: data.bySpecialty.prefix(6)) { name in
                Specialty(rawValue: name).map { .specialty($0) }
            }
        }
        chartCard("Elective vs Emergency", systemImage: "bolt.fill") {
            CategoryPieChart(data: data.byUrgency)
        }
        chartCard("By Consultant", systemImage: "stethoscope") {
            ConsultantBarChart(data: data.byConsultant)
            drillDownChips(items: data.byConsultant.prefix(5)) { .consultant($0) }
        }
        if !data.byAgeGroup.isEmpty {
            chartCard("Age Groups", systemImage: "person.2") {
                CategoryPieChart(data: data.byAgeGroup)
            }
        }
        namedListCard("By Consultant", items: data.byConsultant, symbol: "stethoscope") { item in
            .consultant(item.name)
        }
        namedListCard("By Diagnosis", items: data.byDiagnosis, symbol: "text.book.closed")
        namedListCard("By Procedure", items: data.byProcedure, symbol: "list.bullet.rectangle")
        namedListCard("By Hospital", items: data.byHospital, symbol: "building.2")
        if !data.topTags.isEmpty {
            namedListCard("Tags & Highlights", items: data.topTags, symbol: "tag")
        }
    }

    private func autonomyProgressionCard(_ data: AnalyticsSnapshot) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(
                    title: "Autonomy Progression",
                    subtitle: "Monthly % independent or primary surgeon",
                    systemImage: "person.badge.shield.checkmark"
                )
                DurationTrendChart(points: data.autonomyTrend)
                    .frame(height: 170)
            }
        }
    }

    private func procedureLearningCurveCard(_ data: AnalyticsSnapshot) -> some View {
        let topNames = data.byProcedure.map(\.name).filter { !$0.isEmpty }
        let activeProc = topNames.contains(selectedLearningProcedure) ? selectedLearningProcedure : (topNames.first ?? "")
        let curve = activeProc.isEmpty ? [] : AnalyticsEngine.procedureLearningCurve(for: activeProc, in: scopedCases)

        return GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SectionHeader(
                        title: "Procedure Learning Curve",
                        subtitle: "Duration (min) across chronological cases",
                        systemImage: "chart.xyaxis.line"
                    )
                    Spacer()
                    if !topNames.isEmpty {
                        Picker("Procedure", selection: Binding(
                            get: { activeProc },
                            set: { selectedLearningProcedure = $0 }
                        )) {
                            ForEach(topNames.prefix(8), id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                        .labelsHidden()
                    }
                }

                if curve.isEmpty {
                    Text("Log cases for a procedure to plot its learning curve.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Chart(curve) { point in
                        LineMark(
                            x: .value("Case #", point.caseIndex),
                            y: .value("Duration (m)", point.durationMinutes)
                        )
                        .foregroundStyle(OperomeTheme.accent)
                        .interpolationMethod(.catmullRom)

                        PointMark(
                            x: .value("Case #", point.caseIndex),
                            y: .value("Duration (m)", point.durationMinutes)
                        )
                        .foregroundStyle(OperomeTheme.accent)
                    }
                    .frame(height: 160)

                    if let first = curve.first, let last = curve.last, curve.count >= 2 {
                        Text("Case #1: \(first.durationMinutes)m (\(first.bloodLossML)mL) → Case #\(last.caseIndex): \(last.durationMinutes)m (\(last.bloodLossML)mL)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func consultantSynergyCard(_ data: AnalyticsSnapshot) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(
                    title: "Consultant Synergy Matrix",
                    subtitle: "Autonomous / supervised share & exposure score",
                    systemImage: "person.2.badge.gearshape"
                )
                if data.consultantSynergy.isEmpty {
                    Text("No consultant data in this filter.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(data.consultantSynergy.prefix(6)) { row in
                        Button {
                            navigationPath.append(DashboardFilter.consultant(row.consultant))
                        } label: {
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(row.consultant)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text("\(row.totalCases) cases · \(row.autonomousCount) autonomous · \(row.assistedCount) assisted")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(String(format: "%.0f%%", row.autonomyRate))
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(OperomeTheme.accent)
                                    Text(String(format: "Exp %.1f", row.averageExposureScore))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 3)
                        }
                        .buttonStyle(.plain)
                        if row.id != data.consultantSynergy.prefix(6).last?.id {
                            Divider()
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func drillDownChips<S: Sequence>(
        items: S,
        filterFor: @escaping (String) -> DashboardFilter?
    ) -> some View where S.Element == NamedCount {
        let list = Array(items)
        if !list.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(list) { item in
                        if let filter = filterFor(item.name) {
                            Button {
                                navigationPath.append(filter)
                            } label: {
                                HStack(spacing: 4) {
                                    Text(item.name)
                                    Text("(\(item.count))")
                                        .foregroundStyle(.secondary)
                                    Image(systemName: "chevron.right")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .font(.caption.weight(.medium))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(.ultraThinMaterial, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func insightsSection(_ insights: [AnalysisInsight]) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Key Insights", subtitle: "Patterns from your operative log", systemImage: "lightbulb")
                ForEach(insights) { insight in
                    AnalysisInsightCard(insight: insight)
                    if insight.id != insights.last?.id {
                        Divider()
                    }
                }
            }
        }
    }

    private func exposureQualityCard(_ data: AnalyticsSnapshot) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(
                    title: "Exposure Quality",
                    subtitle: "Complexity + microscope, navigation, IOM over time",
                    systemImage: "gauge.with.dots.needle.33percent"
                )
                Text("Average score: \(String(format: "%.1f", data.averageExposureScore))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                DurationTrendChart(points: data.exposureQualityTrend)
            }
        }
    }

    private func chartCard<Content: View>(_ title: String, systemImage: String, @ViewBuilder content: () -> Content) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: title, systemImage: systemImage)
                content()
            }
        }
    }

    private func outcomeListCard(_ items: [NamedCount]) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "All Outcomes", systemImage: "heart.text.square")
                ForEach(items) { item in
                    let destination = OutcomeDestination(rawValue: item.name)
                    Group {
                        if let destination, item.count > 0 {
                            NavigationLink(value: DashboardFilter.outcome(destination)) {
                                outcomeRow(item)
                            }
                            .buttonStyle(.plain)
                        } else {
                            outcomeRow(item)
                        }
                    }
                    if item.id != items.last?.id {
                        Divider()
                    }
                }
            }
        }
    }

    private func outcomeRow(_ item: NamedCount) -> some View {
        HStack {
            if let symbol = item.symbol {
                Image(systemName: symbol)
                    .foregroundStyle(OperomeTheme.secondaryAccent)
                    .frame(width: 18)
            }
            Text(item.name)
                .lineLimit(1)
            Spacer()
            Text("\(item.count)")
                .fontWeight(.semibold)
                .foregroundStyle(OperomeTheme.accent)
        }
        .font(.subheadline)
    }

    private func complicationListCard(_ items: [NamedCount]) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "All Complications", subtitle: "Full complication catalog with counts", systemImage: "bandage")
                ForEach(ComplicationCategory.allCases) { category in
                    let categoryItems = items.filter {
                        ComplicationKind(rawValue: $0.name)?.category == category
                    }
                    if !categoryItems.isEmpty {
                        Label(category.rawValue, systemImage: category.symbol)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(OperomeTheme.danger)
                        ForEach(categoryItems) { item in
                            HStack {
                                Text(item.name)
                                    .lineLimit(2)
                                Spacer()
                                Text("\(item.count)")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(item.count > 0 ? OperomeTheme.danger : .secondary)
                            }
                            .font(.subheadline)
                        }
                        if category != ComplicationCategory.allCases.last {
                            Divider()
                        }
                    }
                }
            }
        }
    }

    private func namedListCard(
        _ title: String,
        items: [NamedCount],
        symbol: String,
        filterFor: ((NamedCount) -> DashboardFilter)? = nil
    ) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: title, systemImage: symbol)
                ForEach(items.prefix(8)) { item in
                    let row = HStack {
                        Text(item.name)
                            .lineLimit(1)
                        Spacer()
                        Text("\(item.count)")
                            .fontWeight(.semibold)
                            .foregroundStyle(OperomeTheme.accent)
                    }
                    .font(.subheadline)

                    if let filterFor {
                        NavigationLink(value: filterFor(item)) { row }
                            .buttonStyle(.plain)
                    } else {
                        row
                    }
                    if item.id != items.prefix(8).last?.id {
                        Divider()
                    }
                }
            }
        }
    }
}
