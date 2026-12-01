import Foundation

enum CaseSearchFilter {
    static func matches(_ item: SurgicalCaseDTO, query: CaseSearchQuery) -> Bool {
        if !DateRangeFilter.contains(item.date, from: query.dateFrom, to: query.dateTo) { return false }
        if let hospital = query.hospital, !hospital.isEmpty,
           !item.hospital.localizedCaseInsensitiveContains(hospital) { return false }
        if let procedure = query.procedure, !procedure.isEmpty,
           !item.procedureName.localizedCaseInsensitiveContains(procedure) { return false }
        if let consultant = query.consultant, !consultant.isEmpty,
           !item.consultantName.localizedCaseInsensitiveContains(consultant) { return false }
        if let specialty = query.specialty, item.specialty != specialty { return false }
        if let role = query.role, item.role != role { return false }
        if let urgency = query.urgency, item.urgency != urgency { return false }
        if let hasComplications = query.hasComplications,
           item.hasComplicationFlag != hasComplications { return false }
        if query.starredOnly && !item.isStarred { return false }
        if query.pendingPathologyOnly && !CaseMetrics.isPendingPathology(item) { return false }
        if query.pendingFollowUpOnly && !CaseMetrics.isPendingFollowUp(item) { return false }
        if let whoGrade = query.whoGrade, item.whoGrade != whoGrade { return false }
        if let equipment = query.equipment {
            let used: Bool = switch equipment {
            case .microscope: item.microscopeUsed
            case .neuronavigation: item.neuronavigationUsed
            case .endoscope: item.endoscopeUsed
            case .neuromonitoring: item.neurophysiologyMonitoring
            case .fluoroscopy: item.fluoroscopyUsed
            case .ultrasound: item.ultrasoundUsed
            case .robot: item.robotAssisted
            }
            if !used { return false }
        }

        let text = query.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return true }

        let haystack = [
            item.diagnosis,
            item.procedureName,
            item.consultantName,
            item.hospital,
            item.patientInitials,
            item.uhid,
            item.caseNumber,
            item.whatILearned,
            item.notes,
            item.finalPathology,
            item.followUpNotes
        ].joined(separator: " ")
        return haystack.localizedCaseInsensitiveContains(text)
    }

    static func filter(_ cases: [SurgicalCaseDTO], query: CaseSearchQuery) -> [SurgicalCaseDTO] {
        cases.filter { matches($0, query: query) }
    }
}
