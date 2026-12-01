import BackgroundTasks
import Foundation

enum BackgroundBackupScheduler {
    static let taskIdentifier = "com.operome.app.autobackup"
    private static let enabledKey = "operome.backup.autoWeeklyEnabled"
    private static let maxRetainedBackups = 8

    static var isEnabled: Bool {
        get { UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey: enabledKey)
            if newValue {
                scheduleNextWeeklyBackup()
            } else {
                BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: taskIdentifier)
            }
        }
    }

    static func register(handler: @escaping () async -> Void) {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: taskIdentifier, using: nil) { task in
            guard let processingTask = task as? BGProcessingTask else {
                task.setTaskCompleted(success: false)
                return
            }
            scheduleNextWeeklyBackup()
            let workTask = Task {
                await handler()
                processingTask.setTaskCompleted(success: true)
            }
            processingTask.expirationHandler = {
                workTask.cancel()
            }
        }
    }

    static func scheduleNextWeeklyBackup() {
        guard isEnabled else { return }
        let request = BGProcessingTaskRequest(identifier: taskIdentifier)
        request.requiresNetworkConnectivity = false
        request.requiresExternalPower = false
        request.earliestBeginDate = Calendar.current.date(byAdding: .day, value: 7, to: .now)
        try? BGTaskScheduler.shared.submit(request)
    }

    static func writeRollingAutoBackup(
        cases: [SurgicalCaseDTO],
        consultants: [ConsultantDTO],
        procedures: [ProcedureDTO],
        preferences: ResidentPreferences
    ) {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("AutoBackups", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        do {
            let tempURL = try BackupService.createLocalBackup(
                cases: cases,
                consultants: consultants,
                procedures: procedures,
                preferences: preferences
            )
            let destURL = dir.appendingPathComponent("AutoBackup_\(Int(Date().timeIntervalSince1970)).json")
            try FileManager.default.moveItem(at: tempURL, to: destURL)
            pruneOldBackups(in: dir)
            OperomeLogger.shared.info(.backup, "Weekly auto-backup completed (\(cases.count) cases)")
        } catch {
            OperomeLogger.shared.error(.backup, "Auto-backup failed: \(error.localizedDescription)")
        }
    }

    private static func pruneOldBackups(in dir: URL) {
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.creationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return }

        let sorted = urls.sorted { lhs, rhs in
            let l = (try? lhs.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
            let r = (try? rhs.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
            return l > r
        }
        for stale in sorted.dropFirst(maxRetainedBackups) {
            try? FileManager.default.removeItem(at: stale)
        }
    }
}
