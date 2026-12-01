import Charts
import SwiftUI

struct LearningCurveView: View {
    @Environment(AppStore.self) private var store
    @State private var selectedProcedure = ""

    private var availableProcedures: [String] {
        let grouped = Dictionary(grouping: store.cases.filter { !$0.procedureName.isEmpty }, by: \.procedureName)
        return grouped.keys.sorted { (grouped[$0]?.count ?? 0) > (grouped[$1]?.count ?? 0) }
    }

    private var matchingCases: [SurgicalCaseDTO] {
        store.cases
            .filter { $0.procedureName == selectedProcedure }
            .sorted { $0.date < $1.date }
    }

    private var cusumPoints: [(index: Int, cusum: Double, duration: Int, ebl: Int, date: Date)] {
        guard !matchingCases.isEmpty else { return [] }
        let meanDuration = Double(matchingCases.map(\.durationMinutes).reduce(0, +)) / Double(matchingCases.count)
        var running = 0.0
        return matchingCases.enumerated().map { idx, item in
            running += (Double(item.durationMinutes) - meanDuration)
            return (idx + 1, running, item.durationMinutes, item.bloodLossML, item.date)
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if availableProcedures.isEmpty {
                    EmptyStateView(
                        title: "No procedures logged yet",
                        message: "Log cases to track operative duration, blood loss, and CUSUM learning curves.",
                        systemImage: "chart.xyaxis.line"
                    )
                    .padding(.top, 40)
                } else {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(
                                title: "Procedure",
                                subtitle: "Track efficiency & autonomy from Case #1 to #N",
                                systemImage: "chart.xyaxis.line"
                            )
                            Picker("Procedure", selection: $selectedProcedure) {
                                ForEach(availableProcedures, id: \.self) { name in
                                    Text(name).tag(name)
                                }
                            }
                            .pickerStyle(.menu)
                        }
                    }

                    if !cusumPoints.isEmpty {
                        GlassCard {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionHeader(title: "Operative Duration Trend (min)", systemImage: "timer")
                                Chart(cusumPoints, id: \.index) { pt in
                                    LineMark(
                                        x: .value("Case #", pt.index),
                                        y: .value("Minutes", pt.duration)
                                    )
                                    .interpolationMethod(.catmullRom)
                                    .foregroundStyle(OperomeTheme.accent)

                                    PointMark(
                                        x: .value("Case #", pt.index),
                                        y: .value("Minutes", pt.duration)
                                    )
                                    .foregroundStyle(OperomeTheme.secondaryAccent)
                                }
                                .frame(height: 180)
                            }
                        }

                        GlassCard {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionHeader(
                                    title: "CUSUM Duration Curve",
                                    subtitle: "Downward slope = faster than your average",
                                    systemImage: "waveform.path.ecg"
                                )
                                Chart(cusumPoints, id: \.index) { pt in
                                    AreaMark(
                                        x: .value("Case #", pt.index),
                                        y: .value("CUSUM", pt.cusum)
                                    )
                                    .foregroundStyle(OperomeTheme.secondaryAccent.opacity(0.20))

                                    LineMark(
                                        x: .value("Case #", pt.index),
                                        y: .value("CUSUM", pt.cusum)
                                    )
                                    .foregroundStyle(OperomeTheme.secondaryAccent)
                                }
                                .frame(height: 170)
                            }
                        }

                        GlassCard {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionHeader(title: "Estimated Blood Loss (mL)", systemImage: "drop")
                                Chart(cusumPoints, id: \.index) { pt in
                                    BarMark(
                                        x: .value("Case #", pt.index),
                                        y: .value("EBL (mL)", pt.ebl)
                                    )
                                    .foregroundStyle(OperomeTheme.danger.gradient)
                                    .cornerRadius(4)
                                }
                                .frame(height: 160)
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
        .navigationTitle("Learning Curves")
        .navigationBarTitleDisplayMode(.large)
        .operomeScreenBackground()
        .onAppear {
            if selectedProcedure.isEmpty {
                selectedProcedure = availableProcedures.first ?? ""
            }
        }
    }
}
