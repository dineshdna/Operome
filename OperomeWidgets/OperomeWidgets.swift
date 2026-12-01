import ActivityKit
import SwiftUI
import WidgetKit

struct OperomeWidgetSnapshot: Codable {
    var totalCases: Int
    var thisMonthCases: Int
    var pendingPathology: Int
    var pendingFollowUp: Int
    var updatedAt: Date

    static let placeholder = OperomeWidgetSnapshot(
        totalCases: 24,
        thisMonthCases: 6,
        pendingPathology: 2,
        pendingFollowUp: 1,
        updatedAt: .now
    )
}

struct OperomeWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: OperomeWidgetSnapshot
}

struct OperomeWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> OperomeWidgetEntry {
        OperomeWidgetEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (OperomeWidgetEntry) -> Void) {
        completion(OperomeWidgetEntry(date: .now, snapshot: .placeholder))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<OperomeWidgetEntry>) -> Void) {
        let entry = OperomeWidgetEntry(date: .now, snapshot: loadSnapshot())
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: .now) ?? .now
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func loadSnapshot() -> OperomeWidgetSnapshot {
        guard let data = UserDefaults.standard.data(forKey: "operome.widget.snapshot"),
              let decoded = try? JSONDecoder().decode(OperomeWidgetSnapshot.self, from: data) else {
            return .placeholder
        }
        return decoded
    }
}

struct OperomeSummaryWidgetView: View {
    let entry: OperomeWidgetEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 1) {
                        Text("\(entry.snapshot.thisMonthCases)")
                            .font(.headline.weight(.bold).monospacedDigit())
                        Text("OT")
                            .font(.caption2.weight(.semibold))
                    }
                }
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 2) {
                    Label("Operome · \(entry.snapshot.thisMonthCases) this mo", systemImage: "brain.head.profile")
                        .font(.caption.weight(.bold))
                    Text("\(entry.snapshot.pendingPathology) path · \(entry.snapshot.pendingFollowUp) F/U")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            default:
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "brain.head.profile")
                            .foregroundStyle(.teal)
                        Text("Operome")
                            .font(.caption.weight(.bold))
                        Spacer()
                        Link(destination: URL(string: "operome://quick-emergency")!) {
                            Image(systemName: "bolt.circle.fill")
                                .foregroundStyle(.red)
                        }
                    }

                    Text("\(entry.snapshot.thisMonthCases)")
                        .font(.system(.largeTitle, design: .rounded).weight(.bold).monospacedDigit())
                    Text("Cases this month · \(entry.snapshot.totalCases) total")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    Spacer(minLength: 0)

                    HStack(spacing: 8) {
                        Link(destination: URL(string: "operome://new-case")!) {
                            Label("Log Case", systemImage: "plus.circle.fill")
                                .font(.caption2.weight(.bold))
                        }
                        Spacer()
                        if entry.snapshot.pendingPathology > 0 {
                            Text("\(entry.snapshot.pendingPathology) path")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.purple)
                        }
                    }
                }
                .padding(2)
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

struct OperomeSummaryWidget: Widget {
    let kind = "OperomeSummaryWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: OperomeWidgetProvider()) { entry in
            OperomeSummaryWidgetView(entry: entry)
        }
        .configurationDisplayName("Operome OT Summary")
        .description("Monthly operative count, pending pathology, and quick case logging.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

struct OperomeOTLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: OperomeOTActivityAttributes.self) { context in
            HStack(spacing: 12) {
                Image(systemName: "stopwatch.fill")
                    .font(.title2)
                    .foregroundStyle(.teal)
                VStack(alignment: .leading, spacing: 2) {
                    Text(context.attributes.procedureName)
                        .font(.headline)
                        .lineLimit(1)
                    Text(context.state.currentMilestone)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if context.state.isPaused {
                    Text("Paused")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.orange)
                } else {
                    Text(context.state.startedAt, style: .timer)
                        .font(.title3.weight(.bold).monospacedDigit())
                }
            }
            .padding()
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.attributes.specialty, systemImage: "brain.head.profile")
                        .font(.caption2.weight(.semibold))
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if context.state.isPaused {
                        Text("Paused")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.orange)
                    } else {
                        Text(context.state.startedAt, style: .timer)
                            .font(.headline.monospacedDigit())
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("\(context.attributes.procedureName) · \(context.state.currentMilestone)")
                        .font(.caption)
                        .lineLimit(1)
                }
            } compactLeading: {
                Image(systemName: "stopwatch.fill")
                    .foregroundStyle(.teal)
            } compactTrailing: {
                if context.state.isPaused {
                    Text("II")
                        .font(.caption2.weight(.bold))
                } else {
                    Text(context.state.startedAt, style: .timer)
                        .font(.caption2.monospacedDigit())
                }
            } minimal: {
                Image(systemName: "stopwatch.fill")
                    .foregroundStyle(.teal)
            }
        }
    }
}

@main
struct OperomeWidgetsBundle: WidgetBundle {
    var body: some Widget {
        OperomeSummaryWidget()
        OperomeOTLiveActivityWidget()
    }
}
