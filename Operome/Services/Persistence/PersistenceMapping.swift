import Foundation

enum CaseDTOMapper {
    static func dto(from model: SurgicalCase) -> SurgicalCaseDTO {
        let vaultRecord = PHIVaultService.isEnabled ? PHIVaultService.retrieve(for: model.id) : nil
        let resolvedUHID = (model.uhid == PHIVaultService.redactedMarker) ? (vaultRecord?.uhid ?? "") : model.uhid
        let resolvedInitials = (model.patientInitials == PHIVaultService.redactedMarker) ? (vaultRecord?.patientInitials ?? "") : model.patientInitials

        return SurgicalCaseDTO(
            id: model.id,
            date: model.date,
            hospital: model.hospital,
            otNumber: model.otNumber,
            caseNumber: model.caseNumber,
            uhid: resolvedUHID,
            patientInitials: resolvedInitials,
            age: model.age,
            sex: model.sex,
            diagnosis: model.diagnosis,
            procedureName: model.procedureName,
            urgency: model.urgency,
            specialty: model.specialty,
            role: model.role,
            consultantName: model.consultantName,
            approach: model.approach,
            position: model.position,
            side: model.side,
            durationMinutes: model.durationMinutes,
            bloodLossML: model.bloodLossML,
            microscopeUsed: model.microscopeUsed,
            neuronavigationUsed: model.neuronavigationUsed,
            ultrasoundUsed: model.ultrasoundUsed,
            neurophysiologyMonitoring: model.neurophysiologyMonitoring,
            fluoroscopyUsed: model.fluoroscopyUsed,
            endoscopeUsed: model.endoscopeUsed,
            robotAssisted: model.robotAssisted,
            navigationSystem: model.navigationSystem,
            implantsUsed: model.implantsUsed,
            shuntValve: model.shuntValve,
            drains: model.drains,
            closureType: model.closureType,
            spinalLevel: model.spinalLevel,
            finalPathology: model.finalPathology,
            whoGrade: model.whoGrade,
            molecularDiagnosis: model.molecularDiagnosis,
            outcome: model.outcome,
            hadCSFLeak: model.hadCSFLeak,
            hadSSI: model.hadSSI,
            hadNeuroDeficit: model.hadNeuroDeficit,
            death: model.death,
            returnToOT: model.returnToOT,
            complications: model.resolvedComplications,
            complicationsNotes: model.complicationsNotes,
            hasFollowUp: model.hasFollowUp,
            followUpDate: model.followUpDate,
            followUpMRS: model.followUpMRS,
            followUpGOS: model.followUpGOS,
            delayedComplicationReview: model.delayedComplicationReview,
            followUpNotes: model.followUpNotes,
            whatILearned: model.whatILearned,
            technicalPearls: model.technicalPearls,
            mistakesToAvoid: model.mistakesToAvoid,
            interestingAnatomy: model.interestingAnatomy,
            teachingPoints: model.teachingPoints,
            isStarred: model.isStarred,
            complexityScore: model.complexityScore,
            tags: model.tags,
            learningResources: model.learningResources,
            icd10Code: model.icd10Code,
            gradingSummary: model.gradingSummary,
            attachmentCount: model.attachmentCount,
            revision: model.revision,
            notes: model.notes,
            createdAt: model.createdAt,
            updatedAt: model.updatedAt
        )
    }

    static func model(from dto: SurgicalCaseDTO) -> SurgicalCase {
        let useVault = PHIVaultService.isEnabled
        if useVault {
            PHIVaultService.store(uhid: dto.uhid, initials: dto.patientInitials, for: dto.id)
        }
        return SurgicalCase(
            id: dto.id,
            date: dto.date,
            hospital: dto.hospital,
            otNumber: dto.otNumber,
            caseNumber: dto.caseNumber,
            uhid: useVault ? PHIVaultService.redactedMarker : dto.uhid,
            patientInitials: useVault ? PHIVaultService.redactedMarker : dto.patientInitials,
            age: dto.age,
            sex: dto.sex,
            diagnosis: dto.diagnosis,
            procedureName: dto.procedureName,
            urgency: dto.urgency,
            specialty: dto.specialty,
            role: dto.role,
            consultantName: dto.consultantName,
            approach: dto.approach,
            position: dto.position,
            side: dto.side,
            durationMinutes: dto.durationMinutes,
            bloodLossML: dto.bloodLossML,
            microscopeUsed: dto.microscopeUsed,
            neuronavigationUsed: dto.neuronavigationUsed,
            ultrasoundUsed: dto.ultrasoundUsed,
            neurophysiologyMonitoring: dto.neurophysiologyMonitoring,
            fluoroscopyUsed: dto.fluoroscopyUsed,
            endoscopeUsed: dto.endoscopeUsed,
            robotAssisted: dto.robotAssisted,
            navigationSystem: dto.navigationSystem,
            implantsUsed: dto.implantsUsed,
            shuntValve: dto.shuntValve,
            drains: dto.drains,
            closureType: dto.closureType,
            spinalLevel: dto.spinalLevel,
            finalPathology: dto.finalPathology,
            whoGrade: dto.whoGrade,
            molecularDiagnosis: dto.molecularDiagnosis,
            outcome: dto.outcome,
            hadCSFLeak: dto.hadCSFLeak,
            hadSSI: dto.hadSSI,
            hadNeuroDeficit: dto.hadNeuroDeficit,
            death: dto.death,
            returnToOT: dto.returnToOT,
            complications: dto.complications,
            complicationsNotes: dto.complicationsNotes,
            hasFollowUp: dto.hasFollowUp,
            followUpDate: dto.followUpDate,
            followUpMRS: dto.followUpMRS,
            followUpGOS: dto.followUpGOS,
            delayedComplicationReview: dto.delayedComplicationReview,
            followUpNotes: dto.followUpNotes,
            whatILearned: dto.whatILearned,
            technicalPearls: dto.technicalPearls,
            mistakesToAvoid: dto.mistakesToAvoid,
            interestingAnatomy: dto.interestingAnatomy,
            teachingPoints: dto.teachingPoints,
            isStarred: dto.isStarred,
            complexityScore: dto.complexityScore,
            tags: dto.tags,
            learningResources: dto.learningResources,
            icd10Code: dto.icd10Code,
            gradingSummary: dto.gradingSummary,
            attachmentCount: dto.attachmentCount,
            revision: dto.revision,
            notes: dto.notes
        )
    }

    static func apply(_ dto: SurgicalCaseDTO, to model: SurgicalCase) {
        let useVault = PHIVaultService.isEnabled
        if useVault {
            PHIVaultService.store(uhid: dto.uhid, initials: dto.patientInitials, for: dto.id)
        }
        model.date = dto.date
        model.hospital = dto.hospital
        model.otNumber = dto.otNumber
        model.caseNumber = dto.caseNumber
        model.uhid = useVault ? PHIVaultService.redactedMarker : dto.uhid
        model.patientInitials = useVault ? PHIVaultService.redactedMarker : dto.patientInitials
        model.age = dto.age
        model.sex = dto.sex
        model.diagnosis = dto.diagnosis
        model.procedureName = dto.procedureName
        model.urgency = dto.urgency
        model.specialty = dto.specialty
        model.role = dto.role
        model.consultantName = dto.consultantName
        model.approach = dto.approach
        model.position = dto.position
        model.side = dto.side
        model.durationMinutes = dto.durationMinutes
        model.bloodLossML = dto.bloodLossML
        model.microscopeUsed = dto.microscopeUsed
        model.neuronavigationUsed = dto.neuronavigationUsed
        model.ultrasoundUsed = dto.ultrasoundUsed
        model.neurophysiologyMonitoring = dto.neurophysiologyMonitoring
        model.fluoroscopyUsed = dto.fluoroscopyUsed
        model.endoscopeUsed = dto.endoscopeUsed
        model.robotAssisted = dto.robotAssisted
        model.navigationSystem = dto.navigationSystem
        model.implantsUsed = dto.implantsUsed
        model.shuntValve = dto.shuntValve
        model.drains = dto.drains
        model.closureType = dto.closureType
        model.spinalLevel = dto.spinalLevel
        model.finalPathology = dto.finalPathology
        model.whoGrade = dto.whoGrade
        model.molecularDiagnosis = dto.molecularDiagnosis
        model.outcome = dto.outcome
        model.complications = dto.complications
        model.hadCSFLeak = dto.hadCSFLeak
        model.hadSSI = dto.hadSSI
        model.hadNeuroDeficit = dto.hadNeuroDeficit
        model.death = dto.death
        model.returnToOT = dto.returnToOT
        model.complicationsNotes = dto.complicationsNotes
        model.hasFollowUp = dto.hasFollowUp
        model.followUpDate = dto.followUpDate
        model.followUpMRS = dto.followUpMRS
        model.followUpGOS = dto.followUpGOS
        model.delayedComplicationReview = dto.delayedComplicationReview
        model.followUpNotes = dto.followUpNotes
        model.whatILearned = dto.whatILearned
        model.technicalPearls = dto.technicalPearls
        model.mistakesToAvoid = dto.mistakesToAvoid
        model.interestingAnatomy = dto.interestingAnatomy
        model.teachingPoints = dto.teachingPoints
        model.isStarred = dto.isStarred
        model.complexityScore = dto.complexityScore
        model.tags = dto.tags
        model.learningResources = dto.learningResources
        model.icd10Code = dto.icd10Code
        model.gradingSummary = dto.gradingSummary
        model.attachmentCount = dto.attachmentCount
        model.revision = dto.revision + 1
        model.notes = dto.notes
    }
}

enum CatalogDTOMapper {
    static func dto(from model: Consultant) -> ConsultantDTO {
        ConsultantDTO(
            id: model.id,
            name: model.name,
            hospital: model.hospital,
            specialtyNote: model.specialtyNote,
            isCustom: model.isCustom,
            useCount: model.useCount,
            lastUsedAt: model.lastUsedAt
        )
    }

    static func model(from dto: ConsultantDTO) -> Consultant {
        Consultant(
            id: dto.id,
            name: dto.name,
            hospital: dto.hospital,
            specialtyNote: dto.specialtyNote,
            isCustom: dto.isCustom,
            useCount: dto.useCount,
            lastUsedAt: dto.lastUsedAt
        )
    }

    static func dto(from model: ProcedureTemplate) -> ProcedureDTO {
        ProcedureDTO(
            id: model.id,
            name: model.name,
            category: model.category,
            aliases: model.aliases,
            isFavorite: model.isFavorite,
            isCustom: model.isCustom,
            useCount: model.useCount,
            lastUsedAt: model.lastUsedAt
        )
    }

    static func model(from dto: ProcedureDTO) -> ProcedureTemplate {
        ProcedureTemplate(
            id: dto.id,
            name: dto.name,
            category: dto.category,
            aliases: dto.aliases,
            isFavorite: dto.isFavorite,
            isCustom: dto.isCustom,
            useCount: dto.useCount,
            lastUsedAt: dto.lastUsedAt
        )
    }
}

enum ProcedureSorting {
    static func sortedDTOs(_ procedures: [ProcedureDTO]) -> [ProcedureDTO] {
        procedures.sorted(by: compareDTOs)
    }

    static func sortedTemplates(_ templates: [ProcedureTemplate]) -> [ProcedureTemplate] {
        templates.sorted(by: compareTemplates)
    }

    private static func compareDTOs(_ lhs: ProcedureDTO, _ rhs: ProcedureDTO) -> Bool {
        if lhs.isFavorite != rhs.isFavorite { return lhs.isFavorite && !rhs.isFavorite }
        if lhs.useCount != rhs.useCount { return lhs.useCount > rhs.useCount }
        return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
    }

    private static func compareTemplates(_ lhs: ProcedureTemplate, _ rhs: ProcedureTemplate) -> Bool {
        if lhs.isFavorite != rhs.isFavorite { return lhs.isFavorite && !rhs.isFavorite }
        if lhs.useCount != rhs.useCount { return lhs.useCount > rhs.useCount }
        return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
    }
}

extension AppPreferences {
    var residentPreferences: ResidentPreferences {
        ResidentPreferences(
            residentName: residentName,
            residencyYear: residencyYear,
            defaultHospital: defaultHospital,
            remindIfNoCaseToday: remindIfNoCaseToday,
            weeklySummaryEnabled: weeklySummaryEnabled,
            monthlySummaryEnabled: monthlySummaryEnabled
        )
    }

    func apply(_ preferences: ResidentPreferences) {
        residentName = preferences.residentName
        residencyYear = preferences.residencyYear
        defaultHospital = preferences.defaultHospital
        remindIfNoCaseToday = preferences.remindIfNoCaseToday
        weeklySummaryEnabled = preferences.weeklySummaryEnabled
        monthlySummaryEnabled = preferences.monthlySummaryEnabled
    }
}
