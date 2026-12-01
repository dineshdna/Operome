import Foundation

/// Shared predicates for dashboard tiles, statistics, analytics, and drill-down filters.
enum CaseMetrics {
    static func isCranial(_ item: SurgicalCaseDTO) -> Bool {
        [.cranial, .skullBase, .endoscopic].contains(item.specialty)
    }

    static func isPediatric(_ item: SurgicalCaseDTO) -> Bool {
        item.specialty == .pediatrics || item.age < 18
    }

    static func isTumor(_ item: SurgicalCaseDTO) -> Bool {
        item.specialty == .neuroOncology
            || item.diagnosis.localizedCaseInsensitiveContains("tumor")
            || item.diagnosis.localizedCaseInsensitiveContains("glioma")
            || item.diagnosis.localizedCaseInsensitiveContains("meningioma")
            || item.procedureName.localizedCaseInsensitiveContains("tumor")
    }

    static func isScrubbed(_ item: SurgicalCaseDTO) -> Bool {
        item.role == .scrubbed
    }

    static func isAssisted(_ item: SurgicalCaseDTO) -> Bool {
        item.role == .firstAssistant || item.role == .secondAssistant
    }

    static func isIndependent(_ item: SurgicalCaseDTO) -> Bool {
        item.role.isIndependentLike || item.role == .underSupervision
    }

    static func isObserver(_ item: SurgicalCaseDTO) -> Bool {
        item.role == .observer
    }

    static func isPrimary(_ item: SurgicalCaseDTO) -> Bool {
        item.role == .primarySurgeon || item.role == .independent
    }

    static func isPendingPathology(_ item: SurgicalCaseDTO) -> Bool {
        let isBiopsyOrTumor = isTumor(item) || item.procedureName.localizedCaseInsensitiveContains("biopsy")
        return isBiopsyOrTumor && item.finalPathology.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static func isPendingFollowUp(_ item: SurgicalCaseDTO, now: Date = .now) -> Bool {
        guard !item.hasFollowUp else { return false }
        guard let threshold = Calendar.current.date(byAdding: .day, value: -30, to: now) else { return false }
        return item.date <= threshold
    }
}
