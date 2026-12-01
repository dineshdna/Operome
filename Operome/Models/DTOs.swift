import Foundation

/// Abstraction over local persistence.
protocol CaseRepositoryProtocol: AnyObject, Sendable {
    func fetchAllCases() async throws -> [SurgicalCaseDTO]
    func fetchCases(offset: Int, limit: Int) async throws -> [SurgicalCaseDTO]
    func saveCase(_ dto: SurgicalCaseDTO) async throws
    func deleteCase(id: UUID) async throws
    func deleteAllCases() async throws

    func fetchConsultants() async throws -> [ConsultantDTO]
    func saveConsultant(_ dto: ConsultantDTO) async throws
    func deleteConsultant(id: UUID) async throws

    func fetchProcedures() async throws -> [ProcedureDTO]
    func saveProcedure(_ dto: ProcedureDTO) async throws
    func deleteProcedure(id: UUID) async throws

    func fetchPreferences() async throws -> ResidentPreferences
    func savePreferences(_ preferences: ResidentPreferences) async throws
    func restoreBackup(
        cases backupCases: [SurgicalCaseDTO],
        consultants backupConsultants: [ConsultantDTO],
        procedures backupProcedures: [ProcedureDTO],
        preferences backupPreferences: ResidentPreferences?,
        mode: BackupRestoreMode
    ) async throws
    func snapshotForRollback() async throws -> BackupSnapshot
    func applySnapshot(_ snapshot: BackupSnapshot) async throws
}

// MARK: - DTOs (transport layer for future remote sync)

struct SurgicalCaseDTO: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var date: Date
    var hospital: String
    var otNumber: String
    var caseNumber: String
    var uhid: String
    var patientInitials: String
    var age: Int
    var sex: PatientSex
    var diagnosis: String
    var procedureName: String
    var urgency: CaseUrgency
    var specialty: Specialty
    var role: SurgicalRole
    var consultantName: String
    var approach: String
    var position: String
    var side: OperativeSide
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
    var finalPathology: String
    var whoGrade: WHOGrade
    var molecularDiagnosis: String
    var outcome: OutcomeDestination
    var hadCSFLeak: Bool
    var hadSSI: Bool
    var hadNeuroDeficit: Bool
    var death: Bool
    var returnToOT: Bool
    var complications: [ComplicationKind]
    var complicationsNotes: String
    var hasFollowUp: Bool
    var followUpDate: Date?
    var followUpMRS: ModifiedRankinScale
    var followUpGOS: GlasgowOutcomeScale
    var delayedComplicationReview: Bool
    var followUpNotes: String
    var whatILearned: String
    var technicalPearls: String
    var mistakesToAvoid: String
    var interestingAnatomy: String
    var teachingPoints: String
    var isStarred: Bool
    var complexityScore: Int
    var tags: [CaseTag]
    var learningResources: String
    var icd10Code: String = ""
    var gradingSummary: String = ""
    var attachmentCount: Int = 0
    var revision: Int = 1
    var notes: String
    var createdAt: Date
    var updatedAt: Date

    var displayTitle: String {
        procedureName.isEmpty ? "Untitled Case" : procedureName
    }

    var hasComplicationFlag: Bool {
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

    mutating func syncLegacyComplicationFlags() {
        let resolved = Set(resolvedComplications)
        hadCSFLeak = resolved.contains(.csfLeak)
        hadSSI = resolved.contains(.ssi)
        hadNeuroDeficit = resolved.contains(.neuroDeficit)
        death = resolved.contains(.death)
        returnToOT = resolved.contains(.returnToOT)
        complications = Array(resolved).sorted { $0.rawValue < $1.rawValue }
    }

    mutating func toggleComplication(_ kind: ComplicationKind) {
        if complications.contains(kind) {
            complications.removeAll { $0 == kind }
        } else {
            complications.append(kind)
        }
        syncLegacyComplicationFlags()
    }

    static func blank(hospital: String = "") -> SurgicalCaseDTO {
        SurgicalCaseDTO(
            id: UUID(),
            date: .now,
            hospital: hospital,
            otNumber: "",
            caseNumber: "",
            uhid: "",
            patientInitials: "",
            age: 40,
            sex: .male,
            diagnosis: "",
            procedureName: "",
            urgency: .elective,
            specialty: .cranial,
            role: .scrubbed,
            consultantName: "",
            approach: "",
            position: "",
            side: .notApplicable,
            durationMinutes: 120,
            bloodLossML: 100,
            microscopeUsed: false,
            neuronavigationUsed: false,
            ultrasoundUsed: false,
            neurophysiologyMonitoring: false,
            fluoroscopyUsed: false,
            endoscopeUsed: false,
            robotAssisted: false,
            navigationSystem: "",
            implantsUsed: "",
            shuntValve: "",
            drains: "",
            closureType: "",
            spinalLevel: "",
            finalPathology: "",
            whoGrade: .notApplicable,
            molecularDiagnosis: "",
            outcome: .ward,
            hadCSFLeak: false,
            hadSSI: false,
            hadNeuroDeficit: false,
            death: false,
            returnToOT: false,
            complications: [],
            complicationsNotes: "",
            hasFollowUp: false,
            followUpDate: nil,
            followUpMRS: .notRecorded,
            followUpGOS: .notRecorded,
            delayedComplicationReview: false,
            followUpNotes: "",
            whatILearned: "",
            technicalPearls: "",
            mistakesToAvoid: "",
            interestingAnatomy: "",
            teachingPoints: "",
            isStarred: false,
            complexityScore: 3,
            tags: [],
            learningResources: "",
            icd10Code: "",
            gradingSummary: "",
            attachmentCount: 0,
            revision: 1,
            notes: "",
            createdAt: .now,
            updatedAt: .now
        )
    }
}

enum CaseConflictResolver {
    /// Field-level merge for multi-device / cross-source updates.
    /// Uses `revision` and `updatedAt` to pick the winning scalar, while preserving non-empty clinical & learning notes from either side.
    static func merge(local: SurgicalCaseDTO, remote: SurgicalCaseDTO) -> SurgicalCaseDTO {
        let primary = (remote.revision > local.revision || (remote.revision == local.revision && remote.updatedAt >= local.updatedAt))
            ? remote
            : local
        let secondary = (primary.id == local.id && primary.updatedAt == local.updatedAt && primary.revision == local.revision)
            ? remote
            : local

        var merged = primary
        if merged.uhid.isEmpty { merged.uhid = secondary.uhid }
        if merged.patientInitials.isEmpty { merged.patientInitials = secondary.patientInitials }
        if merged.icd10Code.isEmpty { merged.icd10Code = secondary.icd10Code }
        if merged.gradingSummary.isEmpty { merged.gradingSummary = secondary.gradingSummary }
        if merged.finalPathology.isEmpty { merged.finalPathology = secondary.finalPathology }
        if merged.whoGrade == .notApplicable { merged.whoGrade = secondary.whoGrade }
        if merged.molecularDiagnosis.isEmpty { merged.molecularDiagnosis = secondary.molecularDiagnosis }
        if !merged.hasFollowUp && secondary.hasFollowUp {
            merged.hasFollowUp = secondary.hasFollowUp
            merged.followUpDate = secondary.followUpDate
            merged.followUpMRS = secondary.followUpMRS
            merged.followUpGOS = secondary.followUpGOS
            merged.followUpNotes = secondary.followUpNotes
        }
        if merged.whatILearned.isEmpty { merged.whatILearned = secondary.whatILearned }
        if merged.technicalPearls.isEmpty { merged.technicalPearls = secondary.technicalPearls }
        if merged.mistakesToAvoid.isEmpty { merged.mistakesToAvoid = secondary.mistakesToAvoid }
        merged.attachmentCount = max(local.attachmentCount, remote.attachmentCount)
        merged.revision = max(local.revision, remote.revision) + 1
        merged.updatedAt = max(local.updatedAt, remote.updatedAt)
        return merged
    }
}

struct ConsultantDTO: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var hospital: String
    var specialtyNote: String
    var isCustom: Bool
    var useCount: Int
    var lastUsedAt: Date?
}

struct ProcedureDTO: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var category: Specialty
    var aliases: [String]
    var isFavorite: Bool
    var isCustom: Bool
    var useCount: Int
    var lastUsedAt: Date?
}

enum EquipmentFilter: String, CaseIterable, Identifiable, Sendable {
    case microscope = "Microscope"
    case neuronavigation = "Neuronavigation"
    case endoscope = "Endoscope"
    case neuromonitoring = "Neuromonitoring"
    case fluoroscopy = "Fluoroscopy"
    case ultrasound = "Ultrasound"
    case robot = "Robot-Assisted"

    var id: String { rawValue }
}

struct CaseSearchQuery: Sendable, Hashable {
    var text: String = ""
    var dateFrom: Date?
    var dateTo: Date?
    var hospital: String?
    var procedure: String?
    var consultant: String?
    var specialty: Specialty?
    var role: SurgicalRole?
    var urgency: CaseUrgency?
    var hasComplications: Bool?
    var starredOnly: Bool = false
    var pendingPathologyOnly: Bool = false
    var pendingFollowUpOnly: Bool = false
    var whoGrade: WHOGrade?
    var equipment: EquipmentFilter?
}

enum BackupRestoreMode: String, CaseIterable, Identifiable, Sendable {
    case replace
    case merge

    var id: String { rawValue }

    var title: String {
        switch self {
        case .replace: return "Replace All Data"
        case .merge: return "Merge With Existing"
        }
    }

    var detail: String {
        switch self {
        case .replace: return "Deletes current cases, consultants, and procedures before importing."
        case .merge: return "Keeps existing records and adds items that are not already present."
        }
    }
}

struct BackupSnapshot: Sendable {
    var cases: [SurgicalCaseDTO]
    var consultants: [ConsultantDTO]
    var procedures: [ProcedureDTO]
    var preferences: ResidentPreferences
}

struct BackupPreview: Sendable {
    var schemaVersion: Int
    var exportedAt: Date?
    var caseCount: Int
    var consultantCount: Int
    var procedureCount: Int
    var includesPreferences: Bool
    var validationMessage: String?
}

struct ResidentPreferences: Codable, Hashable, Sendable {
    var residentName: String = ""
    var residencyYear: String = ""
    var defaultHospital: String = ""
    var remindIfNoCaseToday: Bool = true
    var weeklySummaryEnabled: Bool = true
    var monthlySummaryEnabled: Bool = true
    var dailyReminderHour: Int = 21
    var dailyReminderMinute: Int = 0
    var remindPendingPathology: Bool = true
    var remindDueFollowUp: Bool = true
    var aiEnabled: Bool = true
    var aiIncludeConsultantAndHospital: Bool = true
    var defaultRoleRaw: String = ""
    var defaultConsultant: String = ""

    init(
        residentName: String = "",
        residencyYear: String = "",
        defaultHospital: String = "",
        remindIfNoCaseToday: Bool = true,
        weeklySummaryEnabled: Bool = true,
        monthlySummaryEnabled: Bool = true,
        dailyReminderHour: Int = 21,
        dailyReminderMinute: Int = 0,
        remindPendingPathology: Bool = true,
        remindDueFollowUp: Bool = true,
        aiEnabled: Bool = true,
        aiIncludeConsultantAndHospital: Bool = true,
        defaultRoleRaw: String = "",
        defaultConsultant: String = ""
    ) {
        self.residentName = residentName
        self.residencyYear = residencyYear
        self.defaultHospital = defaultHospital
        self.remindIfNoCaseToday = remindIfNoCaseToday
        self.weeklySummaryEnabled = weeklySummaryEnabled
        self.monthlySummaryEnabled = monthlySummaryEnabled
        self.dailyReminderHour = dailyReminderHour
        self.dailyReminderMinute = dailyReminderMinute
        self.remindPendingPathology = remindPendingPathology
        self.remindDueFollowUp = remindDueFollowUp
        self.aiEnabled = aiEnabled
        self.aiIncludeConsultantAndHospital = aiIncludeConsultantAndHospital
        self.defaultRoleRaw = defaultRoleRaw
        self.defaultConsultant = defaultConsultant
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        residentName = try container.decodeIfPresent(String.self, forKey: .residentName) ?? ""
        residencyYear = try container.decodeIfPresent(String.self, forKey: .residencyYear) ?? ""
        defaultHospital = try container.decodeIfPresent(String.self, forKey: .defaultHospital) ?? ""
        remindIfNoCaseToday = try container.decodeIfPresent(Bool.self, forKey: .remindIfNoCaseToday) ?? true
        weeklySummaryEnabled = try container.decodeIfPresent(Bool.self, forKey: .weeklySummaryEnabled) ?? true
        monthlySummaryEnabled = try container.decodeIfPresent(Bool.self, forKey: .monthlySummaryEnabled) ?? true
        dailyReminderHour = try container.decodeIfPresent(Int.self, forKey: .dailyReminderHour) ?? 21
        dailyReminderMinute = try container.decodeIfPresent(Int.self, forKey: .dailyReminderMinute) ?? 0
        remindPendingPathology = try container.decodeIfPresent(Bool.self, forKey: .remindPendingPathology) ?? true
        remindDueFollowUp = try container.decodeIfPresent(Bool.self, forKey: .remindDueFollowUp) ?? true
        aiEnabled = try container.decodeIfPresent(Bool.self, forKey: .aiEnabled) ?? true
        aiIncludeConsultantAndHospital = try container.decodeIfPresent(Bool.self, forKey: .aiIncludeConsultantAndHospital) ?? true
        defaultRoleRaw = try container.decodeIfPresent(String.self, forKey: .defaultRoleRaw) ?? ""
        defaultConsultant = try container.decodeIfPresent(String.self, forKey: .defaultConsultant) ?? ""
    }

    var defaultRole: SurgicalRole? {
        get { SurgicalRole(rawValue: defaultRoleRaw) }
        set { defaultRoleRaw = newValue?.rawValue ?? "" }
    }

    var dailyReminderDate: Date {
        get {
            var comps = Calendar.current.dateComponents([.year, .month, .day], from: .now)
            comps.hour = dailyReminderHour
            comps.minute = dailyReminderMinute
            return Calendar.current.date(from: comps) ?? .now
        }
        set {
            let comps = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            dailyReminderHour = comps.hour ?? 21
            dailyReminderMinute = comps.minute ?? 0
        }
    }

    var displayName: String {
        residentName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Neurosurgery Resident"
            : residentName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var pdfSubtitle: String {
        let year = residencyYear.trimmingCharacters(in: .whitespacesAndNewlines)
        if year.isEmpty { return displayName }
        return "\(displayName) · \(year)"
    }
}
