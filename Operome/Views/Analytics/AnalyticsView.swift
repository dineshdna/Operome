import SwiftUI
import Charts

struct AnalyticsView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        NavigationStack {
            ScrollView {
                let data = store.analytics
                LazyVStack(spacing: 12) {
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

                    exposureQualityCard(data)

                    chartCard("Average Duration Trend", systemImage: "timer") {
                        DurationTrendChart(points: data.averageDurationPerMonth)
                    }

                    chartCard("Cases per Year", systemImage: "chart.line.uptrend.xyaxis") {
                        YearlyLineChart(points: data.casesPerYear)
                    }

                    chartCard("By Specialty", systemImage: "square.grid.3x3") {
                        CategoryPieChart(data: data.bySpecialty)
                    }

                    chartCard("Elective vs Emergency", systemImage: "bolt.fill") {
                        CategoryPieChart(data: data.byUrgency)
                    }

                    chartCard("Cases by Weekday", systemImage: "calendar.day.timeline.left") {
                        HorizontalCountChart(data: data.byWeekday, tint: OperomeTheme.accent)
                    }

                    chartCard("By Consultant", systemImage: "stethoscope") {
                        ConsultantBarChart(data: data.byConsultant)
                    }

                    chartCard("By Role", systemImage: "person.3") {
                        RoleDistributionChart(data: data.byRole)
                    }

                    chartCard("Equipment Usage", systemImage: "waveform.path.ecg") {
                        HorizontalCountChart(data: data.equipmentUsage, tint: OperomeTheme.secondaryAccent)
                    }

                    chartCard("Complexity Distribution", systemImage: "gauge.with.dots.needle.33percent") {
                        RoleDistributionChart(data: data.complexityDistribution)
                    }

                    if !data.byAgeGroup.isEmpty {
                        chartCard("Age Groups", systemImage: "person.2") {
                            CategoryPieChart(data: data.byAgeGroup)
                        }
                    }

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

                    complicationListCard(data.complicationBreakdown)
                    outcomeListCard(data.byOutcome)

                    namedListCard("By Diagnosis", items: data.byDiagnosis, symbol: "text.book.closed")
                    namedListCard("By Procedure", items: data.byProcedure, symbol: "list.bullet.rectangle")
                    namedListCard("By Hospital", items: data.byHospital, symbol: "building.2")

                    if !data.topTags.isEmpty {
                        namedListCard("Tags & Highlights", items: data.topTags, symbol: "tag")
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
        }
        .operomeScreenBackground()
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
                    .frame(height: 180)
            }
        }
    }

    private func chartCard<Content: View>(_ title: String, systemImage: String, @ViewBuilder content: () -> Content) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: title, systemImage: systemImage)
                content()
                    .frame(height: 180)
            }
        }
    }

    private func outcomeListCard(_ items: [NamedCount]) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "All Outcomes", systemImage: "heart.text.square")
                ForEach(items) { item in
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
                    if item.id != items.last?.id {
                        Divider()
                    }
                }
            }
        }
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

    private func namedListCard(_ title: String, items: [NamedCount], symbol: String) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: title, systemImage: symbol)
                ForEach(items.prefix(8)) { item in
                    HStack {
                        Text(item.name)
                            .lineLimit(1)
                        Spacer()
                        Text("\(item.count)")
                            .fontWeight(.semibold)
                            .foregroundStyle(OperomeTheme.accent)
                    }
                    .font(.subheadline)
                    if item.id != items.prefix(8).last?.id {
                        Divider()
                    }
                }
            }
        }
    }
}
