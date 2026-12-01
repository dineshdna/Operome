import Foundation

struct DashboardMetrics: Sendable {
    var totalCases: Int = 0
    var casesThisMonth: Int = 0
    var casesThisYear: Int = 0
    var cranialCases: Int = 0
    var spineCases: Int = 0
    var pediatricCases: Int = 0
    var vascularCases: Int = 0
    var traumaCases: Int = 0
    var functionalCases: Int = 0
    var tumorCases: Int = 0
    var scrubbedCases: Int = 0
    var assistedCases: Int = 0
    var independentCases: Int = 0
    var totalOperativeHours: Double = 0

    var monthlyVolume: [ChartPoint] = []
    var categoryBreakdown: [NamedCount] = []
    var yearlyVolume: [ChartPoint] = []
    var roleDistribution: [NamedCount] = []
    var consultantCounts: [NamedCount] = []
}

struct ChartPoint: Identifiable, Hashable, Sendable {
    var id: String { label }
    var label: String
    var value: Double
    var date: Date?
}

struct NamedCount: Identifiable, Hashable, Sendable {
    var id: String { name }
    var name: String
    var count: Int
    var symbol: String?
}

struct StatisticsSummary: Sendable {
    var mostFrequentSurgery: String = "—"
    var mostFrequentDiagnosis: String = "—"
    var longestSurgery: String = "—"
    var shortestSurgery: String = "—"
    var averageDurationMinutes: Int = 0
    var medianDurationMinutes: Int = 0
    var cranialCases: Int = 0
    var spineCases: Int = 0
    var pediatricCases: Int = 0
    var vascularCases: Int = 0
    var traumaCases: Int = 0
    var functionalCases: Int = 0
    var tumorCases: Int = 0
    var mostOperatedSpinalLevel: String = "—"
    var mostCommonPathology: String = "—"
    var mostCommonTumor: String = "—"
    var mostCommonTrauma: String = "—"
    var mostCommonShunt: String = "—"
    var mostCommonImplant: String = "—"
    var mostCommonConsultant: String = "—"
    var mostCommonHospital: String = "—"
    var nightEmergencyCases: Int = 0
    var weekendCases: Int = 0
    var electiveCases: Int = 0
    var emergencyCases: Int = 0
    var electivePercentage: Double = 0
    var independentPercentage: Double = 0
    var assistantPercentage: Double = 0
    var observerPercentage: Double = 0
    var scrubbedPercentage: Double = 0
    var primaryPercentage: Double = 0
    var averageComplexity: Double = 0
    var totalOperativeHours: Double = 0
    var totalBloodLossML: Int = 0
    var averageBloodLossML: Int = 0
    var complicationCases: Int = 0
    var complicationRate: Double = 0
    var mortalityRate: Double = 0
    var morbidityRate: Double = 0
    var unplannedReturnRate: Double = 0
    var casesLast30Days: Int = 0
    var casesLast90Days: Int = 0
    var averageCasesPerMonth: Double = 0
    var microscopeUsageRate: Double = 0
    var navigationUsageRate: Double = 0
    var iomUsageRate: Double = 0
    var memorableCases: Int = 0
    var journalClubCases: Int = 0
    var topProcedures: [NamedCount] = []
    var topDiagnoses: [NamedCount] = []
    var outcomeBreakdown: [NamedCount] = []
    var complicationBreakdown: [NamedCount] = []
    var complicationBreakdownByCategory: [NamedCount] = []
    var roleBreakdown: [NamedCount] = []

    // Period-over-period (Last 30d vs Prior 30d)
    var casesLast30DaysDelta: Int = 0
    var avgDurationDeltaMinutes: Int = 0
    var independentPctDelta: Double = 0

    // Risk-stratified complication & mortality rates
    var electiveComplicationRate: Double = 0
    var emergencyComplicationRate: Double = 0
    var electiveMortalityRate: Double = 0
    var emergencyMortalityRate: Double = 0
    var highComplexityComplicationRate: Double = 0

    // Neuro-oncology & WHO grade breakdown
    var whoGradeBreakdown: [NamedCount] = []
    var pendingPathologyCount: Int = 0
    var topMolecularMarkers: [NamedCount] = []

    // Spinal region & instrumentation summary
    var spinalRegionBreakdown: [NamedCount] = []
    var instrumentedSpineCases: Int = 0
    var nonInstrumentedSpineCases: Int = 0

    // Shunt & CSF diversion statistics
    var shuntCases: Int = 0
    var shuntCSFLeakCount: Int = 0
    var shuntSSICount: Int = 0
    var topShuntValves: [NamedCount] = []

    // Data completeness & audit readiness
    var tumorPathologyCompletenessPct: Double = 100
    var followUpCompletenessPct: Double = 100
    var learningNotesCompletenessPct: Double = 0
    var auditReadinessScore: Double = 0
}

enum AnalyticsTimeWindow: String, CaseIterable, Identifiable, Sendable {
    case last30Days = "30D"
    case last90Days = "90D"
    case thisYear = "Year"
    case allTime = "All"

    var id: String { rawValue }
}

struct ConsultantSynergyRow: Identifiable, Hashable, Sendable {
    var id: String { consultant }
    var consultant: String
    var totalCases: Int
    var autonomousCount: Int
    var assistedCount: Int
    var observerCount: Int
    var averageExposureScore: Double

    var autonomyRate: Double {
        guard totalCases > 0 else { return 0 }
        return Double(autonomousCount) / Double(totalCases) * 100
    }
}

struct ProcedureLearningPoint: Identifiable, Hashable, Sendable {
    var id: Int { caseIndex }
    var caseIndex: Int
    var durationMinutes: Int
    var bloodLossML: Int
    var date: Date
}

struct AnalyticsSnapshot: Sendable {
    var casesPerMonth: [ChartPoint] = []
    var casesPerYear: [ChartPoint] = []
    var operativeHoursPerMonth: [ChartPoint] = []
    var averageDurationPerMonth: [ChartPoint] = []
    var byConsultant: [NamedCount] = []
    var byDiagnosis: [NamedCount] = []
    var byProcedure: [NamedCount] = []
    var byRole: [NamedCount] = []
    var byHospital: [NamedCount] = []
    var bySpecialty: [NamedCount] = []
    var byUrgency: [NamedCount] = []
    var byOutcome: [NamedCount] = []
    var byWeekday: [NamedCount] = []
    var byAgeGroup: [NamedCount] = []
    var equipmentUsage: [NamedCount] = []
    var complexityDistribution: [NamedCount] = []
    var complicationBreakdown: [NamedCount] = []
    var complicationBreakdownByCategory: [NamedCount] = []
    var topTags: [NamedCount] = []
    var heatmap: [HeatmapCell] = []
    var insightHighlights: [AnalysisInsight] = []
    var exposureQualityTrend: [ChartPoint] = []
    var averageExposureScore: Double = 0
    var autonomyTrend: [ChartPoint] = []
    var consultantSynergy: [ConsultantSynergyRow] = []
    var spinalRegionBreakdown: [NamedCount] = []
}

struct AnalysisInsight: Identifiable, Hashable, Sendable {
    var id: String { title }
    var title: String
    var detail: String
    var symbol: String
    var tintName: String
}

struct HeatmapCell: Identifiable, Hashable, Sendable {
    var id: String { "\(weekday)-\(hour)" }
    var weekday: Int // 1...7
    var hour: Int // 0...23
    var count: Int
}

enum AnalyticsEngine {
    static func dashboard(from cases: [SurgicalCaseDTO], now: Date = .now) -> DashboardMetrics {
        let calendar = Calendar.current
        let month = calendar.dateInterval(of: .month, for: now)
        let year = calendar.dateInterval(of: .year, for: now)

        var metrics = DashboardMetrics()
        metrics.totalCases = cases.count
        metrics.casesThisMonth = cases.filter { month?.contains($0.date) == true }.count
        metrics.casesThisYear = cases.filter { year?.contains($0.date) == true }.count

        for item in cases {
            if CaseMetrics.isCranial(item) { metrics.cranialCases += 1 }
            if item.specialty == .spine { metrics.spineCases += 1 }
            if CaseMetrics.isPediatric(item) { metrics.pediatricCases += 1 }
            if item.specialty == .vascular { metrics.vascularCases += 1 }
            if item.specialty == .trauma { metrics.traumaCases += 1 }
            if item.specialty == .functional { metrics.functionalCases += 1 }
            if CaseMetrics.isTumor(item) { metrics.tumorCases += 1 }

            if CaseMetrics.isScrubbed(item) { metrics.scrubbedCases += 1 }
            if CaseMetrics.isAssisted(item) { metrics.assistedCases += 1 }
            if CaseMetrics.isIndependent(item) { metrics.independentCases += 1 }

            metrics.totalOperativeHours += item.durationMinutes.minutesAsHours
        }

        metrics.monthlyVolume = monthlyVolume(cases: cases, months: 12, now: now)
        metrics.yearlyVolume = yearlyVolume(cases: cases)
        metrics.categoryBreakdown = countBy(\.specialty.rawValue, in: cases)
        metrics.roleDistribution = countBy(\.role.rawValue, in: cases)
        metrics.consultantCounts = Array(countBy(\.consultantName, in: cases)
            .filter { !$0.name.isEmpty }
            .sorted { $0.count > $1.count }
            .prefix(8))

        return metrics
    }

    static func statistics(from cases: [SurgicalCaseDTO], now: Date = .now) -> StatisticsSummary {
        guard !cases.isEmpty else { return StatisticsSummary() }

        let calendar = Calendar.current
        let total = Double(cases.count)
        var summary = StatisticsSummary()

        summary.mostFrequentSurgery = mode(of: cases.map(\.procedureName)) ?? "—"
        summary.mostFrequentDiagnosis = mode(of: cases.map(\.diagnosis)) ?? "—"
        summary.mostCommonConsultant = mode(of: cases.map(\.consultantName)) ?? "—"
        summary.mostCommonHospital = mode(of: cases.map(\.hospital)) ?? "—"

        if let longest = cases.max(by: { $0.durationMinutes < $1.durationMinutes }) {
            summary.longestSurgery = "\(longest.procedureName) (\(longest.durationMinutes) min)"
        }
        if let shortest = cases.filter({ $0.durationMinutes > 0 }).min(by: { $0.durationMinutes < $1.durationMinutes }) {
            summary.shortestSurgery = "\(shortest.procedureName) (\(shortest.durationMinutes) min)"
        }

        let durations = cases.map(\.durationMinutes).filter { $0 > 0 }
        summary.averageDurationMinutes = durations.isEmpty ? 0 : durations.reduce(0, +) / durations.count
        summary.medianDurationMinutes = median(durations)
        summary.totalOperativeHours = cases.map(\.durationMinutes).reduce(0, +).minutesAsHours

        summary.cranialCases = cases.filter(CaseMetrics.isCranial).count
        summary.spineCases = cases.filter { $0.specialty == .spine }.count
        summary.pediatricCases = cases.filter(CaseMetrics.isPediatric).count
        summary.vascularCases = cases.filter { $0.specialty == .vascular }.count
        summary.traumaCases = cases.filter { $0.specialty == .trauma }.count
        summary.functionalCases = cases.filter { $0.specialty == .functional }.count
        summary.tumorCases = cases.filter(CaseMetrics.isTumor).count

        summary.mostOperatedSpinalLevel = mode(of: cases.map(\.spinalLevel).filter { !$0.isEmpty }) ?? "—"
        summary.mostCommonPathology = mode(of: cases.map(\.finalPathology).filter { !$0.isEmpty }) ?? "—"
        summary.mostCommonTumor = mode(of: cases.filter(CaseMetrics.isTumor).map(\.diagnosis)) ?? "—"
        summary.mostCommonTrauma = mode(of: cases.filter { $0.specialty == .trauma }.map(\.diagnosis)) ?? "—"
        summary.mostCommonShunt = mode(of: cases.map(\.shuntValve).filter { !$0.isEmpty }) ?? "—"
        summary.mostCommonImplant = mode(of: cases.map(\.implantsUsed).filter { !$0.isEmpty }) ?? "—"

        summary.electiveCases = cases.filter { $0.urgency == .elective }.count
        summary.emergencyCases = cases.filter { $0.urgency == .emergency }.count
        summary.electivePercentage = Double(summary.electiveCases) / total * 100

        summary.nightEmergencyCases = cases.filter {
            $0.urgency == .emergency && (calendar.component(.hour, from: $0.date) >= 20 || calendar.component(.hour, from: $0.date) < 6)
        }.count
        summary.weekendCases = cases.filter {
            let weekday = calendar.component(.weekday, from: $0.date)
            return weekday == 1 || weekday == 7
        }.count

        if let last30 = calendar.date(byAdding: .day, value: -30, to: now) {
            summary.casesLast30Days = cases.filter { $0.date >= last30 }.count
        }
        if let last90 = calendar.date(byAdding: .day, value: -90, to: now) {
            summary.casesLast90Days = cases.filter { $0.date >= last90 }.count
        }

        let independent = cases.filter(CaseMetrics.isIndependent).count
        let assisted = cases.filter(CaseMetrics.isAssisted).count
        let observer = cases.filter(CaseMetrics.isObserver).count
        let scrubbed = cases.filter(CaseMetrics.isScrubbed).count
        let primary = cases.filter(CaseMetrics.isPrimary).count

        summary.independentPercentage = Double(independent) / total * 100
        summary.assistantPercentage = Double(assisted) / total * 100
        summary.observerPercentage = Double(observer) / total * 100
        summary.scrubbedPercentage = Double(scrubbed) / total * 100
        summary.primaryPercentage = Double(primary) / total * 100
        summary.averageComplexity = Double(cases.map(\.complexityScore).reduce(0, +)) / total

        summary.totalBloodLossML = cases.map(\.bloodLossML).reduce(0, +)
        summary.averageBloodLossML = summary.totalBloodLossML / cases.count

        summary.complicationCases = cases.filter(\.hasComplicationFlag).count
        summary.complicationRate = Double(summary.complicationCases) / total * 100
        summary.mortalityRate = percentage(cases.filter { $0.resolvedComplications.contains(.death) }.count, of: cases.count)
        summary.morbidityRate = percentage(cases.filter { !$0.resolvedComplications.isEmpty }.count, of: cases.count)
        let unplannedReturnCases = cases.filter {
            $0.resolvedComplications.contains(.returnToOT)
            || $0.resolvedComplications.contains(.readmission)
            || $0.resolvedComplications.contains(.unplannedICU)
        }.count
        summary.unplannedReturnRate = percentage(unplannedReturnCases, of: cases.count)

        summary.microscopeUsageRate = percentage(cases.filter(\.microscopeUsed).count, of: cases.count)
        summary.navigationUsageRate = percentage(cases.filter(\.neuronavigationUsed).count, of: cases.count)
        summary.iomUsageRate = percentage(cases.filter(\.neurophysiologyMonitoring).count, of: cases.count)

        summary.memorableCases = cases.filter(\.isStarred).count
        summary.journalClubCases = cases.filter { $0.tags.contains(.journalClub) }.count

        summary.topProcedures = Array(countBy(\.procedureName, in: cases).filter { !$0.name.isEmpty }.prefix(5))
        summary.topDiagnoses = Array(countBy(\.diagnosis, in: cases).filter { !$0.name.isEmpty }.prefix(5))
        summary.outcomeBreakdown = outcomeBreakdown(from: cases)
        summary.roleBreakdown = countBy(\.role.rawValue, in: cases)
        summary.complicationBreakdown = complicationBreakdown(from: cases)
        summary.complicationBreakdownByCategory = complicationCategoryBreakdown(from: cases)

        let monthsActive = max(1, Set(cases.map { calendar.component(.year, from: $0.date) * 100 + calendar.component(.month, from: $0.date) }).count)
        summary.averageCasesPerMonth = Double(cases.count) / Double(monthsActive)

        // Period-over-period (Last 30d vs Prior 30d)
        let last30Start = calendar.date(byAdding: .day, value: -30, to: now) ?? now
        let prior30Start = calendar.date(byAdding: .day, value: -60, to: now) ?? now
        let last30Cases = cases.filter { $0.date >= last30Start && $0.date <= now }
        let prior30Cases = cases.filter { $0.date >= prior30Start && $0.date < last30Start }
        summary.casesLast30DaysDelta = last30Cases.count - prior30Cases.count
        if !last30Cases.isEmpty && !prior30Cases.isEmpty {
            let lastAvgDur = last30Cases.map(\.durationMinutes).reduce(0, +) / last30Cases.count
            let priorAvgDur = prior30Cases.map(\.durationMinutes).reduce(0, +) / prior30Cases.count
            summary.avgDurationDeltaMinutes = lastAvgDur - priorAvgDur
            let lastIndep = percentage(last30Cases.filter(CaseMetrics.isIndependent).count, of: last30Cases.count)
            let priorIndep = percentage(prior30Cases.filter(CaseMetrics.isIndependent).count, of: prior30Cases.count)
            summary.independentPctDelta = lastIndep - priorIndep
        }

        // Risk-stratified complication & mortality rates
        let electiveList = cases.filter { $0.urgency == .elective }
        let emergencyList = cases.filter { $0.urgency == .emergency }
        let highComplexityList = cases.filter { $0.complexityScore >= 4 }
        summary.electiveComplicationRate = percentage(electiveList.filter(\.hasComplicationFlag).count, of: electiveList.count)
        summary.emergencyComplicationRate = percentage(emergencyList.filter(\.hasComplicationFlag).count, of: emergencyList.count)
        summary.electiveMortalityRate = percentage(electiveList.filter { $0.resolvedComplications.contains(.death) }.count, of: electiveList.count)
        summary.emergencyMortalityRate = percentage(emergencyList.filter { $0.resolvedComplications.contains(.death) }.count, of: emergencyList.count)
        summary.highComplexityComplicationRate = percentage(highComplexityList.filter(\.hasComplicationFlag).count, of: highComplexityList.count)

        // Neuro-oncology & WHO grade breakdown
        let tumorList = cases.filter(CaseMetrics.isTumor)
        summary.whoGradeBreakdown = WHOGrade.allCases
            .filter { $0 != .notApplicable }
            .map { grade in
                NamedCount(name: grade.rawValue, count: cases.filter { $0.whoGrade == grade }.count)
            }
            .filter { $0.count > 0 }
        summary.pendingPathologyCount = cases.filter(CaseMetrics.isPendingPathology).count
        summary.topMolecularMarkers = Array(
            countBy(\.molecularDiagnosis, in: cases)
                .filter { $0.name != "Unknown" && !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                .prefix(5)
        )

        // Spinal region & instrumentation summary
        let spineList = cases.filter { $0.specialty == .spine || !$0.spinalLevel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        summary.spinalRegionBreakdown = spinalRegions(from: spineList)
        summary.instrumentedSpineCases = spineList.filter {
            !$0.implantsUsed.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }.count
        summary.nonInstrumentedSpineCases = max(0, spineList.count - summary.instrumentedSpineCases)

        // Shunt & CSF diversion statistics
        let shuntList = cases.filter {
            !$0.shuntValve.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || $0.procedureName.localizedCaseInsensitiveContains("shunt")
            || $0.procedureName.localizedCaseInsensitiveContains("EVD")
            || $0.procedureName.localizedCaseInsensitiveContains("ventriculostomy")
        }
        summary.shuntCases = shuntList.count
        summary.shuntCSFLeakCount = shuntList.filter { $0.resolvedComplications.contains(.csfLeak) }.count
        summary.shuntSSICount = shuntList.filter { $0.resolvedComplications.contains(.ssi) }.count
        summary.topShuntValves = Array(
            countBy(\.shuntValve, in: shuntList)
                .filter { $0.name != "Unknown" && !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                .prefix(4)
        )

        // Data completeness & audit readiness
        let tumorWithPath = tumorList.filter { !CaseMetrics.isPendingPathology($0) }.count
        summary.tumorPathologyCompletenessPct = tumorList.isEmpty ? 100 : percentage(tumorWithPath, of: tumorList.count)
        let dueFollowUpCutoff = calendar.date(byAdding: .day, value: -30, to: now) ?? now
        let eligibleForFollowUp = cases.filter { $0.date <= dueFollowUpCutoff }
        let completedFollowUp = eligibleForFollowUp.filter(\.hasFollowUp).count
        summary.followUpCompletenessPct = eligibleForFollowUp.isEmpty ? 100 : percentage(completedFollowUp, of: eligibleForFollowUp.count)
        let withLearningNotes = cases.filter {
            !$0.whatILearned.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !$0.technicalPearls.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !$0.mistakesToAvoid.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }.count
        summary.learningNotesCompletenessPct = percentage(withLearningNotes, of: cases.count)
        summary.auditReadinessScore = (summary.tumorPathologyCompletenessPct + summary.followUpCompletenessPct + summary.learningNotesCompletenessPct) / 3.0

        return summary
    }

    static func analytics(
        from cases: [SurgicalCaseDTO],
        statistics precomputed: StatisticsSummary? = nil,
        now: Date = .now
    ) -> AnalyticsSnapshot {
        let stats = precomputed ?? statistics(from: cases, now: now)
        var snapshot = AnalyticsSnapshot(
            casesPerMonth: monthlyVolume(cases: cases, months: 12, now: now),
            casesPerYear: yearlyVolume(cases: cases),
            operativeHoursPerMonth: monthlyHours(cases: cases, months: 12, now: now),
            averageDurationPerMonth: monthlyAverageDuration(cases: cases, months: 12, now: now),
            byConsultant: Array(countBy(\.consultantName, in: cases).filter { !$0.name.isEmpty }.prefix(12)),
            byDiagnosis: Array(countBy(\.diagnosis, in: cases).filter { !$0.name.isEmpty }.prefix(12)),
            byProcedure: Array(countBy(\.procedureName, in: cases).filter { !$0.name.isEmpty }.prefix(12)),
            byRole: countBy(\.role.rawValue, in: cases),
            byHospital: Array(countBy(\.hospital, in: cases).filter { !$0.name.isEmpty }.prefix(12)),
            bySpecialty: countBy(\.specialty.rawValue, in: cases),
            byUrgency: countBy(\.urgency.rawValue, in: cases),
            byOutcome: outcomeBreakdown(from: cases),
            byWeekday: weekdayBreakdown(from: cases),
            byAgeGroup: ageGroupBreakdown(from: cases),
            equipmentUsage: equipmentUsage(from: cases),
            complexityDistribution: complexityDistribution(from: cases),
            complicationBreakdown: complicationBreakdown(from: cases),
            complicationBreakdownByCategory: complicationCategoryBreakdown(from: cases),
            topTags: tagBreakdown(from: cases),
            heatmap: heatmap(from: cases),
            exposureQualityTrend: monthlyExposureScore(cases: cases, months: 12, now: now)
        )
        snapshot.averageExposureScore = cases.isEmpty
            ? 0
            : cases.map(exposureScore(for:)).reduce(0, +) / Double(cases.count)
        snapshot.autonomyTrend = monthlyAutonomyTrend(cases: cases, months: 12, now: now)
        snapshot.consultantSynergy = consultantSynergyRows(from: cases)
        snapshot.spinalRegionBreakdown = spinalRegions(from: cases)
        snapshot.insightHighlights = insights(from: cases, snapshot: snapshot, stats: stats, now: now)
        return snapshot
    }

    static func filterCases(
        _ cases: [SurgicalCaseDTO],
        window: AnalyticsTimeWindow,
        specialty: Specialty?,
        now: Date = .now
    ) -> [SurgicalCaseDTO] {
        let calendar = Calendar.current
        let filteredByWindow: [SurgicalCaseDTO] = switch window {
        case .last30Days:
            if let start = calendar.date(byAdding: .day, value: -30, to: now) {
                cases.filter { $0.date >= start }
            } else { cases }
        case .last90Days:
            if let start = calendar.date(byAdding: .day, value: -90, to: now) {
                cases.filter { $0.date >= start }
            } else { cases }
        case .thisYear:
            if let interval = calendar.dateInterval(of: .year, for: now) {
                cases.filter { interval.contains($0.date) }
            } else { cases }
        case .allTime:
            cases
        }

        if let specialty {
            return filteredByWindow.filter { $0.specialty == specialty }
        }
        return filteredByWindow
    }

    static func procedureLearningCurve(for procedure: String, in cases: [SurgicalCaseDTO]) -> [ProcedureLearningPoint] {
        let matching = cases
            .filter { $0.procedureName.caseInsensitiveCompare(procedure) == .orderedSame }
            .sorted { $0.date < $1.date }
        return matching.enumerated().map { idx, item in
            ProcedureLearningPoint(
                caseIndex: idx + 1,
                durationMinutes: item.durationMinutes,
                bloodLossML: item.bloodLossML,
                date: item.date
            )
        }
    }

    private static func monthlyAutonomyTrend(cases: [SurgicalCaseDTO], months: Int, now: Date) -> [ChartPoint] {
        let calendar = Calendar.current
        return (0..<months).reversed().compactMap { offset -> ChartPoint? in
            guard let date = calendar.date(byAdding: .month, value: -offset, to: now),
                  let interval = calendar.dateInterval(of: .month, for: date) else { return nil }
            let monthCases = cases.filter { interval.contains($0.date) }
            let pct = monthCases.isEmpty ? 0.0 : percentage(monthCases.filter(CaseMetrics.isIndependent).count, of: monthCases.count)
            return ChartPoint(label: DateFormatting.monthYear.string(from: date), value: pct, date: date)
        }
    }

    private static func consultantSynergyRows(from cases: [SurgicalCaseDTO]) -> [ConsultantSynergyRow] {
        let grouped = Dictionary(grouping: cases.filter { !$0.consultantName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }, by: \.consultantName)
        return grouped.map { name, items in
            let autonomous = items.filter { CaseMetrics.isIndependent($0) || $0.role == .underSupervision }.count
            let assisted = items.filter(CaseMetrics.isAssisted).count
            let observer = items.filter { $0.role == .observer }.count
            let avgScore = items.map(exposureScore(for:)).reduce(0, +) / Double(max(1, items.count))
            return ConsultantSynergyRow(
                consultant: name,
                totalCases: items.count,
                autonomousCount: autonomous,
                assistedCount: assisted,
                observerCount: observer,
                averageExposureScore: avgScore
            )
        }
        .sorted { $0.totalCases > $1.totalCases }
    }

    private static func spinalRegions(from cases: [SurgicalCaseDTO]) -> [NamedCount] {
        var counts: [String: Int] = [
            "CVJ / Occipitocervical": 0,
            "Cervical": 0,
            "Thoracic": 0,
            "Lumbar / Sacral": 0
        ]
        for item in cases {
            let level = item.spinalLevel.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            let proc = item.procedureName.uppercased()
            let combined = "\(level) \(proc)"
            if combined.contains("CVJ") || combined.contains("C0") || combined.contains("C1") || combined.contains("ODONTOID") || combined.contains("FORAMEN MAGNUM") {
                counts["CVJ / Occipitocervical", default: 0] += 1
            } else if level.contains("C") || proc.contains("CERVICAL") || proc.contains("ACDF") {
                counts["Cervical", default: 0] += 1
            } else if level.contains("T") || level.contains("D") || proc.contains("THORACIC") {
                counts["Thoracic", default: 0] += 1
            } else if level.contains("L") || level.contains("S") || proc.contains("LUMBAR") || proc.contains("TLIF") || proc.contains("PLIF") || proc.contains("DISCECTOMY") {
                counts["Lumbar / Sacral", default: 0] += 1
            }
        }
        let order = ["CVJ / Occipitocervical", "Cervical", "Thoracic", "Lumbar / Sacral"]
        return order.map { NamedCount(name: $0, count: counts[$0] ?? 0) }
    }

    static func exposureScore(for dto: SurgicalCaseDTO) -> Double {
        var score = Double(dto.complexityScore)
        if dto.microscopeUsed { score += 1 }
        if dto.neuronavigationUsed { score += 1.5 }
        if dto.neurophysiologyMonitoring { score += 1.5 }
        if dto.endoscopeUsed { score += 0.5 }
        if dto.robotAssisted { score += 1 }
        if dto.urgency == .emergency { score += 0.5 }
        return score
    }

    static func complexityScore(for dto: SurgicalCaseDTO) -> Int {
        var score = 2
        if dto.urgency == .emergency { score += 2 }
        if dto.microscopeUsed { score += 1 }
        if dto.neuronavigationUsed { score += 1 }
        if dto.neurophysiologyMonitoring { score += 1 }
        if dto.robotAssisted { score += 1 }
        if dto.durationMinutes >= 300 { score += 2 }
        else if dto.durationMinutes >= 180 { score += 1 }
        if dto.specialty == .vascular || dto.specialty == .skullBase { score += 1 }
        if dto.age < 18 { score += 1 }
        return min(10, max(1, score))
    }

    private static func monthlyVolume(cases: [SurgicalCaseDTO], months: Int, now: Date) -> [ChartPoint] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"

        return (0..<months).reversed().compactMap { offset -> ChartPoint? in
            guard let date = calendar.date(byAdding: .month, value: -offset, to: now),
                  let interval = calendar.dateInterval(of: .month, for: date) else { return nil }
            let count = cases.filter { interval.contains($0.date) }.count
            return ChartPoint(label: formatter.string(from: date), value: Double(count), date: date)
        }
    }

    private static func yearlyVolume(cases: [SurgicalCaseDTO]) -> [ChartPoint] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: cases) { calendar.component(.year, from: $0.date) }
        return grouped.keys.sorted().map { year in
            ChartPoint(label: "\(year)", value: Double(grouped[year]?.count ?? 0), date: nil)
        }
    }

    private static func monthlyHours(cases: [SurgicalCaseDTO], months: Int, now: Date) -> [ChartPoint] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"

        return (0..<months).reversed().compactMap { offset -> ChartPoint? in
            guard let date = calendar.date(byAdding: .month, value: -offset, to: now),
                  let interval = calendar.dateInterval(of: .month, for: date) else { return nil }
            let minutes = cases.filter { interval.contains($0.date) }.map(\.durationMinutes).reduce(0, +)
            return ChartPoint(label: formatter.string(from: date), value: minutes.minutesAsHours, date: date)
        }
    }

    private static func monthlyAverageDuration(cases: [SurgicalCaseDTO], months: Int, now: Date) -> [ChartPoint] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"

        return (0..<months).reversed().compactMap { offset -> ChartPoint? in
            guard let date = calendar.date(byAdding: .month, value: -offset, to: now),
                  let interval = calendar.dateInterval(of: .month, for: date) else { return nil }
            let monthCases = cases.filter { interval.contains($0.date) }
            let durations = monthCases.map(\.durationMinutes).filter { $0 > 0 }
            let average = durations.isEmpty ? 0 : Double(durations.reduce(0, +)) / Double(durations.count)
            return ChartPoint(label: formatter.string(from: date), value: average, date: date)
        }
    }

    private static func weekdayBreakdown(from cases: [SurgicalCaseDTO]) -> [NamedCount] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        let grouped = Dictionary(grouping: cases) { calendar.component(.weekday, from: $0.date) }
        return grouped.keys.sorted().map { weekday in
            let sampleDate = calendar.date(from: DateComponents(weekday: weekday)) ?? .now
            return NamedCount(name: formatter.string(from: sampleDate), count: grouped[weekday]?.count ?? 0)
        }
    }

    private static func ageGroupBreakdown(from cases: [SurgicalCaseDTO]) -> [NamedCount] {
        var pediatric = 0
        var adult = 0
        var geriatric = 0
        for item in cases {
            if item.age < 18 { pediatric += 1 }
            else if item.age >= 65 { geriatric += 1 }
            else { adult += 1 }
        }
        return [
            NamedCount(name: "Pediatric (<18)", count: pediatric),
            NamedCount(name: "Adult (18-64)", count: adult),
            NamedCount(name: "Geriatric (65+)", count: geriatric)
        ].filter { $0.count > 0 }
    }

    private static func equipmentUsage(from cases: [SurgicalCaseDTO]) -> [NamedCount] {
        guard !cases.isEmpty else { return [] }
        return [
            NamedCount(name: "Microscope", count: cases.filter(\.microscopeUsed).count),
            NamedCount(name: "Neuronavigation", count: cases.filter(\.neuronavigationUsed).count),
            NamedCount(name: "Neurophysiology", count: cases.filter(\.neurophysiologyMonitoring).count),
            NamedCount(name: "Ultrasound", count: cases.filter(\.ultrasoundUsed).count),
            NamedCount(name: "Fluoroscopy", count: cases.filter(\.fluoroscopyUsed).count),
            NamedCount(name: "Endoscope", count: cases.filter(\.endoscopeUsed).count),
            NamedCount(name: "Robot", count: cases.filter(\.robotAssisted).count)
        ]
        .filter { $0.count > 0 }
        .sorted { $0.count > $1.count }
    }

    private static func complexityDistribution(from cases: [SurgicalCaseDTO]) -> [NamedCount] {
        let grouped = Dictionary(grouping: cases, by: \.complexityScore)
        return grouped.keys.sorted().map { score in
            NamedCount(name: "Score \(score)", count: grouped[score]?.count ?? 0)
        }
    }

    private static func outcomeBreakdown(from cases: [SurgicalCaseDTO]) -> [NamedCount] {
        OutcomeDestination.allCases.map { destination in
            NamedCount(
                name: destination.rawValue,
                count: cases.filter { $0.outcome == destination }.count,
                symbol: destination.symbol
            )
        }
        .sorted { $0.count > $1.count }
    }

    private static func complicationBreakdown(from cases: [SurgicalCaseDTO]) -> [NamedCount] {
        ComplicationKind.allCases.map { kind in
            NamedCount(
                name: kind.rawValue,
                count: cases.filter { $0.resolvedComplications.contains(kind) }.count,
                symbol: kind.symbol
            )
        }
        .sorted { $0.count > $1.count }
    }

    private static func complicationCategoryBreakdown(from cases: [SurgicalCaseDTO]) -> [NamedCount] {
        ComplicationCategory.allCases.map { category in
            let count = cases.filter { item in
                item.resolvedComplications.contains { $0.category == category }
            }.count
            return NamedCount(name: category.rawValue, count: count, symbol: category.symbol)
        }
        .sorted { $0.count > $1.count }
    }

    private static func tagBreakdown(from cases: [SurgicalCaseDTO]) -> [NamedCount] {
        var counts: [String: Int] = [:]
        for item in cases {
            for tag in item.tags {
                counts[tag.rawValue, default: 0] += 1
            }
            if item.isStarred {
                counts["Starred", default: 0] += 1
            }
        }
        return counts
            .map { NamedCount(name: $0.key, count: $0.value) }
            .sorted { $0.count > $1.count }
    }

    private static func monthlyExposureScore(cases: [SurgicalCaseDTO], months: Int, now: Date) -> [ChartPoint] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"

        return (0..<months).reversed().compactMap { offset -> ChartPoint? in
            guard let date = calendar.date(byAdding: .month, value: -offset, to: now),
                  let interval = calendar.dateInterval(of: .month, for: date) else { return nil }
            let monthCases = cases.filter { interval.contains($0.date) }
            guard !monthCases.isEmpty else {
                return ChartPoint(label: formatter.string(from: date), value: 0, date: date)
            }
            let average = monthCases.map(exposureScore(for:)).reduce(0, +) / Double(monthCases.count)
            return ChartPoint(label: formatter.string(from: date), value: average, date: date)
        }
    }

    private static func insights(from cases: [SurgicalCaseDTO], snapshot: AnalyticsSnapshot, stats: StatisticsSummary, now: Date) -> [AnalysisInsight] {
        guard !cases.isEmpty else { return [] }

        var insights: [AnalysisInsight] = []

        if let topProcedure = snapshot.byProcedure.first {
            insights.append(AnalysisInsight(
                title: "Most logged procedure",
                detail: "\(topProcedure.name) appears in \(topProcedure.count) cases.",
                symbol: "scalpel",
                tintName: "accent"
            ))
        }

        if stats.casesLast30Days > 0 {
            insights.append(AnalysisInsight(
                title: "Recent activity",
                detail: "\(stats.casesLast30Days) cases in the last 30 days · \(stats.casesLast90Days) in the last 90 days.",
                symbol: "calendar",
                tintName: "teal"
            ))
        }

        insights.append(AnalysisInsight(
            title: "Operative exposure",
            detail: "\(NumberFormatting.percent(stats.independentPercentage)) independent or primary · \(NumberFormatting.percent(stats.scrubbedPercentage)) scrubbed.",
            symbol: "person.3",
            tintName: "orange"
        ))

        if stats.complicationCases > 0 {
            if let topComplication = snapshot.complicationBreakdown.first(where: { $0.count > 0 }) {
                insights.append(AnalysisInsight(
                    title: "Most common complication",
                    detail: "\(topComplication.name) recorded in \(topComplication.count) case\(topComplication.count == 1 ? "" : "s").",
                    symbol: "bandage",
                    tintName: "danger"
                ))
            }
            insights.append(AnalysisInsight(
                title: "Complication rate",
                detail: "\(NumberFormatting.percent(stats.complicationRate)) of cases had complications · mortality \(NumberFormatting.percent(stats.mortalityRate)).",
                symbol: "heart.text.square",
                tintName: "danger"
            ))
        }

        if let busiestDay = snapshot.byWeekday.max(by: { $0.count < $1.count }) {
            insights.append(AnalysisInsight(
                title: "Busiest weekday",
                detail: "Most OT activity falls on \(busiestDay.name) (\(busiestDay.count) cases).",
                symbol: "clock",
                tintName: "indigo"
            ))
        }

        insights.append(AnalysisInsight(
            title: "Technology use",
            detail: "Microscope \(NumberFormatting.percent(stats.microscopeUsageRate)) · Navigation \(NumberFormatting.percent(stats.navigationUsageRate)) · IOM \(NumberFormatting.percent(stats.iomUsageRate)).",
            symbol: "waveform.path.ecg",
            tintName: "purple"
        ))

        insights.append(AnalysisInsight(
            title: "Exposure quality",
            detail: "Average exposure score \(String(format: "%.1f", snapshot.averageExposureScore)) / 10+ based on complexity and adjunct technology.",
            symbol: "gauge.with.dots.needle.33percent",
            tintName: "indigo"
        ))

        return insights
    }

    private static func median(_ values: [Int]) -> Int {
        guard !values.isEmpty else { return 0 }
        let sorted = values.sorted()
        let mid = sorted.count / 2
        if sorted.count.isMultiple(of: 2) {
            return (sorted[mid - 1] + sorted[mid]) / 2
        }
        return sorted[mid]
    }

    private static func percentage(_ part: Int, of total: Int) -> Double {
        guard total > 0 else { return 0 }
        return Double(part) / Double(total) * 100
    }

    private static func heatmap(from cases: [SurgicalCaseDTO]) -> [HeatmapCell] {
        let calendar = Calendar.current
        var grid: [String: Int] = [:]
        for item in cases {
            let weekday = calendar.component(.weekday, from: item.date)
            let hour = calendar.component(.hour, from: item.date)
            let bucketStart = (hour / 3) * 3
            grid["\(weekday)-\(bucketStart)", default: 0] += 1
        }
        var cells: [HeatmapCell] = []
        for weekday in 1...7 {
            for hour in stride(from: 0, through: 21, by: 3) {
                cells.append(HeatmapCell(weekday: weekday, hour: hour, count: grid["\(weekday)-\(hour)"] ?? 0))
            }
        }
        return cells
    }

    private static func countBy(_ keyPath: KeyPath<SurgicalCaseDTO, String>, in cases: [SurgicalCaseDTO]) -> [NamedCount] {
        let grouped = Dictionary(grouping: cases, by: { $0[keyPath: keyPath] })
        return grouped
            .map { NamedCount(name: $0.key.isEmpty ? "Unknown" : $0.key, count: $0.value.count) }
            .sorted { $0.count > $1.count }
    }

    private static func mode(of values: [String]) -> String? {
        let filtered = values.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        guard !filtered.isEmpty else { return nil }
        return Dictionary(grouping: filtered, by: { $0 })
            .max(by: { $0.value.count < $1.value.count })?
            .key
    }
}

private extension Int {
    var minutesAsHours: Double { Double(self) / 60.0 }
}
