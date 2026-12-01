import AppIntents
import Foundation
import Observation

@Observable
@MainActor
final class OperomeIntentCoordinator {
    static let shared = OperomeIntentCoordinator()
    var pendingDraft: SurgicalCaseDTO?
    private init() {}
}

struct LogSurgicalCaseIntent: AppIntent {
    static var title: LocalizedStringResource = "Log Surgical Case"
    static var description = IntentDescription("Dictate a quick post-OT summary to pre-fill a new surgical case in Operome.")
    static var openAppWhenRun: Bool = true

    @Parameter(
        title: "Case Note",
        requestValueDialog: IntentDialog("Describe the procedure, diagnosis, role, and duration.")
    )
    var note: String

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        var draft = SurgicalCaseDTO.blank()
        let cleaned = note.trimmingCharacters(in: .whitespacesAndNewlines)

        if OperomeAIAnalyzer.shared.availability().isAvailable, !cleaned.isEmpty,
           let extracted = try? await OperomeAIAnalyzer.shared.parseDictationToCase(cleaned) {
            if !extracted.procedureName.isEmpty { draft.procedureName = extracted.procedureName }
            if !extracted.diagnosis.isEmpty { draft.diagnosis = extracted.diagnosis }
            if let specialty = extracted.specialty { draft.specialty = specialty }
            if let urgency = extracted.urgency { draft.urgency = urgency }
            if let role = extracted.role { draft.role = role }
            if let side = extracted.side { draft.side = side }
            if !extracted.consultantName.isEmpty { draft.consultantName = extracted.consultantName }
            if let duration = extracted.durationMinutes, duration > 0 { draft.durationMinutes = duration }
            if let ebl = extracted.bloodLossML, ebl >= 0 { draft.bloodLossML = ebl }
            draft.microscopeUsed = extracted.microscopeUsed
            draft.neuronavigationUsed = extracted.neuronavigationUsed
            draft.endoscopeUsed = extracted.endoscopeUsed
            draft.whatILearned = extracted.whatILearned
            draft.technicalPearls = extracted.technicalPearls
            draft.mistakesToAvoid = extracted.mistakesToAvoid
            draft.notes = cleaned
        } else {
            draft.notes = cleaned
        }

        OperomeIntentCoordinator.shared.pendingDraft = draft
        return .result(dialog: "Opening your pre-filled case draft in Operome.")
    }
}

struct OperomeAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogSurgicalCaseIntent(),
            phrases: [
                "Log a case in \(.applicationName)",
                "Add surgical case to \(.applicationName)",
                "Record OT case in \(.applicationName)"
            ],
            shortTitle: "Log Surgical Case",
            systemImageName: "plus.circle.fill"
        )
    }
}
