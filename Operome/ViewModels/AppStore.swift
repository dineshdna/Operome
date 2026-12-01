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
    var pendingHandoverCases: [HandoverOutboxCase] = []
    var recentlyDeletedCases: [DeletedCaseEntry] = RecentlyDeletedService.loadAll()
    var handoverAccountEmail: String? = HandoverOutboxService.currentSession?.userEmail
    var handoverSyncError: String?
    var isLoading = true
    var toastMessage: String?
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
            recentlyDeletedCases = RecentlyDeletedService.loadAll()
            isLoading = false
            invalidateAnalyticsCache()
            await refreshHandoverOutbox()
            errorMessage = nil
            await refreshNotifications()
        } catch {
            isLoading = false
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

    @discardableResult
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
            if let existing = caseByID(id) {
                RecentlyDeletedService.moveToTrash(existing)
                recentlyDeletedCases = RecentlyDeletedService.loadAll()
            }
            try await repository.deleteCase(id: id)
            removeCase(id: id)
            await refreshNotifications()
            Haptics.medium()
            showToast("Moved to Recently Deleted")
        } catch {
            presentError(error.localizedDescription)
        }
    }

    func restoreDeletedCase(id: UUID) async {
        guard let restored = RecentlyDeletedService.remove(id: id) else { return }
        recentlyDeletedCases = RecentlyDeletedService.loadAll()
        _ = await save(restored)
        showToast("Case restored")
    }

    func purgeDeletedCase(id: UUID) {
        _ = RecentlyDeletedService.remove(id: id)
        AttachmentStorageService.deleteAll(for: id)
        recentlyDeletedCases = RecentlyDeletedService.loadAll()
        Haptics.medium()
    }

    func emptyRecentlyDeleted() {
        for entry in recentlyDeletedCases {
            AttachmentStorageService.deleteAll(for: entry.id)
        }
        RecentlyDeletedService.emptyTrash()
        recentlyDeletedCases = []
        Haptics.medium()
    }

    func deleteAllCases() async {
        do {
            try await repository.deleteAllCases()
            AttachmentStorageService.deleteAllAttachments()
            cases = []
            invalidateAnalyticsCache()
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

    func mergeProcedures(canonicalName: String, duplicateNames: [String]) async {
        let lowerDupes = Set(duplicateNames.map { $0.lowercased() })
        for item in cases where lowerDupes.contains(item.procedureName.lowercased()) {
            var updated = item
            updated.procedureName = canonicalName
            _ = await save(updated)
        }
        for proc in procedures where lowerDupes.contains(proc.name.lowercased()) {
            await deleteProcedure(id: proc.id)
        }
        await refresh()
        Haptics.success()
    }

    func mergeConsultants(canonicalName: String, duplicateNames: [String]) async {
        let lowerDupes = Set(duplicateNames.map { $0.lowercased() })
        for item in cases where lowerDupes.contains(item.consultantName.lowercased()) {
            var updated = item
            updated.consultantName = canonicalName
            _ = await save(updated)
        }
        for consultant in consultants where lowerDupes.contains(consultant.name.lowercased()) {
            await deleteConsultant(id: consultant.id)
        }
        await refresh()
        Haptics.success()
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

    func restoreBackup(from url: URL, mode: BackupRestoreMode, passphrase: String? = nil) async -> Bool {
        do {
            let payload = try await BackupService.decodeBackup(from: url, passphrase: passphrase)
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
            showToast("Backup restored")
            return true
        } catch {
            presentError(error.localizedDescription)
            return false
        }
    }

    func previewBackup(from url: URL, passphrase: String? = nil) async throws -> BackupPreview {
        try await BackupService.previewBackup(from: url, passphrase: passphrase)
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task {
            try? await Task.sleep(for: .seconds(2.4))
            if toastMessage == message {
                toastMessage = nil
            }
        }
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

    var pendingPathologyCases: [SurgicalCaseDTO] {
        cases.filter { CaseMetrics.isPendingPathology($0) }
    }

    var pendingFollowUpCases: [SurgicalCaseDTO] {
        cases.filter { CaseMetrics.isPendingFollowUp($0) }
    }

    var recentCases: [SurgicalCaseDTO] {
        Array(cases.prefix(4))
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
            hasCaseLoggedToday: hasCaseLogged(),
            cases: cases
        )
    }

    func refreshHandoverOutbox() async {
        handoverAccountEmail = HandoverOutboxService.currentSession?.userEmail
        guard HandoverOutboxService.currentSession != nil else {
            pendingHandoverCases = []
            handoverSyncError = nil
            return
        }
        do {
            pendingHandoverCases = try await HandoverOutboxService.fetchPendingCases()
            handoverSyncError = nil
        } catch {
            handoverSyncError = error.localizedDescription
        }
    }

    func signInToHandover(email: String, password: String) async -> Bool {
        do {
            let session = try await HandoverOutboxService.signIn(email: email, password: password)
            handoverAccountEmail = session.userEmail
            handoverSyncError = nil
            await refreshHandoverOutbox()
            Haptics.success()
            return true
        } catch {
            handoverSyncError = error.localizedDescription
            return false
        }
    }

    func signOutFromHandover() {
        HandoverOutboxService.signOut()
        handoverAccountEmail = nil
        pendingHandoverCases = []
        handoverSyncError = nil
        Haptics.medium()
    }

    func draftFromHandover(_ item: HandoverOutboxCase) -> SurgicalCaseDTO {
        HandoverOutboxService.makeDraft(
            from: item,
            defaultHospital: preferences.defaultHospital,
            procedures: procedures,
            caseNumberSuggestion: nextCaseNumberSuggestion()
        )
    }

    func markHandoverCaseImported(_ id: UUID) {
        HandoverOutboxService.markImported(id)
        pendingHandoverCases.removeAll { $0.id == id }
    }

    func dismissHandoverCase(_ id: UUID) {
        HandoverOutboxService.dismiss(id)
        pendingHandoverCases.removeAll { $0.id == id }
        Haptics.light()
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
    case statistics
    case search

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dashboard: return "Home"
        case .timeline: return "Timeline"
        case .analytics: return "Analytics"
        case .statistics: return "Statistics"
        case .search: return "Search"
        }
    }

    var symbol: String {
        switch self {
        case .dashboard: return "house"
        case .timeline: return "clock"
        case .analytics: return "chart.bar"
        case .statistics: return "chart.pie"
        case .search: return "magnifyingglass"
        }
    }
}
