import Foundation
import Observation

@Observable
@MainActor
final class SearchViewModel {
    var text = ""
    var dateFrom: Date?
    var dateTo: Date?
    var hospital = ""
    var procedure = ""
    var consultant = ""
    var specialty: Specialty?
    var role: SurgicalRole?
    var urgency: CaseUrgency?
    var hasComplications: Bool?
    var starredOnly = false
    var pendingPathologyOnly = false
    var pendingFollowUpOnly = false
    var whoGrade: WHOGrade?
    var equipment: EquipmentFilter?
    var results: [SurgicalCaseDTO] = []

    private var searchTask: Task<Void, Never>?

    var query: CaseSearchQuery {
        CaseSearchQuery(
            text: text,
            dateFrom: dateFrom,
            dateTo: dateTo,
            hospital: hospital.isEmpty ? nil : hospital,
            procedure: procedure.isEmpty ? nil : procedure,
            consultant: consultant.isEmpty ? nil : consultant,
            specialty: specialty,
            role: role,
            urgency: urgency,
            hasComplications: hasComplications,
            starredOnly: starredOnly,
            pendingPathologyOnly: pendingPathologyOnly,
            pendingFollowUpOnly: pendingFollowUpOnly,
            whoGrade: whoGrade,
            equipment: equipment
        )
    }

    var hasActiveFilters: Bool {
        dateFrom != nil
            || dateTo != nil
            || !hospital.isEmpty
            || !procedure.isEmpty
            || !consultant.isEmpty
            || specialty != nil
            || role != nil
            || urgency != nil
            || hasComplications != nil
            || starredOnly
            || pendingPathologyOnly
            || pendingFollowUpOnly
            || whoGrade != nil
            || equipment != nil
    }

    func clearFilters() {
        dateFrom = nil
        dateTo = nil
        hospital = ""
        procedure = ""
        consultant = ""
        specialty = nil
        role = nil
        urgency = nil
        hasComplications = nil
        starredOnly = false
        pendingPathologyOnly = false
        pendingFollowUpOnly = false
        whoGrade = nil
        equipment = nil
    }

    func run(using store: AppStore) {
        searchTask?.cancel()
        searchTask = Task {
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            results = store.search(query)
        }
    }

    func runImmediately(using store: AppStore) {
        searchTask?.cancel()
        results = store.search(query)
    }
}

@Observable
@MainActor
final class ExportViewModel {
    var dateFrom: Date?
    var dateTo: Date?
    var hospital = ""
    var specialty: Specialty?
    var role: SurgicalRole?
    var urgency: CaseUrgency?
    var format: ExportFormat = .pdf
    var preset: AccreditationPreset = .standard
    var includeLearningNotes = true
    var includeOutcomes = true
    var redactPatientIDs = true
    var isExporting = false
    var exportedURL: URL?
    var errorMessage: String?

    enum AccreditationPreset: String, CaseIterable, Identifiable {
        case standard = "Standard"
        case acgme = "ACGME Case Log"
        case nmcThesis = "NMC / MCh / DNB"
        case eLogbook = "eLogbook"

        var id: String { rawValue }
    }

    enum ExportFormat: String, CaseIterable, Identifiable {
        case pdf = "PDF"
        case csv = "CSV"
        case excel = "Excel"

        var id: String { rawValue }

        var title: String { rawValue }

        var subtitle: String {
            switch self {
            case .pdf: return "Printable logbook with resident header"
            case .csv: return "Spreadsheet-friendly raw data"
            case .excel: return "CSV with Excel UTF-8 BOM"
            }
        }

        var symbol: String {
            switch self {
            case .pdf: return "doc.richtext"
            case .csv: return "tablecells"
            case .excel: return "tablecells.badge.ellipsis"
            }
        }
    }

    enum RangePreset: String, CaseIterable, Identifiable {
        case allCases = "All Cases"
        case thisYear = "This Year"
        case last12Months = "Last 12 Months"
        case custom = "Custom"

        var id: String { rawValue }
    }

    var rangePreset: RangePreset = .allCases

    func filteredCases(from cases: [SurgicalCaseDTO]) -> [SurgicalCaseDTO] {
        cases.filter { item in
            if !DateRangeFilter.contains(item.date, from: dateFrom, to: dateTo) { return false }
            if !hospital.isEmpty, !item.hospital.localizedCaseInsensitiveContains(hospital) { return false }
            if let specialty, item.specialty != specialty { return false }
            if let role, item.role != role { return false }
            if let urgency, item.urgency != urgency { return false }
            return true
        }
        .sorted { $0.date > $1.date }
    }

    func filteredCount(from cases: [SurgicalCaseDTO]) -> Int {
        filteredCases(from: cases).count
    }

    var rangeSummary: String {
        switch rangePreset {
        case .allCases:
            return "All logged cases"
        case .thisYear:
            return "Cases from \(Calendar.current.component(.year, from: .now))"
        case .last12Months:
            return "Cases from the last 12 months"
        case .custom:
            if dateFrom == nil && dateTo == nil {
                return "All logged cases"
            }
            var parts: [String] = []
            if let dateFrom {
                parts.append("from \(DateFormatting.medium.string(from: dateFrom))")
            }
            if let dateTo {
                parts.append("through \(DateFormatting.medium.string(from: dateTo))")
            }
            return parts.joined(separator: " ")
        }
    }

    var hasAdvancedFilters: Bool {
        !hospital.isEmpty || specialty != nil || role != nil || urgency != nil
            || (rangePreset == .custom && (dateFrom != nil || dateTo != nil))
    }

    func applyPreset(_ preset: RangePreset, now: Date = .now) {
        rangePreset = preset
        let calendar = Calendar.current

        switch preset {
        case .allCases:
            dateFrom = nil
            dateTo = nil
        case .thisYear:
            if let interval = calendar.dateInterval(of: .year, for: now) {
                dateFrom = interval.start
                dateTo = now
            }
        case .last12Months:
            dateFrom = calendar.date(byAdding: .month, value: -12, to: now)
            dateTo = now
        case .custom:
            break
        }
    }

    func exportButtonTitle(caseCount: Int) -> String {
        if caseCount == 0 {
            return "No Cases to Export"
        }
        return "Share \(caseCount) Cases as \(format.title)"
    }
}
