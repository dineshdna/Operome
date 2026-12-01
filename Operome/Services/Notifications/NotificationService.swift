import Foundation
import UserNotifications

enum OperomeNotificationID {
    static let dailyReminder = "operome.daily-ot-reminder"
    static let weeklySummary = "operome.weekly-summary"
    static let monthlySummary = "operome.monthly-summary"

    static var all: [String] {
        [dailyReminder, weeklySummary, monthlySummary]
    }
}

enum NotificationService {
    static func requestAuthorizationIfNeeded() async -> Bool {
        let status = await authorizationStatus()
        switch status {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        case .notDetermined:
            do {
                return try await UNUserNotificationCenter.current()
                    .requestAuthorization(options: [.alert, .badge, .sound])
            } catch {
                return false
            }
        @unknown default:
            return false
        }
    }

    static func refreshReminders(
        preferences: ResidentPreferences,
        hasCaseLoggedToday: Bool,
        cases: [SurgicalCaseDTO] = []
    ) async {
        await scheduleReminders(
            remindIfNoCaseToday: preferences.remindIfNoCaseToday && !hasCaseLoggedToday,
            weeklySummary: preferences.weeklySummaryEnabled,
            monthlySummary: preferences.monthlySummaryEnabled,
            dailyHour: preferences.dailyReminderHour,
            dailyMinute: preferences.dailyReminderMinute
        )
        await scheduleClinicalFollowUpReminders(
            cases: cases,
            includePathology: preferences.remindPendingPathology,
            includeFollowUp: preferences.remindDueFollowUp
        )
    }

    static func scheduleClinicalFollowUpReminders(
        cases: [SurgicalCaseDTO],
        includePathology: Bool = true,
        includeFollowUp: Bool = true
    ) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let clinicalIDs = pending
            .map(\.identifier)
            .filter { $0.hasPrefix("operome.pathology.") || $0.hasPrefix("operome.followup.") }
        center.removePendingNotificationRequests(withIdentifiers: clinicalIDs)

        guard includePathology || includeFollowUp else { return }
        guard await requestAuthorizationIfNeeded() else { return }

        let calendar = Calendar.current
        let now = Date()
        var scheduledCount = 0

        for item in cases where scheduledCount < 20 {
            if includePathology && CaseMetrics.isPendingPathology(item) {
                for days in [7, 14] where scheduledCount < 20 {
                    if let fireDate = calendar.date(byAdding: .day, value: days, to: item.date), fireDate > now {
                        var comps = calendar.dateComponents([.year, .month, .day], from: fireDate)
                        comps.hour = 18
                        comps.minute = 0
                        let content = UNMutableNotificationContent()
                        content.title = "Pathology check (\(days)d post-op)"
                        content.body = "Update final pathology / WHO grade for \(item.procedureName) (\(item.diagnosis))."
                        content.sound = .default
                        let id = "operome.pathology.\(item.id.uuidString).\(days)"
                        try? await center.add(
                            UNNotificationRequest(
                                identifier: id,
                                content: content,
                                trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                            )
                        )
                        scheduledCount += 1
                    }
                }
            }

            if includeFollowUp && !item.hasFollowUp {
                for days in [30, 90] where scheduledCount < 20 {
                    if let fireDate = calendar.date(byAdding: .day, value: days, to: item.date), fireDate > now {
                        var comps = calendar.dateComponents([.year, .month, .day], from: fireDate)
                        comps.hour = 18
                        comps.minute = 30
                        let content = UNMutableNotificationContent()
                        content.title = "\(days)-day follow-up due"
                        content.body = "Record mRS / GOS outcome for \(item.procedureName) (\(item.diagnosis))."
                        content.sound = .default
                        let id = "operome.followup.\(item.id.uuidString).\(days)"
                        try? await center.add(
                            UNNotificationRequest(
                                identifier: id,
                                content: content,
                                trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                            )
                        )
                        scheduledCount += 1
                    }
                }
            }
        }
    }

    static func scheduleReminders(
        remindIfNoCaseToday: Bool,
        weeklySummary: Bool,
        monthlySummary: Bool,
        dailyHour: Int = 21,
        dailyMinute: Int = 0
    ) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: OperomeNotificationID.all)

        guard await requestAuthorizationIfNeeded() else { return }

        if remindIfNoCaseToday {
            await scheduleDailyReminderIfEligible(center: center, hour: dailyHour, minute: dailyMinute)
        }

        if weeklySummary {
            var components = DateComponents()
            components.weekday = 1
            components.hour = 10
            components.minute = 0
            let content = UNMutableNotificationContent()
            content.title = "Weekly operative summary"
            content.body = "Review this week's case volume, roles, and learning notes in Operome."
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            try? await center.add(
                UNNotificationRequest(
                    identifier: OperomeNotificationID.weeklySummary,
                    content: content,
                    trigger: trigger
                )
            )
        }

        if monthlySummary {
            var components = DateComponents()
            components.day = 1
            components.hour = 9
            components.minute = 30
            let content = UNMutableNotificationContent()
            content.title = "Monthly logbook review"
            content.body = "Your monthly operative experience summary is ready."
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            try? await center.add(
                UNNotificationRequest(
                    identifier: OperomeNotificationID.monthlySummary,
                    content: content,
                    trigger: trigger
                )
            )
        }
    }

    private static func scheduleDailyReminderIfEligible(center: UNUserNotificationCenter, hour: Int, minute: Int) async {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month, .day], from: .now)
        components.hour = hour
        components.minute = minute

        guard let triggerDate = calendar.date(from: components), triggerDate > .now else {
            return
        }

        let content = UNMutableNotificationContent()
        content.title = "Log today's OT?"
        content.body = "No operative case entered yet. Capture it while details are fresh."
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: calendar.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate),
            repeats: false
        )
        try? await center.add(
            UNNotificationRequest(
                identifier: OperomeNotificationID.dailyReminder,
                content: content,
                trigger: trigger
            )
        )
    }

    private static func authorizationStatus() async -> UNAuthorizationStatus {
        await withCheckedContinuation { continuation in
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                continuation.resume(returning: settings.authorizationStatus)
            }
        }
    }
}
