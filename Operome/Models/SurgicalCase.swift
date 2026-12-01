import Foundation
import SwiftData

@Model
final class SurgicalCase {
    #Index<SurgicalCase>([\.date], [\.specialtyRaw], [\.procedureName])

    var id: UUID
    var date: Date
    var hospital: String
    var otNumber: String
    var caseNumber: String
    var uhid: String
    var patientInitials: String
    var age: Int
    var sexRaw: String
    var diagnosis: String
    var procedureName: String
    var urgencyRaw: String
    var specialtyRaw: String
    var roleRaw: String
    var consultantName: String

    // Operative details
    var approach: String
    var position: String
    var sideRaw: String
    var durationMinutes: Int
    var bloodLossML: Int
    var microscopeUsed: Bool
    var neuronavigationUsed: Bool
    var ultrasoundUsed: Bool
    var neurophysiologyMonitoring: Bool
    var fluoroscopyUsed: Bool
    var endoscopeUsed: Bool
    var robotAssisted: Bool
    var navigationSystem: String
    var implantsUsed: String
    var shuntValve: String
    var drains: String
    var closureType: String
    var spinalLevel: String

    // Pathology
    var finalPathology: String
    var whoGradeRaw: String
    var molecularDiagnosis: String

    // Outcome
    var outcomeRaw: String
    var hadCSFLeak: Bool
    var hadSSI: Bool
    var hadNeuroDeficit: Bool
    var death: Bool
    var returnToOT: Bool
    var complicationsRaw: [String] = []
    var complicationsNotes: String

    // Follow-up
    var hasFollowUp: Bool
    var followUpDate: Date?
    var followUpMRSRaw: String
    var followUpGOSRaw: String
    var delayedComplicationReview: Bool
    var followUpNotes: String

    // Learning
    var whatILearned: String
    var technicalPearls: String
    var mistakesToAvoid: String
    var interestingAnatomy: String
    var teachingPoints: String

    // Meta
    var isStarred: Bool
    var complexityScore: Int
    var tagsRaw: [String]
    var learningResources: String
    var icd10Code: String = ""
    var gradingSummary: String = ""
    var attachmentCount: Int = 0
    var revision: Int = 1
    var createdAt: Date
    var updatedAt: Date
    var notes: String

    @Relationship(deleteRule: .cascade, inverse: \CaseAttachment.surgicalCase)
    var attachments: [CaseAttachment]

    init(
        id: UUID = UUID(),
        date: Date = .now,
        hospital: String = "",
        otNumber: String = "",
        caseNumber: String = "",
        uhid: String = "",
        patientInitials: String = "",
        age: Int = 0,
        sex: PatientSex = .male,
        diagnosis: String = "",
        procedureName: String = "",
        urgency: CaseUrgency = .elective,
        specialty: Specialty = .cranial,
        role: SurgicalRole = .scrubbed,
        consultantName: String = "",
        approach: String = "",
        position: String = "",
        side: OperativeSide = .notApplicable,
        durationMinutes: Int = 0,
        bloodLossML: Int = 0,
        microscopeUsed: Bool = false,
        neuronavigationUsed: Bool = false,
        ultrasoundUsed: Bool = false,
        neurophysiologyMonitoring: Bool = false,
        fluoroscopyUsed: Bool = false,
        endoscopeUsed: Bool = false,
        robotAssisted: Bool = false,
        navigationSystem: String = "",
        implantsUsed: String = "",
        shuntValve: String = "",
        drains: String = "",
        closureType: String = "",
        spinalLevel: String = "",
        finalPathology: String = "",
        whoGrade: WHOGrade = .notApplicable,
        molecularDiagnosis: String = "",
        outcome: OutcomeDestination = .unknown,
        hadCSFLeak: Bool = false,
        hadSSI: Bool = false,
        hadNeuroDeficit: Bool = false,
        death: Bool = false,
        returnToOT: Bool = false,
        complications: [ComplicationKind] = [],
        complicationsNotes: String = "",
        hasFollowUp: Bool = false,
        followUpDate: Date? = nil,
        followUpMRS: ModifiedRankinScale = .notRecorded,
        followUpGOS: GlasgowOutcomeScale = .notRecorded,
        delayedComplicationReview: Bool = false,
        followUpNotes: String = "",
        whatILearned: String = "",
        technicalPearls: String = "",
        mistakesToAvoid: String = "",
        interestingAnatomy: String = "",
        teachingPoints: String = "",
        isStarred: Bool = false,
        complexityScore: Int = 0,
        tags: [CaseTag] = [],
        learningResources: String = "",
        icd10Code: String = "",
        gradingSummary: String = "",
        attachmentCount: Int = 0,
        revision: Int = 1,
        notes: String = "",
        attachments: [CaseAttachment] = []
    ) {
        self.id = id
        self.date = date
        self.hospital = hospital
        self.otNumber = otNumber
        self.caseNumber = caseNumber
        self.uhid = uhid
        self.patientInitials = patientInitials
        self.age = age
        self.sexRaw = sex.rawValue
        self.diagnosis = diagnosis
        self.procedureName = procedureName
        self.urgencyRaw = urgency.rawValue
        self.specialtyRaw = specialty.rawValue
        self.roleRaw = role.rawValue
        self.consultantName = consultantName
        self.approach = approach
        self.position = position
        self.sideRaw = side.rawValue
        self.durationMinutes = durationMinutes
        self.bloodLossML = bloodLossML
        self.microscopeUsed = microscopeUsed
        self.neuronavigationUsed = neuronavigationUsed
        self.ultrasoundUsed = ultrasoundUsed
        self.neurophysiologyMonitoring = neurophysiologyMonitoring
        self.fluoroscopyUsed = fluoroscopyUsed
        self.endoscopeUsed = endoscopeUsed
        self.robotAssisted = robotAssisted
        self.navigationSystem = navigationSystem
        self.implantsUsed = implantsUsed
        self.shuntValve = shuntValve
        self.drains = drains
        self.closureType = closureType
        self.spinalLevel = spinalLevel
        self.finalPathology = finalPathology
        self.whoGradeRaw = whoGrade.rawValue
        self.molecularDiagnosis = molecularDiagnosis
        self.outcomeRaw = outcome.rawValue
        self.hadCSFLeak = hadCSFLeak
        self.hadSSI = hadSSI
        self.hadNeuroDeficit = hadNeuroDeficit
        self.death = death
        self.returnToOT = returnToOT
        self.complicationsRaw = complications.map(\.rawValue)
        self.complicationsNotes = complicationsNotes
        self.hasFollowUp = hasFollowUp
        self.followUpDate = followUpDate
        self.followUpMRSRaw = followUpMRS.rawValue
        self.followUpGOSRaw = followUpGOS.rawValue
        self.delayedComplicationReview = delayedComplicationReview
        self.followUpNotes = followUpNotes
        self.whatILearned = whatILearned
        self.technicalPearls = technicalPearls
        self.mistakesToAvoid = mistakesToAvoid
        self.interestingAnatomy = interestingAnatomy
        self.teachingPoints = teachingPoints
        self.isStarred = isStarred
        self.complexityScore = complexityScore
        self.tagsRaw = tags.map(\.rawValue)
        self.learningResources = learningResources
        self.icd10Code = icd10Code
        self.gradingSummary = gradingSummary
        self.attachmentCount = attachmentCount
        self.revision = revision
        self.createdAt = .now
        self.updatedAt = .now
        self.notes = notes
        self.attachments = attachments
    }

    var sex: PatientSex {
        get { PatientSex(rawValue: sexRaw) ?? .other }
        set { sexRaw = newValue.rawValue }
    }

    var urgency: CaseUrgency {
        get { CaseUrgency(rawValue: urgencyRaw) ?? .elective }
        set { urgencyRaw = newValue.rawValue }
    }

    var specialty: Specialty {
        get { Specialty(rawValue: specialtyRaw) ?? .cranial }
        set { specialtyRaw = newValue.rawValue }
    }

    var role: SurgicalRole {
        get { SurgicalRole(rawValue: roleRaw) ?? .scrubbed }
        set { roleRaw = newValue.rawValue }
    }

    var side: OperativeSide {
        get { OperativeSide(rawValue: sideRaw) ?? .notApplicable }
        set { sideRaw = newValue.rawValue }
    }

    var whoGrade: WHOGrade {
        get { WHOGrade(rawValue: whoGradeRaw) ?? .notApplicable }
        set { whoGradeRaw = newValue.rawValue }
    }

    var complications: [ComplicationKind] {
        get { complicationsRaw.compactMap(ComplicationKind.init(rawValue:)) }
        set { complicationsRaw = newValue.map(\.rawValue) }
    }

    var followUpMRS: ModifiedRankinScale {
        get { ModifiedRankinScale(rawValue: followUpMRSRaw) ?? .notRecorded }
        set { followUpMRSRaw = newValue.rawValue }
    }

    var followUpGOS: GlasgowOutcomeScale {
        get { GlasgowOutcomeScale(rawValue: followUpGOSRaw) ?? .notRecorded }
        set { followUpGOSRaw = newValue.rawValue }
    }

    var outcome: OutcomeDestination {
        get { OutcomeDestination(rawValue: outcomeRaw) ?? .unknown }
        set { outcomeRaw = newValue.rawValue }
    }

    var tags: [CaseTag] {
        get { tagsRaw.compactMap(CaseTag.init(rawValue:)) }
        set { tagsRaw = newValue.map(\.rawValue) }
    }

    var durationHours: Double {
        Double(durationMinutes) / 60.0
    }

    var displayTitle: String {
        procedureName.isEmpty ? "Untitled Case" : procedureName
    }

    var subtitle: String {
        [diagnosis, consultantName].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    var hasComplication: Bool {
        !resolvedComplications.isEmpty || !complicationsNotes.isEmpty
    }

    var resolvedComplications: [ComplicationKind] {
        var set = Set(complications)
        if hadCSFLeak { set.insert(.csfLeak) }
        if hadSSI { set.insert(.ssi) }
        if hadNeuroDeficit { set.insert(.neuroDeficit) }
        if death { set.insert(.death) }
        if returnToOT { set.insert(.returnToOT) }
        return ComplicationKind.allCases.filter { set.contains($0) }
    }

    func syncLegacyComplicationFlags() {
        let resolved = Set(resolvedComplications)
        hadCSFLeak = resolved.contains(.csfLeak)
        hadSSI = resolved.contains(.ssi)
        hadNeuroDeficit = resolved.contains(.neuroDeficit)
        death = resolved.contains(.death)
        returnToOT = resolved.contains(.returnToOT)
        complications = Array(resolved).sorted { $0.rawValue < $1.rawValue }
    }

    func touch() {
        updatedAt = .now
    }
}

@Model
final class CaseAttachment {
    var id: UUID
    var kindRaw: String
    var fileName: String
    var fileURLPath: String
    var createdAt: Date
    var notes: String
    var surgicalCase: SurgicalCase?

    init(
        id: UUID = UUID(),
        kind: AttachmentKind = .photo,
        fileName: String,
        fileURLPath: String,
        notes: String = ""
    ) {
        self.id = id
        self.kindRaw = kind.rawValue
        self.fileName = fileName
        self.fileURLPath = fileURLPath
        self.createdAt = .now
        self.notes = notes
    }

    var kind: AttachmentKind {
        get { AttachmentKind(rawValue: kindRaw) ?? .other }
        set { kindRaw = newValue.rawValue }
    }
}

@Model
final class Consultant {
    var id: UUID
    var name: String
    var hospital: String
    var specialtyNote: String
    var isCustom: Bool
    var useCount: Int
    var lastUsedAt: Date?

    init(
        id: UUID = UUID(),
        name: String,
        hospital: String = "",
        specialtyNote: String = "",
        isCustom: Bool = true,
        useCount: Int = 0,
        lastUsedAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.hospital = hospital
        self.specialtyNote = specialtyNote
        self.isCustom = isCustom
        self.useCount = useCount
        self.lastUsedAt = lastUsedAt
    }
}

@Model
final class ProcedureTemplate {
    var id: UUID
    var name: String
    var categoryRaw: String
    var aliases: [String]
    var isFavorite: Bool
    var isCustom: Bool
    var useCount: Int
    var lastUsedAt: Date?

    init(
        id: UUID = UUID(),
        name: String,
        category: Specialty = .cranial,
        aliases: [String] = [],
        isFavorite: Bool = false,
        isCustom: Bool = false,
        useCount: Int = 0,
        lastUsedAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.categoryRaw = category.rawValue
        self.aliases = aliases
        self.isFavorite = isFavorite
        self.isCustom = isCustom
        self.useCount = useCount
        self.lastUsedAt = lastUsedAt
    }

    var category: Specialty {
        get { Specialty(rawValue: categoryRaw) ?? .cranial }
        set { categoryRaw = newValue.rawValue }
    }
}

@Model
final class AppPreferences {
    var id: UUID
    var defaultHospital: String
    var residentName: String
    var residencyYear: String
    var remindIfNoCaseToday: Bool
    var weeklySummaryEnabled: Bool
    var monthlySummaryEnabled: Bool

    init(
        id: UUID = UUID(),
        defaultHospital: String = "",
        residentName: String = "",
        residencyYear: String = "",
        remindIfNoCaseToday: Bool = true,
        weeklySummaryEnabled: Bool = true,
        monthlySummaryEnabled: Bool = true
    ) {
        self.id = id
        self.defaultHospital = defaultHospital
        self.residentName = residentName
        self.residencyYear = residencyYear
        self.remindIfNoCaseToday = remindIfNoCaseToday
        self.weeklySummaryEnabled = weeklySummaryEnabled
        self.monthlySummaryEnabled = monthlySummaryEnabled
    }
}
