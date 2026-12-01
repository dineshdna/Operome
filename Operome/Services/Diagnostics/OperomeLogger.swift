import Foundation
import os

enum OperomeLogCategory: String {
    case persistence = "Persistence"
    case sync = "Sync"
    case ai = "FoundationModels"
    case security = "Security"
    case backup = "Backup"
    case export = "Export"
    case timer = "OTTimer"
}

final class OperomeLogger: @unchecked Sendable {
    static let shared = OperomeLogger()

    private let lock = NSLock()
    private var entries: [String] = []
    private let maxEntries = 250
    private let subsystem = "com.operome.app"

    private init() {}

    func info(_ category: OperomeLogCategory, _ message: String) {
        record(level: "INFO", category: category, message: message)
        Logger(subsystem: subsystem, category: category.rawValue).info("\(message, privacy: .public)")
    }

    func error(_ category: OperomeLogCategory, _ message: String) {
        record(level: "ERROR", category: category, message: message)
        Logger(subsystem: subsystem, category: category.rawValue).error("\(message, privacy: .public)")
    }

    func exportDiagnosticLogURL() throws -> URL {
        lock.lock()
        let snapshot = entries
        lock.unlock()

        let header = [
            "Operome Diagnostic Log (PHI-Free)",
            "Generated: \(ISO8601DateFormatter().string(from: .now))",
            "App Version: \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0") (\(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"))",
            "----------------------------------------"
        ]
        let content = (header + snapshot).joined(separator: "\n")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Operome_Diagnostics_\(Int(Date().timeIntervalSince1970)).log")
        try content.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    private func record(level: String, category: OperomeLogCategory, message: String) {
        let timestamp = ISO8601DateFormatter().string(from: .now)
        let line = "[\(timestamp)] [\(level)] [\(category.rawValue)] \(message)"
        lock.lock()
        entries.append(line)
        if entries.count > maxEntries {
            entries.removeFirst(entries.count - maxEntries)
        }
        lock.unlock()
    }
}
