import SwiftUI

struct StatisticsView: View {
    @Environment(AppStore.self) private var store
    @State private var aiDigest: String?
    @State private var isGeneratingDigest = false
    @State private var digestError: String?

    var body: some View {
        let stats = store.statistics
        ScrollView {
            VStack(spacing: 12) {
                if store.preferences.aiEnabled {
                    aiDigestSection(stats)
                }
                overviewSection(stats)
                periodComparisonSection(stats)
                exposureSection(stats)
                volumeSection(stats)
                specialtySection(stats)
                neuroOncologySection(stats)
                spinalInstrumentationSection(stats)
                shuntDiversionSection(stats)
                auditReadinessSection(stats)
                recordsSection(stats)
                pathologySection(stats)
                technologySection(stats)
                rankedSection(stats)
                outcomeSection(stats)
                riskStratifiedSection(stats)
                complicationsSection(stats)
            }
            .padding(.horizontal, OperomeTheme.screenPadding)
            .padding(.top, 4)
            .padding(.bottom, 16)
        }
        .operomeScrollSurface()
        .operomeNavigationChrome()
        .navigationTitle("Statistics")
        .navigationBarTitleDisplayMode(.large)
        .operomeScreenBackground()
    }

    private func overviewSection(_ stats: StatisticsSummary) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Overview", subtitle: "Automatically calculated from your log", systemImage: "function")
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: OperomeTheme.gridSpacing) {
                    MetricTile(title: "Total Hours", value: DateFormatting.hours(stats.totalOperativeHours), symbol: "clock.fill")
                    MetricTile(title: "Avg Duration", value: DateFormatting.duration(minutes: stats.averageDurationMinutes), symbol: "timer")
                    MetricTile(title: "Median Duration", value: DateFormatting.duration(minutes: stats.medianDurationMinutes), symbol: "hourglass")
                    MetricTile(title: "Avg / Month", value: String(format: "%.1f", stats.averageCasesPerMonth), symbol: "calendar")
                    MetricTile(title: "Last 30 Days", value: "\(stats.casesLast30Days)", symbol: "calendar.badge.clock", tint: OperomeTheme.secondaryAccent)
                    MetricTile(title: "Last 90 Days", value: "\(stats.casesLast90Days)", symbol: "calendar", tint: .teal)
                }
            }
        }
    }

    private func exposureSection(_ stats: StatisticsSummary) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "Surgical Exposure", systemImage: "person.3")
                ProgressStatRow(title: "Independent / Primary", value: stats.independentPercentage, tint: .orange, stripeIndex: 0, compact: true)
                ProgressStatRow(title: "Assistant", value: stats.assistantPercentage, tint: .indigo, stripeIndex: 1, compact: true)
                ProgressStatRow(title: "Scrubbed", value: stats.scrubbedPercentage, tint: .mint, stripeIndex: 2, compact: true)
                ProgressStatRow(title: "Observer", value: stats.observerPercentage, tint: .gray, stripeIndex: 3, compact: true)
                HStack(spacing: OperomeTheme.gridSpacing) {
                    StatPill(title: "Elective", value: "\(stats.electiveCases)", tint: OperomeTheme.accent)
                    StatPill(title: "Emergency", value: "\(stats.emergencyCases)", tint: OperomeTheme.danger)
                    StatPill(title: "Complexity", value: String(format: "%.1f", stats.averageComplexity), tint: .pink)
                }
            }
        }
    }

    private func volumeSection(_ stats: StatisticsSummary) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Volume & Timing", systemImage: "chart.bar")
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: OperomeTheme.gridSpacing) {
                    MetricTile(title: "Night Emergencies", value: "\(stats.nightEmergencyCases)", symbol: "moon.stars", tint: .purple)
                    MetricTile(title: "Weekend Cases", value: "\(stats.weekendCases)", symbol: "calendar", tint: .teal)
                    MetricTile(title: "Elective %", value: NumberFormatting.percent(stats.electivePercentage), symbol: "calendar.badge.checkmark")
                    MetricTile(title: "Avg Blood Loss", value: "\(stats.averageBloodLossML) mL", symbol: "drop", tint: OperomeTheme.danger)
                }
            }
        }
    }

    private func specialtySection(_ stats: StatisticsSummary) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Specialty Mix", systemImage: "square.grid.3x3")
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: OperomeTheme.gridSpacing) {
                    MetricTile(title: "Cranial", value: "\(stats.cranialCases)", symbol: Specialty.cranial.symbol, tint: Specialty.cranial.tint)
                    MetricTile(title: "Spine", value: "\(stats.spineCases)", symbol: Specialty.spine.symbol, tint: Specialty.spine.tint)
                    MetricTile(title: "Pediatric", value: "\(stats.pediatricCases)", symbol: Specialty.pediatrics.symbol, tint: Specialty.pediatrics.tint)
                    MetricTile(title: "Vascular", value: "\(stats.vascularCases)", symbol: Specialty.vascular.symbol, tint: Specialty.vascular.tint)
                    MetricTile(title: "Trauma", value: "\(stats.traumaCases)", symbol: Specialty.trauma.symbol, tint: Specialty.trauma.tint)
                    MetricTile(title: "Functional", value: "\(stats.functionalCases)", symbol: Specialty.functional.symbol, tint: Specialty.functional.tint)
                    MetricTile(title: "Tumor", value: "\(stats.tumorCases)", symbol: Specialty.neuroOncology.symbol, tint: Specialty.neuroOncology.tint)
                    MetricTile(title: "Memorable", value: "\(stats.memorableCases)", symbol: "star.fill", tint: .yellow)
                }
            }
        }
    }

    private func recordsSection(_ stats: StatisticsSummary) -> some View {
        VStack(spacing: 12) {
            statsCard("Most Frequent Surgery", stats.mostFrequentSurgery, "cross.case.fill")
            statsCard("Most Frequent Diagnosis", stats.mostFrequentDiagnosis, "stethoscope")
            statsCard("Most Common Consultant", stats.mostCommonConsultant, "person.crop.circle")
            statsCard("Most Common Hospital", stats.mostCommonHospital, "building.2")
            statsCard("Longest Surgery", stats.longestSurgery, "arrow.up.right")
            statsCard("Shortest Surgery", stats.shortestSurgery, "arrow.down.right")
            statsCard("Most Operated Spinal Level", stats.mostOperatedSpinalLevel, "figure.stand")
        }
    }

    private func pathologySection(_ stats: StatisticsSummary) -> some View {
        VStack(spacing: 12) {
            statsCard("Most Common Pathology", stats.mostCommonPathology, "microbe")
            statsCard("Most Common Tumor", stats.mostCommonTumor, "cross.vial")
            statsCard("Most Common Trauma", stats.mostCommonTrauma, "exclamationmark.triangle")
            statsCard("Most Common Shunt", stats.mostCommonShunt, "drop.triangle")
            statsCard("Most Common Implant", stats.mostCommonImplant, "wrench.and.screwdriver")
        }
    }

    private func technologySection(_ stats: StatisticsSummary) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "Technology & Equipment", systemImage: "waveform.path.ecg")
                ProgressStatRow(title: "Microscope", value: stats.microscopeUsageRate, stripeIndex: 0, compact: true)
                ProgressStatRow(title: "Neuronavigation", value: stats.navigationUsageRate, tint: OperomeTheme.secondaryAccent, stripeIndex: 1, compact: true)
                ProgressStatRow(title: "Neurophysiology (IOM)", value: stats.iomUsageRate, tint: .purple, stripeIndex: 2, compact: true)
            }
        }
    }

    private func rankedSection(_ stats: StatisticsSummary) -> some View {
        VStack(spacing: 12) {
            RankedListCard(title: "Top Procedures", symbol: "list.number", items: stats.topProcedures)
            RankedListCard(title: "Top Diagnoses", symbol: "text.book.closed", items: stats.topDiagnoses)
        }
    }

    private func outcomeSection(_ stats: StatisticsSummary) -> some View {
        let total = max(1, store.cases.count)
        return GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Post-op Outcomes", subtitle: "Where patients went after surgery", systemImage: "heart.text.square")
                HStack(spacing: OperomeTheme.gridSpacing) {
                    StatPill(title: "ICU", value: countLabel(stats.outcomeBreakdown, "ICU"), tint: OperomeTheme.danger)
                    StatPill(title: "Ward", value: countLabel(stats.outcomeBreakdown, "Ward"), tint: OperomeTheme.accent)
                    StatPill(title: "Home", value: countLabel(stats.outcomeBreakdown, "Discharged Home"), tint: .teal)
                }
                ForEach(Array(stats.outcomeBreakdown.filter { $0.count > 0 }.enumerated()), id: \.element.id) { index, item in
                    ProgressStatRow(
                        title: item.name,
                        value: Double(item.count) / Double(total) * 100,
                        tint: OperomeTheme.secondaryAccent,
                        stripeIndex: index,
                        compact: true
                    )
                }
            }
        }
    }

    private func complicationsSection(_ stats: StatisticsSummary) -> some View {
        let total = max(1, store.cases.count)
        return VStack(spacing: 12) {
            GlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Complication Summary", systemImage: "bandage")
                    HStack(spacing: OperomeTheme.gridSpacing) {
                        StatPill(title: "Any Complication", value: NumberFormatting.percent(stats.complicationRate), tint: OperomeTheme.danger)
                        StatPill(title: "Morbidity", value: NumberFormatting.percent(stats.morbidityRate), tint: .orange)
                        StatPill(title: "Mortality", value: NumberFormatting.percent(stats.mortalityRate), tint: .red)
                    }
                    HStack(spacing: OperomeTheme.gridSpacing) {
                        StatPill(title: "Affected Cases", value: "\(stats.complicationCases)", tint: .orange)
                        StatPill(title: "Unplanned Return", value: NumberFormatting.percent(stats.unplannedReturnRate), tint: .purple)
                        StatPill(title: "Journal Club", value: "\(stats.journalClubCases)", tint: .indigo)
                    }
                    if !stats.complicationBreakdownByCategory.filter({ $0.count > 0 }).isEmpty {
                        Divider()
                        Text("By Category")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        ForEach(Array(stats.complicationBreakdownByCategory.filter { $0.count > 0 }.enumerated()), id: \.element.id) { index, item in
                            ProgressStatRow(
                                title: item.name,
                                value: Double(item.count) / Double(total) * 100,
                                tint: OperomeTheme.danger,
                                stripeIndex: index,
                                compact: true
                            )
                        }
                    }
                }
            }

            ForEach(ComplicationCategory.allCases) { category in
                let items = stats.complicationBreakdown.filter {
                    ComplicationKind(rawValue: $0.name)?.category == category && $0.count > 0
                }
                if !items.isEmpty {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: category.rawValue, systemImage: category.symbol)
                            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                                HStack {
                                    Text(item.name)
                                        .font(.subheadline)
                                    Spacer()
                                    Text("\(item.count)")
                                        .font(OperomeTheme.metricNumberCompact)
                                    Text(NumberFormatting.percent(Double(item.count) / Double(total) * 100))
                                        .font(OperomeTheme.captionLabel)
                                        .foregroundStyle(OperomeTheme.danger)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(index.isMultiple(of: 2) ? Color.clear : Color.secondary.opacity(0.06))
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func aiDigestSection(_ stats: StatisticsSummary) -> some View {
        let availability = OperomeAIAnalyzer.shared.availability()
        return GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    SectionHeader(
                        title: "AI Statistics Digest",
                        subtitle: "On-device clinical & audit summary",
                        systemImage: "sparkles"
                    )
                    Spacer()
                    if availability.isAvailable {
                        Button {
                            Task { await loadDigest(stats) }
                        } label: {
                            Text(aiDigest == nil ? "Summarize" : "Refresh")
                                .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.bordered)
                        .tint(OperomeTheme.accent)
                        .disabled(isGeneratingDigest || store.cases.isEmpty)
                    }
                }

                if !availability.isAvailable {
                    Text(availability.statusMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if isGeneratingDigest {
                    ProgressView("Summarizing statistics…")
                        .font(.caption)
                } else if let digestError {
                    Text(digestError)
                        .font(.caption)
                        .foregroundStyle(OperomeTheme.danger)
                } else if let aiDigest {
                    Text(aiDigest)
                        .font(.subheadline)
                } else {
                    Text("Tap Summarize for an on-device synthesis of your trends, risk-stratified rates, and audit readiness.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func loadDigest(_ stats: StatisticsSummary) async {
        isGeneratingDigest = true
        digestError = nil
        defer { isGeneratingDigest = false }
        do {
            aiDigest = try await OperomeAIAnalyzer.shared.generateStatisticsDigest(statistics: stats)
            Haptics.success()
        } catch {
            digestError = error.localizedDescription
        }
    }

    private func periodComparisonSection(_ stats: StatisticsSummary) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(
                    title: "30-Day Momentum",
                    subtitle: "Last 30 days vs prior 30 days",
                    systemImage: "arrow.up.right.circle"
                )
                HStack(spacing: OperomeTheme.gridSpacing) {
                    StatPill(
                        title: "Volume Delta",
                        value: signedInt(stats.casesLast30DaysDelta),
                        tint: stats.casesLast30DaysDelta >= 0 ? .teal : OperomeTheme.danger
                    )
                    StatPill(
                        title: "Duration Delta",
                        value: "\(signedInt(stats.avgDurationDeltaMinutes))m",
                        tint: stats.avgDurationDeltaMinutes <= 0 ? .teal : .orange
                    )
                    StatPill(
                        title: "Autonomy Delta",
                        value: String(format: "%+.0f%%", stats.independentPctDelta),
                        tint: stats.independentPctDelta >= 0 ? OperomeTheme.accent : .orange
                    )
                }
            }
        }
    }

    private func neuroOncologySection(_ stats: StatisticsSummary) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(
                    title: "Neuro-Oncology & WHO Grade",
                    subtitle: "Pathology & molecular profile",
                    systemImage: "cross.vial"
                )
                HStack(spacing: OperomeTheme.gridSpacing) {
                    StatPill(title: "Tumor Cases", value: "\(stats.tumorCases)", tint: Specialty.neuroOncology.tint)
                    StatPill(title: "Pending Path", value: "\(stats.pendingPathologyCount)", tint: stats.pendingPathologyCount > 0 ? .orange : .teal)
                }
                if !stats.whoGradeBreakdown.isEmpty {
                    ForEach(stats.whoGradeBreakdown) { item in
                        HStack {
                            Text(item.name)
                                .font(.subheadline)
                            Spacer()
                            Text("\(item.count)")
                                .fontWeight(.semibold)
                                .foregroundStyle(OperomeTheme.accent)
                        }
                    }
                }
                if !stats.topMolecularMarkers.isEmpty {
                    Divider()
                    Text("Top Molecular Markers: \(stats.topMolecularMarkers.map { "\($0.name) (\($0.count))" }.joined(separator: ", "))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func spinalInstrumentationSection(_ stats: StatisticsSummary) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(
                    title: "Spinal Region & Instrumentation",
                    subtitle: "Regional distribution & hardware",
                    systemImage: "figure.stand"
                )
                HStack(spacing: OperomeTheme.gridSpacing) {
                    StatPill(title: "Instrumented", value: "\(stats.instrumentedSpineCases)", tint: OperomeTheme.accent)
                    StatPill(title: "Non-Instrumented", value: "\(stats.nonInstrumentedSpineCases)", tint: .teal)
                }
                ForEach(stats.spinalRegionBreakdown) { item in
                    HStack {
                        Text(item.name)
                            .font(.subheadline)
                        Spacer()
                        Text("\(item.count)")
                            .fontWeight(.semibold)
                            .foregroundStyle(Specialty.spine.tint)
                    }
                }
            }
        }
    }

    private func shuntDiversionSection(_ stats: StatisticsSummary) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(
                    title: "Shunt & CSF Diversion",
                    subtitle: "Valves, EVDs & infection/leak tracking",
                    systemImage: "drop.triangle"
                )
                HStack(spacing: OperomeTheme.gridSpacing) {
                    StatPill(title: "Shunt / EVD", value: "\(stats.shuntCases)", tint: OperomeTheme.accent)
                    StatPill(title: "CSF Leak", value: "\(stats.shuntCSFLeakCount)", tint: stats.shuntCSFLeakCount > 0 ? OperomeTheme.danger : .teal)
                    StatPill(title: "SSI", value: "\(stats.shuntSSICount)", tint: stats.shuntSSICount > 0 ? OperomeTheme.danger : .teal)
                }
                if !stats.topShuntValves.isEmpty {
                    Text("Valves: \(stats.topShuntValves.map { "\($0.name) (\($0.count))" }.joined(separator: ", "))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func auditReadinessSection(_ stats: StatisticsSummary) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(
                    title: "Data Completeness & Audit Readiness",
                    subtitle: String(format: "Overall readiness: %.0f%%", stats.auditReadinessScore),
                    systemImage: "checkmark.seal"
                )
                ProgressStatRow(title: "Tumor Pathology Logged", value: stats.tumorPathologyCompletenessPct, tint: .teal, stripeIndex: 0, compact: true)
                ProgressStatRow(title: "30d+ Follow-Up Recorded", value: stats.followUpCompletenessPct, tint: OperomeTheme.accent, stripeIndex: 1, compact: true)
                ProgressStatRow(title: "Learning Pearls Recorded", value: stats.learningNotesCompletenessPct, tint: .purple, stripeIndex: 2, compact: true)
            }
        }
    }

    private func riskStratifiedSection(_ stats: StatisticsSummary) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(
                    title: "Risk-Stratified Safety Rates",
                    subtitle: "Elective vs Emergency & High-Complexity (Score ≥ 4)",
                    systemImage: "shield.lefthalf.filled"
                )
                HStack(spacing: OperomeTheme.gridSpacing) {
                    StatPill(title: "Elective Comp", value: NumberFormatting.percent(stats.electiveComplicationRate), tint: .teal)
                    StatPill(title: "Emergency Comp", value: NumberFormatting.percent(stats.emergencyComplicationRate), tint: OperomeTheme.danger)
                    StatPill(title: "High-Comp Risk", value: NumberFormatting.percent(stats.highComplexityComplicationRate), tint: .orange)
                }
                HStack(spacing: OperomeTheme.gridSpacing) {
                    StatPill(title: "Elective Mort", value: NumberFormatting.percent(stats.electiveMortalityRate), tint: .secondary)
                    StatPill(title: "Emergency Mort", value: NumberFormatting.percent(stats.emergencyMortalityRate), tint: .red)
                }
            }
        }
    }

    private func signedInt(_ value: Int) -> String {
        value > 0 ? "+\(value)" : "\(value)"
    }

    private func countLabel(_ items: [NamedCount], _ name: String) -> String {
        "\(items.first(where: { $0.name == name })?.count ?? 0)"
    }

    private func statsCard(_ title: String, _ value: String, _ symbol: String) -> some View {
        GlassCard {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: symbol)
                    .font(OperomeTheme.iconMedium)
                    .imageScale(.small)
                    .foregroundStyle(OperomeTheme.accent)
                    .symbolRenderingMode(.hierarchical)
                    .frame(width: 20)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(OperomeTheme.captionLabel)
                        .foregroundStyle(.secondary)
                    Text(value)
                        .font(OperomeTheme.cardTitle)
                }
                Spacer()
            }
        }
    }
}
