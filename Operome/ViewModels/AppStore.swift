import Foundation
import Observation
import SwiftData

@Observable
@MainActor
final class AppStore {
    var cases: [SurgicalCaseDTO] = []
    var consultants: [ConsultantDTO] = []
    var procedures: [ProcedureDTO] = []
    var preferences: ResidentPreferences = .init()
    var errorMessage: String?
    var selectedTab: AppTab = .dashboard

    private let repository: CaseRepositoryProtocol
    private var cachedDashboard: DashboardMetrics?
    private var cachedStatistics: StatisticsSummary?
    private var cachedAnalytics: AnalyticsSnapshot?

    init(repository: CaseRepositoryProtocol) {
        self.repository = repository
    }

    func refresh() async {
        do {
            async let fetchedCases = repository.fetchAllCases()
            async let fetchedConsultants = repository.fetchConsultants()
            async let fetchedProcedures = repository.fetchProcedures()
            async let fetchedPreferences = repository.fetchPreferences()
            cases = try await fetchedCases
            consultants = try await fetchedConsultants
            procedures = try await fetchedProcedures
            preferences = try await fetchedPreferences
            invalidateAnalyticsCache()
            errorMessage = nil
            await refreshNotifications()
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func savePreferences(_ updated: ResidentPreferences) async {
        do {
            try await repository.savePreferences(updated)
            preferences = updated
            await refreshNotifications()
            Haptics.success()
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func save(_ dto: SurgicalCaseDTO) async -> Bool {
        var mutable = dto
        mutable.complexityScore = AnalyticsEngine.complexityScore(for: mutable)
        mutable.updatedAt = .now
        do {
            try await repository.saveCase(mutable)
            upsertCase(mutable)
            await refreshConsultantsAndProcedures()
            await refreshNotifications()
            Haptics.success()
            return true
        } catch {
            presentError(error.localizedDescription)
            return false
        }
    }

    func delete(id: UUID) async {
        do {
            try await repository.deleteCase(id: id)
            removeCase(id: id)
            await refreshNotifications()
            Haptics.medium()
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func duplicate(_ dto: SurgicalCaseDTO) async {
        var copy = dto
        copy.id = UUID()
        copy.date = .now
        copy.caseNumber = ""
        copy.uhid = ""
        copy.patientInitials = ""
        copy.createdAt = .now
        copy.updatedAt = .now
        await save(copy)
    }

    func search(_ query: CaseSearchQuery) -> [SurgicalCaseDTO] {
        CaseSearchFilter.filter(cases, query: query)
    }

    func saveConsultant(name: String, hospital: String = "") async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if consultants.contains(where: { $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            return
        }
        let dto = ConsultantDTO(
            id: UUID(),
            name: trimmed,
            hospital: hospital,
            specialtyNote: "",
            isCustom: true,
            useCount: 0,
            lastUsedAt: nil
        )
        do {
            try await repository.saveConsultant(dto)
            consultants.append(dto)
            consultants.sort { lhs, rhs in
                if lhs.useCount == rhs.useCount {
                    return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
                }
                return lhs.useCount > rhs.useCount
            }
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func deleteConsultant(id: UUID) async {
        do {
            try await repository.deleteConsultant(id: id)
            consultants.removeAll { $0.id == id }
            Haptics.medium()
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func saveProcedure(name: String, category: Specialty) async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if procedures.contains(where: { $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            return
        }
        let dto = ProcedureDTO(
            id: UUID(),
            name: trimmed,
            category: category,
            aliases: [],
            isFavorite: false,
            isCustom: true,
            useCount: 0,
            lastUsedAt: nil
        )
        do {
            try await repository.saveProcedure(dto)
            procedures.append(dto)
            procedures = ProcedureSorting.sortedDTOs(procedures)
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func updateProcedure(_ procedure: ProcedureDTO, name: String, category: Specialty) async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if procedures.contains(where: {
            $0.id != procedure.id && $0.name.caseInsensitiveCompare(trimmed) == .orderedSame
        }) {
            presentError("A procedure with this name already exists.")
            return
        }

        var updated = procedure
        updated.name = trimmed
        updated.category = category
        do {
            try await repository.saveProcedure(updated)
            if let index = procedures.firstIndex(where: { $0.id == updated.id }) {
                procedures[index] = updated
            }
            sortProceduresInPlace()
            Haptics.success()
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func deleteProcedure(id: UUID) async {
        do {
            try await repository.deleteProcedure(id: id)
            procedures.removeAll { $0.id == id }
            Haptics.medium()
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func toggleFavoriteProcedure(_ procedure: ProcedureDTO) async {
        var updated = procedure
        updated.isFavorite.toggle()
        do {
            try await repository.saveProcedure(updated)
            if let index = procedures.firstIndex(where: { $0.id == updated.id }) {
                procedures[index] = updated
            }
            sortProceduresInPlace()
            Haptics.light()
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func restoreBackup(from url: URL, mode: BackupRestoreMode) async -> Bool {
        do {
            let payload = try await BackupService.decodeBackup(from: url)
            try BackupService.validate(payload)
            let snapshot = try await repository.snapshotForRollback()
            do {
                try await repository.restoreBackup(
                    cases: payload.cases,
                    consultants: payload.consultants,
                    procedures: payload.procedures,
                    preferences: payload.preferences,
                    mode: mode
                )
            } catch {
                try? await repository.applySnapshot(snapshot)
                presentError("Restore failed and was rolled back. \(error.localizedDescription)")
                return false
            }
            await refresh()
            Haptics.success()
            return true
        } catch {
            presentError(error.localizedDescription)
            return false
        }
    }

    func previewBackup(from url: URL) async throws -> BackupPreview {
        try await BackupService.previewBackup(from: url)
    }

    func presentError(_ message: String) {
        errorMessage = message
    }

    func clearError() {
        errorMessage = nil
    }

    var dashboardMetrics: DashboardMetrics {
        if let cachedDashboard { return cachedDashboard }
        let metrics = AnalyticsEngine.dashboard(from: cases)
        cachedDashboard = metrics
        return metrics
    }

    var statistics: StatisticsSummary {
        if let cachedStatistics { return cachedStatistics }
        let summary = AnalyticsEngine.statistics(from: cases)
        cachedStatistics = summary
        return summary
    }

    var analytics: AnalyticsSnapshot {
        if let cachedAnalytics { return cachedAnalytics }
        let snapshot = AnalyticsEngine.analytics(from: cases, statistics: statistics)
        cachedAnalytics = snapshot
        return snapshot
    }

    var recentConsultants: [String] {
        Array(
            consultants
                .sorted { ($0.lastUsedAt ?? .distantPast) > ($1.lastUsedAt ?? .distantPast) }
                .prefix(6)
                .map(\.name)
        )
    }

    var recentProcedures: [String] {
        Array(
            procedures
                .sorted { ($0.lastUsedAt ?? .distantPast) > ($1.lastUsedAt ?? .distantPast) }
                .prefix(8)
                .map(\.name)
        )
    }

    func caseByID(_ id: UUID) -> SurgicalCaseDTO? {
        cases.first { $0.id == id }
    }

    func nextCaseNumberSuggestion() -> String {
        let year = Calendar.current.component(.year, from: .now)
        return String(format: "NS-%d-%03d", year, cases.count + 1)
    }

    func hasCaseLogged(on date: Date = .now) -> Bool {
        let calendar = Calendar.current
        return cases.contains { calendar.isDate($0.date, inSameDayAs: date) }
    }

    func refreshNotifications() async {
        await NotificationService.refreshReminders(
            preferences: preferences,
            hasCaseLoggedToday: hasCaseLogged()
        )
    }

    private func upsertCase(_ dto: SurgicalCaseDTO) {
        if let index = cases.firstIndex(where: { $0.id == dto.id }) {
            cases[index] = dto
        } else {
            cases.insert(dto, at: 0)
            cases.sort { $0.date > $1.date }
        }
        invalidateAnalyticsCache()
    }

    private func removeCase(id: UUID) {
        cases.removeAll { $0.id == id }
        invalidateAnalyticsCache()
    }

    private func invalidateAnalyticsCache() {
        cachedDashboard = nil
        cachedStatistics = nil
        cachedAnalytics = nil
    }

    private func refreshConsultantsAndProcedures() async {
        do {
            async let fetchedConsultants = repository.fetchConsultants()
            async let fetchedProcedures = repository.fetchProcedures()
            consultants = try await fetchedConsultants
            procedures = try await fetchedProcedures
        } catch {
            presentError(error.localizedDescription)
        }
    }

    private func sortProceduresInPlace() {
        procedures = ProcedureSorting.sortedDTOs(procedures)
    }
}

enum AppTab: String, CaseIterable, Identifiable {
    case dashboard
    case timeline
    case analytics
    case search
    case more

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dashboard: return "Home"
        case .timeline: return "Timeline"
        case .analytics: return "Analytics"
        case .search: return "Search"
        case .more: return "More"
        }
    }

    var symbol: String {
        switch self {
        case .dashboard: return "house"
        case .timeline: return "clock"
        case .analytics: return "chart.bar"
        case .search: return "magnifyingglass"
        case .more: return "ellipsis"
        }
    }
}
