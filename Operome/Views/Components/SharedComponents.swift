import SwiftUI
import Charts

struct CaseRowView: View {
    let item: SurgicalCaseDTO

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(item.specialty.tint.opacity(0.18))
                    .frame(width: 40, height: 40)
                Image(systemName: item.specialty.symbol)
                    .font(.title3.weight(.semibold))
                    .imageScale(.small)
                    .foregroundStyle(item.specialty.tint)
                    .symbolRenderingMode(.hierarchical)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(item.displayTitle)
                        .font(.headline)
                        .lineLimit(1)
                    Spacer()
                    if item.isStarred {
                        Image(systemName: "star.fill")
                            .foregroundStyle(.yellow)
                            .font(.caption)
                    }
                }

                Text(item.diagnosis.isEmpty ? "No diagnosis" : item.diagnosis)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                HStack(spacing: 8) {
                    Text(DateFormatting.dayMonth.string(from: item.date))
                    if !item.consultantName.isEmpty {
                        Text("·")
                        Text(item.consultantName)
                            .lineLimit(1)
                    }
                }
                .font(.caption)
                .foregroundStyle(.tertiary)

                HStack(spacing: 8) {
                    RoleBadge(role: item.role)
                    UrgencyBadge(urgency: item.urgency)
                    Text(DateFormatting.duration(minutes: item.durationMinutes))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

struct StatPill: View {
    let title: String
    let value: String
    var tint: Color = OperomeTheme.accent

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(tint)
            Text(title)
                .font(OperomeTheme.captionLabel)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

struct MonthlyVolumeChart: View {
    let points: [ChartPoint]
    var onSelect: ((DashboardFilter) -> Void)? = nil

    @State private var selectedLabel: String?

    var body: some View {
        Chart(points) { point in
            BarMark(
                x: .value("Month", point.label),
                y: .value("Cases", point.value)
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [OperomeTheme.accent, OperomeTheme.secondaryAccent],
                    startPoint: .bottom,
                    endPoint: .top
                )
            )
            .cornerRadius(6)
            .opacity(selectedLabel == nil || selectedLabel == point.label ? 1 : 0.35)
        }
        .chartYAxis {
            AxisMarks(position: .leading)
        }
        .chartXSelection(value: $selectedLabel)
        .onChange(of: selectedLabel) { _, label in
            guard let label,
                  let point = points.first(where: { $0.label == label }),
                  let date = point.date,
                  point.value > 0 else { return }
            Haptics.light()
            onSelect?(.month(date))
        }
    }
}

struct CategoryPieChart: View {
    let data: [NamedCount]
    var onSelect: ((DashboardFilter) -> Void)? = nil

    @State private var selectedCategory: String?

    private var chartData: [NamedCount] {
        Array(data.prefix(8))
    }

    private var totalCount: Int {
        chartData.map(\.count).reduce(0, +)
    }

    var body: some View {
        Chart(chartData) { item in
            SectorMark(
                angle: .value("Count", item.count),
                innerRadius: .ratio(0.55),
                angularInset: 1.5
            )
            .foregroundStyle(by: .value("Category", item.name))
            .cornerRadius(4)
            .opacity(selectedCategory == nil || selectedCategory == item.name ? 1 : 0.45)
            .annotation(position: .overlay) {
                if slicePercentage(for: item) >= 5 {
                    Text("\(Int(slicePercentage(for: item).rounded()))%")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                }
            }
        }
        .chartLegend(position: .bottom, spacing: 8)
        .chartAngleSelection(value: $selectedCategory)
        .onChange(of: selectedCategory) { _, name in
            guard let name,
                  let item = data.first(where: { $0.name == name }),
                  item.count > 0,
                  let filter = DashboardFilter.specialty(named: name) else { return }
            Haptics.light()
            onSelect?(filter)
        }
    }

    private func slicePercentage(for item: NamedCount) -> Double {
        guard totalCount > 0 else { return 0 }
        return Double(item.count) / Double(totalCount) * 100
    }
}

struct YearlyLineChart: View {
    let points: [ChartPoint]
    var onSelect: ((DashboardFilter) -> Void)? = nil

    @State private var selectedYear: String?

    var body: some View {
        Chart(points) { point in
            LineMark(
                x: .value("Year", point.label),
                y: .value("Cases", point.value)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(OperomeTheme.accent)

            AreaMark(
                x: .value("Year", point.label),
                y: .value("Cases", point.value)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(
                LinearGradient(
                    colors: [OperomeTheme.accent.opacity(0.35), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            PointMark(
                x: .value("Year", point.label),
                y: .value("Cases", point.value)
            )
            .foregroundStyle(
                selectedYear == point.label ? OperomeTheme.secondaryAccent : OperomeTheme.secondaryAccent.opacity(0.55)
            )
            .symbolSize(selectedYear == point.label ? 90 : 50)
        }
        .chartXSelection(value: $selectedYear)
        .onChange(of: selectedYear) { _, yearLabel in
            guard let yearLabel,
                  let point = points.first(where: { $0.label == yearLabel }),
                  point.value > 0,
                  let year = Int(yearLabel) else { return }
            Haptics.light()
            onSelect?(.year(year))
        }
    }
}

struct RoleDistributionChart: View {
    let data: [NamedCount]
    var onSelect: ((DashboardFilter) -> Void)? = nil

    @State private var selectedRole: String?

    var body: some View {
        Chart(data) { item in
            BarMark(
                x: .value("Count", item.count),
                y: .value("Role", item.name)
            )
            .foregroundStyle(OperomeTheme.secondaryAccent.gradient)
            .cornerRadius(4)
            .opacity(selectedRole == nil || selectedRole == item.name ? 1 : 0.35)
        }
        .chartYSelection(value: $selectedRole)
        .onChange(of: selectedRole) { _, roleName in
            guard let roleName,
                  let item = data.first(where: { $0.name == roleName }),
                  item.count > 0,
                  let filter = DashboardFilter.role(named: roleName) else { return }
            Haptics.light()
            onSelect?(filter)
        }
    }
}

struct ConsultantBarChart: View {
    let data: [NamedCount]
    var onSelect: ((DashboardFilter) -> Void)? = nil

    @State private var selectedShortName: String?

    var body: some View {
        Chart(data) { item in
            BarMark(
                x: .value("Consultant", shortName(item.name)),
                y: .value("Cases", item.count)
            )
            .foregroundStyle(OperomeTheme.accent.gradient)
            .cornerRadius(5)
            .opacity(selectedShortName == nil || selectedShortName == shortName(item.name) ? 1 : 0.35)
        }
        .chartXSelection(value: $selectedShortName)
        .onChange(of: selectedShortName) { _, shortName in
            guard let shortName,
                  let item = data.first(where: { self.shortName($0.name) == shortName }),
                  item.count > 0 else { return }
            Haptics.light()
            onSelect?(.consultant(item.name))
        }
    }

    private func shortName(_ name: String) -> String {
        let parts = name.replacingOccurrences(of: "Dr. ", with: "").split(separator: " ")
        guard let last = parts.last else { return name }
        return String(last)
    }
}

struct HorizontalCountChart: View {
    let data: [NamedCount]
    var tint: Color = OperomeTheme.secondaryAccent

    var body: some View {
        Chart(data) { item in
            BarMark(
                x: .value("Count", item.count),
                y: .value("Label", item.name)
            )
            .foregroundStyle(tint.gradient)
            .cornerRadius(4)
        }
    }
}

struct DurationTrendChart: View {
    let points: [ChartPoint]

    var body: some View {
        Chart(points) { point in
            LineMark(
                x: .value("Month", point.label),
                y: .value("Minutes", point.value)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(OperomeTheme.secondaryAccent)

            PointMark(
                x: .value("Month", point.label),
                y: .value("Minutes", point.value)
            )
            .foregroundStyle(OperomeTheme.accent)
        }
        .chartYAxis {
            AxisMarks(position: .leading)
        }
    }
}

struct OperativeHoursChart: View {
    let points: [ChartPoint]

    var body: some View {
        Chart(points) { point in
            BarMark(
                x: .value("Month", point.label),
                y: .value("Hours", point.value)
            )
            .foregroundStyle(OperomeTheme.accent.gradient)
            .cornerRadius(5)
        }
    }
}

struct AnalysisInsightCard: View {
    let insight: AnalysisInsight

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: insight.symbol)
                .font(OperomeTheme.iconMedium)
                .foregroundStyle(insightTint)
                .symbolRenderingMode(.hierarchical)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 4) {
                Text(insight.title)
                    .font(.subheadline.weight(.semibold))
                Text(insight.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }

    private var insightTint: Color {
        switch insight.tintName {
        case "teal": return OperomeTheme.secondaryAccent
        case "orange": return .orange
        case "danger": return OperomeTheme.danger
        case "indigo": return .indigo
        case "purple": return .purple
        default: return OperomeTheme.accent
        }
    }
}

struct ProgressStatRow: View {
    let title: String
    let value: Double
    var tint: Color = OperomeTheme.accent
    var stripeIndex: Int? = nil
    var compact: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 4 : 6) {
            HStack {
                Text(title)
                    .font(OperomeTheme.captionLabel)
                Spacer()
                Text(NumberFormatting.percent(value))
                    .font(OperomeTheme.captionLabel)
                    .foregroundStyle(tint)
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.14))
                    Capsule()
                        .fill(tint.gradient)
                        .frame(width: geometry.size.width * CGFloat(min(value, 100) / 100))
                }
            }
            .frame(height: compact ? 6 : 8)
        }
        .padding(.horizontal, stripeIndex == nil ? 0 : 8)
        .padding(.vertical, stripeIndex == nil ? 0 : 5)
        .background {
            if let stripeIndex {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(stripeIndex.isMultiple(of: 2) ? Color.clear : Color.secondary.opacity(0.06))
            }
        }
    }
}

struct RankedListCard: View {
    let title: String
    let symbol: String
    let items: [NamedCount]

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: title, systemImage: symbol)
                if items.isEmpty {
                    Text("Not enough data yet.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        HStack(spacing: 10) {
                            Text("\(index + 1)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                                .frame(width: 16)
                            Text(item.name)
                                .lineLimit(1)
                            Spacer()
                            Text("\(item.count)")
                                .font(OperomeTheme.metricNumberCompact)
                                .foregroundStyle(OperomeTheme.accent)
                        }
                        .font(.subheadline)
                        if index < items.count - 1 {
                            Divider()
                        }
                    }
                }
            }
        }
    }
}

struct HeatmapView: View {
    let cells: [HeatmapCell]
    private let weekdayLabels = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    private let hourBuckets = stride(from: 0, through: 21, by: 3).map { $0 }

    @State private var selectedCell: HeatmapCell?
    @State private var showTooltip = false

    private var cellLookup: [String: Int] {
        Dictionary(uniqueKeysWithValues: cells.map { ("\($0.weekday)-\($0.hour)", $0.count) })
    }

    var body: some View {
        let lookup = cellLookup
        let maxCount = max(cells.map(\.count).max() ?? 1, 1)
        VStack(alignment: .leading, spacing: 8) {
            ForEach(1...7, id: \.self) { weekday in
                HStack(spacing: 4) {
                    Text(String(weekdayLabels[weekday - 1].prefix(1)))
                        .font(OperomeTheme.captionLabel)
                        .foregroundStyle(.secondary)
                        .frame(width: 14, alignment: .leading)

                    ForEach(hourBuckets, id: \.self) { hour in
                        let count = lookup["\(weekday)-\(hour)", default: 0]
                        let cell = HeatmapCell(weekday: weekday, hour: hour, count: count)
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(OperomeTheme.accent.opacity(Double(count) / Double(maxCount) * 0.85 + (count > 0 ? 0.12 : 0.04)))
                            .frame(height: 14)
                            .frame(maxWidth: .infinity)
                            .overlay {
                                if selectedCell?.id == cell.id {
                                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                                        .strokeBorder(OperomeTheme.accent, lineWidth: 1.5)
                                }
                            }
                            .onTapGesture {
                                selectedCell = cell
                                showTooltip = true
                                Haptics.light()
                            }
                            .accessibilityLabel("\(weekdayLabels[weekday - 1]), \(String(format: "%02d:00", hour)), \(count) cases")
                    }

                    Text(weekdayLabels[weekday - 1])
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 30, alignment: .trailing)
                }
            }

            HStack(spacing: 4) {
                Text("")
                    .frame(width: 14)
                ForEach(hourBuckets, id: \.self) { hour in
                    Text(String(format: "%02d", hour))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
                Text("")
                    .frame(width: 30)
            }

            if showTooltip, let selectedCell {
                HStack(spacing: 6) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(OperomeTheme.accent)
                    Text(tooltipText(for: selectedCell))
                        .font(.caption.weight(.semibold))
                    Spacer()
                    Button {
                        showTooltip = false
                        self.selectedCell = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Text("OT activity by weekday and hour · tap a cell for details")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                Text("Low")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                LinearGradient(
                    colors: [
                        OperomeTheme.accent.opacity(0.08),
                        OperomeTheme.accent.opacity(0.85)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(height: 8)
                .clipShape(Capsule())
                Text("High")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: showTooltip)
    }

    private func tooltipText(for cell: HeatmapCell) -> String {
        let day = weekdayLabels[cell.weekday - 1]
        let endHour = min(cell.hour + 2, 23)
        let timeRange = "\(String(format: "%02d:00", cell.hour))–\(String(format: "%02d:59", endHour))"
        let caseWord = cell.count == 1 ? "case" : "cases"
        return "\(day) \(timeRange): \(cell.count) \(caseWord)"
    }
}
