import SwiftUI
import Charts

struct CaseRowView: View {
    let item: SurgicalCaseDTO
    var showLeadingAccentBar: Bool = true

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if showLeadingAccentBar {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(item.specialty.tint)
                    .frame(width: 3.5)
                    .padding(.vertical, 2)
            }

            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(item.specialty.tint.opacity(0.16))
                    .frame(width: 38, height: 38)
                Image(systemName: item.specialty.symbol)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(item.specialty.tint)
                    .symbolRenderingMode(.hierarchical)
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(item.displayTitle)
                        .font(.headline)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    if item.hasComplicationFlag {
                        Circle()
                            .fill(OperomeTheme.danger)
                            .frame(width: 7, height: 7)
                            .accessibilityLabel("Has complication")
                    }
                    if item.isStarred {
                        Image(systemName: "star.fill")
                            .foregroundStyle(.yellow)
                            .font(.caption)
                    }
                    Text(DateFormatting.dayMonth.string(from: item.date))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 6) {
                    Text(item.diagnosis.isEmpty ? "No diagnosis" : item.diagnosis)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    if !item.consultantName.isEmpty {
                        Text("·")
                            .foregroundStyle(.tertiary)
                        Text(item.consultantName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }

                HStack(spacing: 8) {
                    RoleBadge(role: item.role)
                    if item.urgency == .emergency {
                        UrgencyBadge(urgency: item.urgency)
                    }
                    Text(DateFormatting.duration(minutes: item.durationMinutes))
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    if item.attachmentCount > 0 {
                        HStack(spacing: 4) {
                            if let thumb = AttachmentStorageService.primaryThumbnail(for: item.id) {
                                Image(uiImage: thumb)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 16, height: 16)
                                    .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
                            }
                            Label("\(item.attachmentCount)", systemImage: "photo")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(OperomeTheme.secondaryAccent)
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(.vertical, 3)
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
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(tint)
            Text(title)
                .font(OperomeTheme.captionLabel)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct ChartSelectionPill: View {
    let label: String
    let valueText: String
    var actionTitle: String? = nil
    var onAction: (() -> Void)? = nil
    var onClear: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.caption.weight(.bold))
            Text("·")
                .foregroundStyle(.secondary)
            Text(valueText)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(OperomeTheme.accent)
            Spacer(minLength: 4)
            if let actionTitle, let onAction {
                Button(actionTitle, action: onAction)
                    .font(.caption2.weight(.bold))
                    .buttonStyle(.borderedProminent)
                    .controlSize(.mini)
                    .tint(OperomeTheme.accent)
            }
            Button(action: onClear) {
                Image(systemName: "xmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.thinMaterial, in: Capsule())
        .transition(.opacity.combined(with: .move(edge: .top)))
    }
}

struct MonthlyVolumeChart: View {
    let points: [ChartPoint]
    var onSelect: ((DashboardFilter) -> Void)? = nil

    @State private var selectedLabel: String?

    private var selectedPoint: ChartPoint? {
        guard let selectedLabel else { return nil }
        return points.first { $0.label == selectedLabel }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let point = selectedPoint {
                ChartSelectionPill(
                    label: point.label,
                    valueText: "\(Int(point.value)) \(Int(point.value) == 1 ? "case" : "cases")",
                    actionTitle: (onSelect != nil && point.date != nil && point.value > 0) ? "View" : nil,
                    onAction: {
                        if let date = point.date {
                            Haptics.light()
                            onSelect?(.month(date))
                        }
                    },
                    onClear: { selectedLabel = nil }
                )
            }

            chartBody
                .frame(height: 190)
        }
        .animation(.easeInOut(duration: 0.18), value: selectedLabel)
    }

    @ViewBuilder
    private var chartBody: some View {
        let base = Chart(points) { point in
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
            AxisMarks(position: .leading) {
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(Color.secondary.opacity(0.15))
                AxisValueLabel()
                    .font(.caption2.monospacedDigit())
            }
        }
        .chartXAxis {
            AxisMarks { value in
                AxisValueLabel {
                    if let text = value.as(String.self) {
                        Text(shortMonth(text))
                            .font(.caption2)
                            .lineLimit(1)
                    }
                }
            }
        }
        .chartXSelection(value: $selectedLabel)

        if points.count > 6 {
            base
                .chartScrollableAxes(.horizontal)
                .chartXVisibleDomain(length: 6)
        } else {
            base
        }
    }

    private func shortMonth(_ label: String) -> String {
        String(label.prefix(3))
    }
}

struct CategoryPieChart: View {
    let data: [NamedCount]
    var onSelect: ((DashboardFilter) -> Void)? = nil

    @State private var selectedCategory: String?

    private static let palette: [Color] = [
        OperomeTheme.accent,
        OperomeTheme.secondaryAccent,
        .orange,
        .purple,
        .mint,
        .indigo,
        .pink,
        .teal
    ]

    private var chartData: [NamedCount] {
        Array(data.prefix(8))
    }

    private var totalCount: Int {
        chartData.map(\.count).reduce(0, +)
    }

    private var selectedItem: NamedCount? {
        guard let selectedCategory else { return nil }
        return chartData.first { $0.name == selectedCategory }
    }

    var body: some View {
        VStack(spacing: 14) {
            Chart(Array(chartData.enumerated()), id: \.element.id) { index, item in
                SectorMark(
                    angle: .value("Count", item.count),
                    innerRadius: .ratio(0.62),
                    angularInset: 1.5
                )
                .foregroundStyle(Self.palette[index % Self.palette.count])
                .cornerRadius(4)
                .opacity(selectedCategory == nil || selectedCategory == item.name ? 1 : 0.4)
                .annotation(position: .overlay) {
                    if slicePercentage(for: item) >= 12 {
                        Text("\(Int(slicePercentage(for: item).rounded()))%")
                            .font(.caption2.weight(.bold).monospacedDigit())
                            .foregroundStyle(.white)
                    }
                }
            }
            .chartLegend(.hidden)
            .chartAngleSelection(value: $selectedCategory)
            .chartBackground { proxy in
                GeometryReader { geo in
                    if let plotFrame = proxy.plotFrame {
                        let frame = geo[plotFrame]
                        VStack(spacing: 2) {
                            if let selectedItem {
                                Text("\(selectedItem.count)")
                                    .font(.title3.weight(.bold).monospacedDigit())
                                Text(selectedItem.name)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            } else {
                                Text("\(totalCount)")
                                    .font(.title3.weight(.bold).monospacedDigit())
                                Text("Total")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(width: frame.width * 0.5, height: frame.height * 0.5)
                        .position(x: frame.midX, y: frame.midY)
                    }
                }
            }
            .frame(height: 190)

            // Crisp 2-column custom legend that never overlaps the donut
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 8) {
                ForEach(Array(chartData.enumerated()), id: \.element.id) { index, item in
                    let color = Self.palette[index % Self.palette.count]
                    Button {
                        if let onSelect, let filter = DashboardFilter.specialty(named: item.name), item.count > 0 {
                            Haptics.light()
                            onSelect(filter)
                        } else {
                            selectedCategory = (selectedCategory == item.name) ? nil : item.name
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(color)
                                .frame(width: 8, height: 8)
                            Text(item.name)
                                .font(.caption)
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Spacer(minLength: 2)
                            Text("\(item.count)")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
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

    private var selectedPoint: ChartPoint? {
        guard let selectedYear else { return nil }
        return points.first { $0.label == selectedYear }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let point = selectedPoint {
                ChartSelectionPill(
                    label: point.label,
                    valueText: "\(Int(point.value)) cases",
                    actionTitle: (onSelect != nil && point.value > 0) ? "View" : nil,
                    onAction: {
                        if let year = Int(point.label) {
                            Haptics.light()
                            onSelect?(.year(year))
                        }
                    },
                    onClear: { selectedYear = nil }
                )
            }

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
                        colors: [OperomeTheme.accent.opacity(0.30), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                PointMark(
                    x: .value("Year", point.label),
                    y: .value("Cases", point.value)
                )
                .foregroundStyle(
                    selectedYear == point.label ? OperomeTheme.secondaryAccent : OperomeTheme.secondaryAccent.opacity(0.6)
                )
                .symbolSize(selectedYear == point.label ? 90 : 50)
            }
            .chartYAxis {
                AxisMarks(position: .leading) {
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(Color.secondary.opacity(0.15))
                    AxisValueLabel()
                        .font(.caption2.monospacedDigit())
                }
            }
            .chartXSelection(value: $selectedYear)
            .frame(height: 190)
        }
        .animation(.easeInOut(duration: 0.18), value: selectedYear)
    }
}

struct RoleDistributionChart: View {
    let data: [NamedCount]
    var onSelect: ((DashboardFilter) -> Void)? = nil

    var body: some View {
        HorizontalCountChart(
            data: data,
            tint: OperomeTheme.secondaryAccent,
            onTapItem: { item in
                if let filter = DashboardFilter.role(named: item.name) {
                    onSelect?(filter)
                }
            }
        )
    }
}

struct ConsultantBarChart: View {
    let data: [NamedCount]
    var onSelect: ((DashboardFilter) -> Void)? = nil

    var body: some View {
        HorizontalCountChart(
            data: Array(data.prefix(10)),
            tint: OperomeTheme.accent,
            onTapItem: { item in
                onSelect?(.consultant(item.name))
            }
        )
    }
}

struct HorizontalCountChart: View {
    let data: [NamedCount]
    var tint: Color = OperomeTheme.secondaryAccent
    var onTapItem: ((NamedCount) -> Void)? = nil

    @State private var selectedName: String?

    private var maxCount: Int {
        max(data.map(\.count).max() ?? 1, 1)
    }

    var body: some View {
        if data.isEmpty {
            Text("No data yet.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 8)
        } else {
            VStack(spacing: 12) {
                ForEach(data) { item in
                    let isDimmed = selectedName != nil && selectedName != item.name
                    let ratio = CGFloat(item.count) / CGFloat(maxCount)

                    Button {
                        guard item.count > 0 else { return }
                        Haptics.light()
                        if let onTapItem {
                            onTapItem(item)
                        } else {
                            selectedName = (selectedName == item.name) ? nil : item.name
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(item.name)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                                Spacer(minLength: 8)
                                Text("\(item.count)")
                                    .font(.subheadline.weight(.bold).monospacedDigit())
                                    .foregroundStyle(item.count > 0 ? tint : .secondary)
                            }

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color.secondary.opacity(0.12))
                                    if item.count > 0 {
                                        Capsule()
                                            .fill(tint.gradient)
                                            .frame(width: max(8, geo.size.width * ratio))
                                    }
                                }
                            }
                            .frame(height: 8)
                        }
                        .opacity(isDimmed ? 0.45 : 1)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }
}

struct DurationTrendChart: View {
    let points: [ChartPoint]

    @State private var selectedLabel: String?

    private var selectedPoint: ChartPoint? {
        guard let selectedLabel else { return nil }
        return points.first { $0.label == selectedLabel }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let point = selectedPoint {
                ChartSelectionPill(
                    label: point.label,
                    valueText: String(format: "%.0f", point.value),
                    onClear: { selectedLabel = nil }
                )
            }

            chartBody
                .frame(height: 190)
        }
        .animation(.easeInOut(duration: 0.18), value: selectedLabel)
    }

    @ViewBuilder
    private var chartBody: some View {
        let base = Chart(points) { point in
            LineMark(
                x: .value("Month", point.label),
                y: .value("Value", point.value)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(OperomeTheme.secondaryAccent)

            PointMark(
                x: .value("Month", point.label),
                y: .value("Value", point.value)
            )
            .foregroundStyle(selectedLabel == point.label ? OperomeTheme.accent : OperomeTheme.secondaryAccent)
            .symbolSize(selectedLabel == point.label ? 80 : 40)
        }
        .chartYAxis {
            AxisMarks(position: .leading) {
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(Color.secondary.opacity(0.15))
                AxisValueLabel()
                    .font(.caption2.monospacedDigit())
            }
        }
        .chartXAxis {
            AxisMarks { value in
                AxisValueLabel {
                    if let text = value.as(String.self) {
                        Text(String(text.prefix(3)))
                            .font(.caption2)
                            .lineLimit(1)
                    }
                }
            }
        }
        .chartXSelection(value: $selectedLabel)

        if points.count > 6 {
            base
                .chartScrollableAxes(.horizontal)
                .chartXVisibleDomain(length: 6)
        } else {
            base
        }
    }
}

struct OperativeHoursChart: View {
    let points: [ChartPoint]

    @State private var selectedLabel: String?

    private var selectedPoint: ChartPoint? {
        guard let selectedLabel else { return nil }
        return points.first { $0.label == selectedLabel }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let point = selectedPoint {
                ChartSelectionPill(
                    label: point.label,
                    valueText: String(format: "%.1f h", point.value),
                    onClear: { selectedLabel = nil }
                )
            }

            chartBody
                .frame(height: 190)
        }
        .animation(.easeInOut(duration: 0.18), value: selectedLabel)
    }

    @ViewBuilder
    private var chartBody: some View {
        let base = Chart(points) { point in
            BarMark(
                x: .value("Month", point.label),
                y: .value("Hours", point.value)
            )
            .foregroundStyle(OperomeTheme.accent.gradient)
            .cornerRadius(5)
            .opacity(selectedLabel == nil || selectedLabel == point.label ? 1 : 0.35)
        }
        .chartYAxis {
            AxisMarks(position: .leading) {
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(Color.secondary.opacity(0.15))
                AxisValueLabel()
                    .font(.caption2.monospacedDigit())
            }
        }
        .chartXAxis {
            AxisMarks { value in
                AxisValueLabel {
                    if let text = value.as(String.self) {
                        Text(String(text.prefix(3)))
                            .font(.caption2)
                            .lineLimit(1)
                    }
                }
            }
        }
        .chartXSelection(value: $selectedLabel)

        if points.count > 6 {
            base
                .chartScrollableAxes(.horizontal)
                .chartXVisibleDomain(length: 6)
        } else {
            base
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
                    .monospacedDigit()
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
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 16)
                            Text(item.name)
                                .lineLimit(1)
                            Spacer()
                            Text("\(item.count)")
                                .font(OperomeTheme.metricNumberCompact)
                                .monospacedDigit()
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
                HStack(spacing: 5) {
                    Text(weekdayLabels[weekday - 1])
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, alignment: .leading)

                    ForEach(hourBuckets, id: \.self) { hour in
                        let count = lookup["\(weekday)-\(hour)", default: 0]
                        let cell = HeatmapCell(weekday: weekday, hour: hour, count: count)
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(OperomeTheme.accent.opacity(Double(count) / Double(maxCount) * 0.85 + (count > 0 ? 0.12 : 0.04)))
                            .frame(height: 16)
                            .frame(maxWidth: .infinity)
                            .overlay {
                                if selectedCell?.id == cell.id {
                                    RoundedRectangle(cornerRadius: 4, style: .continuous)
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
                }
            }

            HStack(spacing: 5) {
                Text("")
                    .frame(width: 28)
                ForEach(hourBuckets, id: \.self) { hour in
                    Text(String(format: "%02d", hour))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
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
