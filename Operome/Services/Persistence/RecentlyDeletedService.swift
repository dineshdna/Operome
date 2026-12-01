import Foundation

struct DeletedCaseEntry: Identifiable, Codable, Sendable {
    var id: UUID { caseDTO.id }
    let caseDTO: SurgicalCaseDTO
    let deletedAt: Date
}

enum RecentlyDeletedService {
    private static let fileName = "OperomeRecentlyDeleted.json"
    private static let retentionDays = 30

    static func loadAll(now: Date = .now) -> [DeletedCaseEntry] {
        guard let data = try? Data(contentsOf: fileURL) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = (try? decoder.decode([DeletedCaseEntry].self, from: data)) ?? []
        let cutoff = Calendar.current.date(byAdding: .day, value: -retentionDays, to: now) ?? .distantPast
        let valid = decoded.filter { $0.deletedAt >= cutoff }.sorted { $0.deletedAt > $1.deletedAt }
        if valid.count != decoded.count {
            save(valid)
        }
        return valid
    }

    static func moveToTrash(_ item: SurgicalCaseDTO) {
        var current = loadAll()
        current.removeAll { $0.id == item.id }
        current.insert(DeletedCaseEntry(caseDTO: item, deletedAt: .now), at: 0)
        save(current)
    }

    static func remove(id: UUID) -> SurgicalCaseDTO? {
        var current = loadAll()
        guard let index = current.firstIndex(where: { $0.id == id }) else { return nil }
        let removed = current.remove(at: index)
        save(current)
        return removed.caseDTO
    }

    static func emptyTrash() {
        save([])
    }

    private static func save(_ entries: [DeletedCaseEntry]) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(entries) else { return }
        try? data.write(to: fileURL, options: [.atomic, .completeFileProtection])
    }

    private static var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(fileName)
    }
}
