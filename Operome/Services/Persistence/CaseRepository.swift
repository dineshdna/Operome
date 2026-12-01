import Foundation
import SwiftData

@ModelActor
actor BackgroundCaseActor {
    func fetchAllCases() throws -> [SurgicalCaseDTO] {
        let descriptor = FetchDescriptor<SurgicalCase>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        return try modelContext.fetch(descriptor).map(CaseDTOMapper.dto)
    }

    func fetchCases(offset: Int, limit: Int) throws -> [SurgicalCaseDTO] {
        var descriptor = FetchDescriptor<SurgicalCase>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        descriptor.fetchOffset = max(0, offset)
        descriptor.fetchLimit = max(1, limit)
        return try modelContext.fetch(descriptor).map(CaseDTOMapper.dto)
    }
}

@MainActor
final class SwiftDataCaseRepository: CaseRepositoryProtocol {
    private let modelContext: ModelContext
    private let backgroundActor: BackgroundCaseActor

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.backgroundActor = BackgroundCaseActor(modelContainer: modelContext.container)
    }

    // MARK: - Cases

    func fetchAllCases() async throws -> [SurgicalCaseDTO] {
        try await backgroundActor.fetchAllCases()
    }

    func fetchCases(offset: Int, limit: Int) async throws -> [SurgicalCaseDTO] {
        try await backgroundActor.fetchCases(offset: offset, limit: limit)
    }

    func saveCase(_ dto: SurgicalCaseDTO) async throws {
        let descriptor = FetchDescriptor<SurgicalCase>(
            predicate: #Predicate { $0.id == dto.id }
        )
        if let existing = try modelContext.fetch(descriptor).first {
            CaseDTOMapper.apply(dto, to: existing)
            existing.touch()
        } else {
            modelContext.insert(CaseDTOMapper.model(from: dto))
        }
        try modelContext.save()
        try recomputeUsageCounts()
    }

    func deleteCase(id: UUID) async throws {
        let descriptor = FetchDescriptor<SurgicalCase>(
            predicate: #Predicate { $0.id == id }
        )
        if let existing = try modelContext.fetch(descriptor).first {
            modelContext.delete(existing)
            try modelContext.save()
            try recomputeUsageCounts()
        }
    }

    func deleteAllCases() async throws {
        let existing = try modelContext.fetch(FetchDescriptor<SurgicalCase>())
        for item in existing {
            modelContext.delete(item)
        }
        try modelContext.save()
        try recomputeUsageCounts()
    }

    // MARK: - Consultants

    func fetchConsultants() async throws -> [ConsultantDTO] {
        let descriptor = FetchDescriptor<Consultant>(
            sortBy: [
                SortDescriptor(\.useCount, order: .reverse),
                SortDescriptor(\.name)
            ]
        )
        return try modelContext.fetch(descriptor).map(CatalogDTOMapper.dto)
    }

    func saveConsultant(_ dto: ConsultantDTO) async throws {
        let descriptor = FetchDescriptor<Consultant>(
            predicate: #Predicate { $0.id == dto.id }
        )
        if let existing = try modelContext.fetch(descriptor).first {
            existing.name = dto.name
            existing.hospital = dto.hospital
            existing.specialtyNote = dto.specialtyNote
            existing.isCustom = dto.isCustom
            existing.useCount = dto.useCount
            existing.lastUsedAt = dto.lastUsedAt
        } else {
            modelContext.insert(CatalogDTOMapper.model(from: dto))
        }
        try modelContext.save()
    }

    func deleteConsultant(id: UUID) async throws {
        let descriptor = FetchDescriptor<Consultant>(
            predicate: #Predicate { $0.id == id }
        )
        if let existing = try modelContext.fetch(descriptor).first {
            modelContext.delete(existing)
            try modelContext.save()
        }
    }

    // MARK: - Procedures

    func fetchProcedures() async throws -> [ProcedureDTO] {
        let descriptor = FetchDescriptor<ProcedureTemplate>(
            sortBy: [
                SortDescriptor(\.useCount, order: .reverse),
                SortDescriptor(\.name)
            ]
        )
        return ProcedureSorting.sortedTemplates(try modelContext.fetch(descriptor)).map(CatalogDTOMapper.dto)
    }

    func saveProcedure(_ dto: ProcedureDTO) async throws {
        let descriptor = FetchDescriptor<ProcedureTemplate>(
            predicate: #Predicate { $0.id == dto.id }
        )
        if let existing = try modelContext.fetch(descriptor).first {
            existing.name = dto.name
            existing.category = dto.category
            existing.aliases = dto.aliases
            existing.isFavorite = dto.isFavorite
            existing.isCustom = dto.isCustom
            existing.useCount = dto.useCount
            existing.lastUsedAt = dto.lastUsedAt
        } else {
            modelContext.insert(CatalogDTOMapper.model(from: dto))
        }
        try modelContext.save()
    }

    func deleteProcedure(id: UUID) async throws {
        let descriptor = FetchDescriptor<ProcedureTemplate>(
            predicate: #Predicate { $0.id == id }
        )
        if let existing = try modelContext.fetch(descriptor).first {
            modelContext.delete(existing)
            try modelContext.save()
        }
    }

    // MARK: - Preferences

    func fetchPreferences() async throws -> ResidentPreferences {
        let descriptor = FetchDescriptor<AppPreferences>()
        if let prefs = try modelContext.fetch(descriptor).first {
            return prefs.residentPreferences
        }
        let prefs = AppPreferences()
        modelContext.insert(prefs)
        try modelContext.save()
        return prefs.residentPreferences
    }

    func savePreferences(_ preferences: ResidentPreferences) async throws {
        let descriptor = FetchDescriptor<AppPreferences>()
        let existing = try modelContext.fetch(descriptor).first
        let prefs = existing ?? AppPreferences()
        if existing == nil {
            modelContext.insert(prefs)
        }
        prefs.apply(preferences)
        try modelContext.save()
    }

    func restoreBackup(
        cases backupCases: [SurgicalCaseDTO],
        consultants backupConsultants: [ConsultantDTO],
        procedures backupProcedures: [ProcedureDTO],
        preferences backupPreferences: ResidentPreferences?,
        mode: BackupRestoreMode
    ) async throws {
        if mode == .replace {
            let existingCases = try modelContext.fetch(FetchDescriptor<SurgicalCase>())
            existingCases.forEach { modelContext.delete($0) }

            let existingConsultants = try modelContext.fetch(FetchDescriptor<Consultant>())
            existingConsultants.forEach { modelContext.delete($0) }

            let existingProcedures = try modelContext.fetch(FetchDescriptor<ProcedureTemplate>())
            existingProcedures.forEach { modelContext.delete($0) }

            for dto in backupCases {
                modelContext.insert(CaseDTOMapper.model(from: dto))
            }
            for dto in backupConsultants {
                modelContext.insert(CatalogDTOMapper.model(from: dto))
            }
            for dto in backupProcedures {
                modelContext.insert(CatalogDTOMapper.model(from: dto))
            }
        } else {
            let existingCaseIDs = Set(try modelContext.fetch(FetchDescriptor<SurgicalCase>()).map(\.id))
            for dto in backupCases where !existingCaseIDs.contains(dto.id) {
                modelContext.insert(CaseDTOMapper.model(from: dto))
            }

            let existingConsultantIDs = Set(try modelContext.fetch(FetchDescriptor<Consultant>()).map(\.id))
            for dto in backupConsultants where !existingConsultantIDs.contains(dto.id) {
                modelContext.insert(CatalogDTOMapper.model(from: dto))
            }

            let existingProcedureIDs = Set(try modelContext.fetch(FetchDescriptor<ProcedureTemplate>()).map(\.id))
            for dto in backupProcedures where !existingProcedureIDs.contains(dto.id) {
                modelContext.insert(CatalogDTOMapper.model(from: dto))
            }
        }

        if let backupPreferences {
            try await savePreferences(backupPreferences)
        }

        try modelContext.save()
        try recomputeUsageCounts()
    }

    func snapshotForRollback() async throws -> BackupSnapshot {
        BackupSnapshot(
            cases: try await fetchAllCases(),
            consultants: try await fetchConsultants(),
            procedures: try await fetchProcedures(),
            preferences: try await fetchPreferences()
        )
    }

    func applySnapshot(_ snapshot: BackupSnapshot) async throws {
        try await restoreBackup(
            cases: snapshot.cases,
            consultants: snapshot.consultants,
            procedures: snapshot.procedures,
            preferences: snapshot.preferences,
            mode: .replace
        )
    }

    private func recomputeUsageCounts() throws {
        let cases = try modelContext.fetch(FetchDescriptor<SurgicalCase>())

        var consultantUsage: [String: (count: Int, lastUsed: Date)] = [:]
        var procedureUsage: [String: (count: Int, lastUsed: Date, specialty: Specialty)] = [:]

        for item in cases {
            let consultantName = item.consultantName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !consultantName.isEmpty {
                var entry = consultantUsage[consultantName, default: (0, .distantPast)]
                entry.count += 1
                if item.date > entry.lastUsed { entry.lastUsed = item.date }
                consultantUsage[consultantName] = entry
            }

            let procedureName = item.procedureName.trimmingCharacters(in: .whitespacesAndNewlines)
            if !procedureName.isEmpty {
                var entry = procedureUsage[procedureName, default: (0, .distantPast, item.specialty)]
                entry.count += 1
                if item.date > entry.lastUsed { entry.lastUsed = item.date }
                procedureUsage[procedureName] = entry
            }
        }

        let consultants = try modelContext.fetch(FetchDescriptor<Consultant>())
        for consultant in consultants {
            if let usage = consultantUsage[consultant.name] {
                consultant.useCount = usage.count
                consultant.lastUsedAt = usage.lastUsed
            } else {
                consultant.useCount = 0
                consultant.lastUsedAt = nil
            }
        }

        let procedures = try modelContext.fetch(FetchDescriptor<ProcedureTemplate>())
        var knownProcedureNames = Set(procedures.map(\.name))
        for procedure in procedures {
            if let usage = procedureUsage[procedure.name] {
                procedure.useCount = usage.count
                procedure.lastUsedAt = usage.lastUsed
            } else {
                procedure.useCount = 0
                procedure.lastUsedAt = nil
            }
        }

        for (name, usage) in procedureUsage where !knownProcedureNames.contains(name) {
            modelContext.insert(
                ProcedureTemplate(
                    name: name,
                    category: usage.specialty,
                    isCustom: true,
                    useCount: usage.count,
                    lastUsedAt: usage.lastUsed
                )
            )
            knownProcedureNames.insert(name)
        }

        try modelContext.save()
    }
}
