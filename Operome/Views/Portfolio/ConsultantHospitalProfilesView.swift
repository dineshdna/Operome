import SwiftUI

struct ConsultantHospitalProfilesView: View {
    @Environment(AppStore.self) private var store
    @State private var mode: ProfileMode = .consultants

    enum ProfileMode: String, CaseIterable, Identifiable {
        case consultants = "Consultants"
        case hospitals = "Hospitals"
        var id: String { rawValue }
    }

    private var consultantSummaries: [EntityProfileSummary] {
        buildSummaries(groupedBy: { $0.consultantName.trimmingCharacters(in: .whitespacesAndNewlines) })
    }

    private var hospitalSummaries: [EntityProfileSummary] {
        buildSummaries(groupedBy: { $0.hospital.trimmingCharacters(in: .whitespacesAndNewlines) })
    }

    private var activeSummaries: [EntityProfileSummary] {
        mode == .consultants ? consultantSummaries : hospitalSummaries
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Profile Mode", selection: $mode) {
                ForEach(ProfileMode.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, OperomeTheme.screenPadding)
            .padding(.vertical, 8)

            if activeSummaries.isEmpty {
                EmptyStateView(
                    title: "No \(mode.rawValue.lowercased()) yet",
                    message: "Log cases to see per-consultant and per-hospital breakdowns.",
                    systemImage: mode == .consultants ? "person.2" : "building.2"
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(activeSummaries) { summary in
                            NavigationLink {
                                EntityProfileDetailView(summary: summary, mode: mode)
                            } label: {
                                GlassCard {
                                    HStack(spacing: 12) {
                                        ProfileAvatarView(name: summary.name, size: 42)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(summary.name)
                                                .font(.headline)
                                                .foregroundStyle(.primary)
                                            Text("\(summary.caseCount) cases · \(DateFormatting.hours(summary.totalHours)) · Avg \(summary.averageDurationMinutes)m")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Text("\(Int(summary.independentPercentage.rounded()))%")
                                            .font(.subheadline.weight(.bold).monospacedDigit())
                                            .foregroundStyle(OperomeTheme.accent)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, OperomeTheme.screenPadding)
                    .padding(.bottom, 16)
                }
                .operomeScrollSurface()
            }
        }
        .operomeNavigationChrome()
        .navigationTitle("Profiles")
        .navigationBarTitleDisplayMode(.large)
        .operomeScreenBackground()
    }

    private func buildSummaries(groupedBy key: (SurgicalCaseDTO) -> String) -> [EntityProfileSummary] {
        let grouped = Dictionary(grouping: store.cases.filter { !key($0).isEmpty }, by: key)
        return grouped.map { name, items in
            let totalMinutes = items.map(\.durationMinutes).reduce(0, +)
            let avgMinutes = items.isEmpty ? 0 : totalMinutes / items.count
            let independentCount = items.filter { CaseMetrics.isIndependent($0) }.count
            let assistedCount = items.filter { CaseMetrics.isAssisted($0) }.count
            let scrubbedCount = items.filter { CaseMetrics.isScrubbed($0) }.count
            let observerCount = items.filter { CaseMetrics.isObserver($0) }.count
            let topProcedures = Dictionary(grouping: items, by: \.procedureName)
                .map { NamedCount(name: $0.key, count: $0.value.count) }
                .filter { !$0.name.isEmpty }
                .sorted { $0.count > $1.count }

            return EntityProfileSummary(
                name: name,
                cases: items.sorted { $0.date > $1.date },
                totalHours: Double(totalMinutes) / 60.0,
                averageDurationMinutes: avgMinutes,
                independentCount: independentCount,
                assistedCount: assistedCount,
                scrubbedCount: scrubbedCount,
                observerCount: observerCount,
                topProcedures: Array(topProcedures.prefix(8))
            )
        }
        .sorted { $0.caseCount > $1.caseCount }
    }
}

private struct EntityProfileSummary: Identifiable {
    var id: String { name }
    let name: String
    let cases: [SurgicalCaseDTO]
    let totalHours: Double
    let averageDurationMinutes: Int
    let independentCount: Int
    let assistedCount: Int
    let scrubbedCount: Int
    let observerCount: Int
    let topProcedures: [NamedCount]

    var caseCount: Int { cases.count }
    var independentPercentage: Double {
        caseCount == 0 ? 0 : Double(independentCount) / Double(caseCount) * 100
    }
}

private struct EntityProfileDetailView: View {
    let summary: EntityProfileSummary
    let mode: ConsultantHospitalProfilesView.ProfileMode

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                GlassCard {
                    HStack(spacing: 14) {
                        ProfileAvatarView(name: summary.name, size: 52)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(summary.name)
                                .font(.title3.weight(.bold))
                            Text("\(summary.caseCount) cases · \(DateFormatting.hours(summary.totalHours)) in OT · Avg \(summary.averageDurationMinutes)m")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                }

                GlassCard {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeader(title: "Role Progression", systemImage: "person.3")
                        let total = max(summary.caseCount, 1)
                        ProgressStatRow(title: "Independent / Primary", value: Double(summary.independentCount) / Double(total) * 100, tint: .orange, stripeIndex: 0, compact: true)
                        ProgressStatRow(title: "Assisted", value: Double(summary.assistedCount) / Double(total) * 100, tint: .indigo, stripeIndex: 1, compact: true)
                        ProgressStatRow(title: "Scrubbed", value: Double(summary.scrubbedCount) / Double(total) * 100, tint: .mint, stripeIndex: 2, compact: true)
                        ProgressStatRow(title: "Observer", value: Double(summary.observerCount) / Double(total) * 100, tint: .gray, stripeIndex: 3, compact: true)
                    }
                }

                if !summary.topProcedures.isEmpty {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: "Top Procedures", systemImage: "list.number")
                            ForEach(summary.topProcedures) { proc in
                                HStack {
                                    Text(proc.name)
                                    Spacer()
                                    Text("\(proc.count)")
                                        .fontWeight(.bold)
                                        .monospacedDigit()
                                        .foregroundStyle(OperomeTheme.accent)
                                }
                                .font(.subheadline)
                            }
                        }
                    }
                }

                GlassCard {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Recent Cases", systemImage: "clock")
                        ForEach(summary.cases.prefix(10)) { item in
                            NavigationLink(value: item.id) {
                                CaseRowView(item: item)
                            }
                            .buttonStyle(.plain)
                            if item.id != summary.cases.prefix(10).last?.id {
                                Divider()
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, OperomeTheme.screenPadding)
            .padding(.top, 4)
            .padding(.bottom, 16)
        }
        .operomeScrollSurface()
        .operomeNavigationChrome()
        .navigationTitle(mode == .consultants ? "Consultant Profile" : "Hospital Profile")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: UUID.self) { id in
            CaseDetailView(caseID: id)
        }
        .operomeScreenBackground()
    }
}
