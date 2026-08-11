import Foundation
import SwiftData

enum StoreOpenError: LocalizedError {
    case openFailed(underlying: Error)

    var errorDescription: String? {
        switch self {
        case .openFailed(let underlying):
            return "Operome could not open its local database. You can export the raw store files for recovery before resetting.\n\n\(underlying.localizedDescription)"
        }
    }
}

enum OperomeModelContainer {
    static let schema = Schema(versionedSchema: OperomeSchemaV1.self)

    /// Legacy no-op — migrations are handled by `OperomeMigrationPlan` instead of destructive resets.
    static func prepareStore() {}

    static func make() throws -> ModelContainer {
        let configuration = makeConfiguration()
        do {
            return try ModelContainer(
                for: schema,
                migrationPlan: OperomeMigrationPlan.self,
                configurations: [configuration]
            )
        } catch {
            throw StoreOpenError.openFailed(underlying: error)
        }
    }

    static func makeConfiguration() -> ModelConfiguration {
        ModelConfiguration(
            "Operome",
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true,
            groupContainer: .none,
            cloudKitDatabase: .none
        )
    }

    /// Copies the SwiftData store bundle to a shareable folder before a destructive reset.
    static func exportStoreFilesForRecovery() throws -> URL {
        let configuration = makeConfiguration()
        let fileManager = FileManager.default
        let destination = fileManager.temporaryDirectory
            .appendingPathComponent("OperomeStoreRecovery_\(Int(Date().timeIntervalSince1970))", isDirectory: true)
        try fileManager.createDirectory(at: destination, withIntermediateDirectories: true)

        let sources = [
            configuration.url,
            configuration.url.appendingPathExtension("wal"),
            configuration.url.appendingPathExtension("shm")
        ]
        for source in sources where fileManager.fileExists(atPath: source.path) {
            try fileManager.copyItem(at: source, to: destination.appendingPathComponent(source.lastPathComponent))
        }
        return destination
    }

    static func resetStoreFiles() throws {
        let configuration = makeConfiguration()
        let urls = [
            configuration.url,
            configuration.url.appendingPathExtension("wal"),
            configuration.url.appendingPathExtension("shm")
        ]
        let fileManager = FileManager.default
        for url in urls where fileManager.fileExists(atPath: url.path) {
            try fileManager.removeItem(at: url)
        }
    }
}
