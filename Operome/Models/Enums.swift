import Foundation
import SwiftUI

// MARK: - Specialty

enum Specialty: String, Codable, CaseIterable, Identifiable, Hashable {
    case cranial = "Cranial"
    case spine = "Spine"
    case functional = "Functional"
    case peripheralNerve = "Peripheral Nerve"
    case pediatrics = "Pediatrics"
    case neuroOncology = "Neuro-oncology"
    case trauma = "Trauma"
    case vascular = "Vascular"
    case endoscopic = "Endoscopic"
    case skullBase = "Skull Base"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .cranial: return "brain.head.profile"
        case .spine: return "figure.stand"
        case .functional: return "waveform.path.ecg"
        case .peripheralNerve: return "point.3.connected.trianglepath.dotted"
        case .pediatrics: return "figure.and.child.holdinghands"
        case .neuroOncology: return "cross.vial"
        case .trauma: return "exclamationmark.triangle"
        case .vascular: return "drop"
        case .endoscopic: return "camera.metering.center.weighted"
        case .skullBase: return "circle.bottomhalf.filled"
        }
    }

    var tint: Color {
        switch self {
        case .cranial: return Color(red: 0.13, green: 0.45, blue: 0.90)
        case .spine: return Color(red: 0.05, green: 0.56, blue: 0.58)
        case .functional: return Color(red: 0.48, green: 0.34, blue: 0.86)
        case .peripheralNerve: return .indigo
        case .pediatrics: return .pink
        case .neuroOncology: return Color(red: 0.90, green: 0.48, blue: 0.10)
        case .trauma: return .red
        case .vascular: return .crimson
        case .endoscopic: return .cyan
        case .skullBase: return .mint
        }
    }
}

extension Color {
    static let crimson = Color(red: 0.78, green: 0.16, blue: 0.22)
    static let operomeAccent = Color(red: 0.13, green: 0.45, blue: 0.90)
    static let operomeTeal = Color(red: 0.05, green: 0.56, blue: 0.58)
    static let operomeAmber = Color(red: 0.90, green: 0.48, blue: 0.10)
    static let operomeInk = Color(red: 0.08, green: 0.12, blue: 0.18)
}

// MARK: - Urgency

enum CaseUrgency: String, Codable, CaseIterable, Identifiable, Hashable {
    case elective = "Elective"
    case emergency = "Emergency"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .elective: return "calendar"
        case .emergency: return "bolt.fill"
        }
    }
}

// MARK: - Surgical Role

enum SurgicalRole: String, Codable, CaseIterable, Identifiable, Hashable {
    case observer = "Observer"
    case scrubbed = "Scrubbed"
    case firstAssistant = "First Assistant"
    case secondAssistant = "Second Assistant"
    case primarySurgeon = "Primary Surgeon"
    case underSupervision = "Performed under Supervision"
    case independent = "Independent"

    var id: String { rawValue }

    var shortName: String {
        switch self {
        case .observer: return "Obs"
        case .scrubbed: return "Scrub"
        case .firstAssistant: return "1st Asst"
        case .secondAssistant: return "2nd Asst"
        case .primarySurgeon: return "Primary"
        case .underSupervision: return "Supervised"
        case .independent: return "Indep."
        }
    }

    var symbol: String {
        switch self {
        case .observer: return "eye"
        case .scrubbed: return "hands.sparkles"
        case .firstAssistant: return "person.2"
        case .secondAssistant: return "person.3"
        case .primarySurgeon: return "stethoscope"
        case .underSupervision: return "person.badge.shield.checkmark"
        case .independent: return "checkmark.seal.fill"
        }
    }

    var isHandsOn: Bool {
        switch self {
        case .observer: return false
        default: return true
        }
    }

    var isIndependentLike: Bool {
        self == .independent || self == .primarySurgeon
    }
}

// MARK: - Sex

enum PatientSex: String, Codable, CaseIterable, Identifiable, Hashable {
    case male = "Male"
    case female = "Female"
    case other = "Other"

    var id: String { rawValue }
}

// MARK: - Side

enum OperativeSide: String, Codable, CaseIterable, Identifiable, Hashable {
    case left = "Left"
    case right = "Right"
    case bilateral = "Bilateral"
    case midline = "Midline"
    case notApplicable = "N/A"

    var id: String { rawValue }
}

// MARK: - WHO Grade

enum WHOGrade: String, Codable, CaseIterable, Identifiable, Hashable {
    case notApplicable = "N/A"
    case grade1 = "WHO Grade I"
    case grade2 = "WHO Grade II"
    case grade3 = "WHO Grade III"
    case grade4 = "WHO Grade IV"

    var id: String { rawValue }
}

// MARK: - Attachment Type

enum AttachmentKind: String, Codable, CaseIterable, Identifiable, Hashable {
    case photo = "Photo"
    case ct = "CT"
    case mri = "MRI"
    case operativePhoto = "Operative Photo"
    case pdfNote = "PDF Operative Note"
    case histopathology = "Histopathology"
    case video = "Video"
    case other = "Other"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .photo: return "photo"
        case .ct: return "cross.case"
        case .mri: return "waveform"
        case .operativePhoto: return "camera"
        case .pdfNote: return "doc.richtext"
        case .histopathology: return "microbe"
        case .video: return "video"
        case .other: return "paperclip"
        }
    }
}

// MARK: - Outcome Destination

enum OutcomeDestination: String, Codable, CaseIterable, Identifiable, Hashable {
    case extubated = "Extubated"
    case ventilator = "Ventilator"
    case icu = "ICU"
    case hdu = "HDU / Step-down"
    case ward = "Ward"
    case dischargedHome = "Discharged Home"
    case rehab = "Rehabilitation"
    case transferred = "Transferred"
    case sameDay = "Same-day Discharge"
    case hospice = "Hospice / Palliative"
    case unknown = "Unknown"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .extubated: return "lungs.fill"
        case .ventilator: return "wind"
        case .icu: return "cross.case.fill"
        case .hdu: return "bed.double.fill"
        case .ward: return "bed.double"
        case .dischargedHome: return "house.fill"
        case .rehab: return "figure.walk"
        case .transferred: return "arrow.left.arrow.right"
        case .sameDay: return "sun.max.fill"
        case .hospice: return "heart.fill"
        case .unknown: return "questionmark.circle"
        }
    }

    var group: OutcomeGroup {
        switch self {
        case .extubated, .ventilator, .icu, .hdu, .ward:
            return .immediate
        case .dischargedHome, .rehab, .transferred, .sameDay, .hospice:
            return .disposition
        case .unknown:
            return .other
        }
    }
}

enum OutcomeGroup: String, CaseIterable, Identifiable {
    case immediate = "Immediate Post-op"
    case disposition = "Discharge / Disposition"
    case other = "Other"

    var id: String { rawValue }
}

// MARK: - Complications

enum ComplicationCategory: String, CaseIterable, Identifiable {
    case neurological = "Neurological"
    case csfWound = "CSF & Wound"
    case infectious = "Infectious"
    case systemic = "Systemic / Medical"
    case surgical = "Surgical / Hardware"
    case major = "Major Events"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .neurological: return "brain.head.profile"
        case .csfWound: return "drop.triangle"
        case .infectious: return "microbe"
        case .systemic: return "heart.text.square"
        case .surgical: return "wrench.and.screwdriver"
        case .major: return "exclamationmark.octagon"
        }
    }
}

enum ComplicationKind: String, Codable, CaseIterable, Identifiable, Hashable {
    case neuroDeficit = "Neurological Deficit"
    case seizure = "Seizure"
    case stroke = "Stroke / Infarct"
    case cranialNerveInjury = "Cranial Nerve Injury"
    case spinalCordInjury = "Spinal Cord Injury"
    case iomAlert = "IOM Alert / Signal Change"
    case csfLeak = "CSF Leak"
    case pseudomeningocele = "Pseudomeningocele"
    case woundDehiscence = "Wound Dehiscence"
    case ssi = "Surgical Site Infection"
    case meningitis = "Meningitis"
    case shuntInfection = "Shunt / Device Infection"
    case hemorrhage = "Post-op Hemorrhage / Hematoma"
    case hydrocephalus = "Hydrocephalus"
    case pneumocephalus = "Pneumocephalus"
    case hyponatremia = "Hyponatremia / SIADH"
    case dvt = "DVT"
    case pe = "Pulmonary Embolism"
    case pneumonia = "Pneumonia"
    case uti = "UTI"
    case transfusion = "Blood Transfusion"
    case unplannedICU = "Unplanned ICU Admission"
    case readmission = "Readmission"
    case returnToOT = "Return to OT"
    case hardwareFailure = "Hardware / Implant Failure"
    case shuntMalfunction = "Shunt Malfunction"
    case vascularInjury = "Vascular Injury"
    case death = "Death"

    var id: String { rawValue }

    var category: ComplicationCategory {
        switch self {
        case .neuroDeficit, .seizure, .stroke, .cranialNerveInjury, .spinalCordInjury, .iomAlert:
            return .neurological
        case .csfLeak, .pseudomeningocele, .woundDehiscence, .ssi:
            return .csfWound
        case .meningitis, .shuntInfection, .pneumonia, .uti:
            return .infectious
        case .hemorrhage, .hydrocephalus, .pneumocephalus, .hyponatremia, .dvt, .pe, .transfusion:
            return .systemic
        case .unplannedICU, .readmission, .returnToOT, .hardwareFailure, .shuntMalfunction, .vascularInjury:
            return .surgical
        case .death:
            return .major
        }
    }

    var symbol: String {
        switch self {
        case .neuroDeficit: return "figure.walk.motion"
        case .seizure: return "waveform.path.ecg"
        case .stroke: return "brain"
        case .cranialNerveInjury: return "eye.trianglebadge.exclamationmark"
        case .spinalCordInjury: return "figure.stand"
        case .iomAlert: return "waveform.badge.exclamationmark"
        case .csfLeak: return "drop.triangle"
        case .pseudomeningocele: return "drop.fill"
        case .woundDehiscence: return "bandage"
        case .ssi: return "cross.case"
        case .meningitis: return "microbe"
        case .shuntInfection: return "drop.circle"
        case .hemorrhage: return "drop.degreesign.fill"
        case .hydrocephalus: return "drop.triangle.fill"
        case .pneumocephalus: return "cloud"
        case .hyponatremia: return "drop.keypad.rectangle"
        case .dvt: return "figure.seated.side"
        case .pe: return "lungs"
        case .pneumonia: return "lungs.fill"
        case .uti: return "drop.circle.fill"
        case .transfusion: return "cross.vial"
        case .unplannedICU: return "cross.case.fill"
        case .readmission: return "arrow.uturn.backward"
        case .returnToOT: return "arrow.counterclockwise"
        case .hardwareFailure: return "wrench.and.screwdriver"
        case .shuntMalfunction: return "arrow.triangle.2.circlepath"
        case .vascularInjury: return "drop"
        case .death: return "heart.slash"
        }
    }

    static func kinds(in category: ComplicationCategory) -> [ComplicationKind] {
        allCases.filter { $0.category == category }
    }
}

// MARK: - Case Tags

enum CaseTag: String, Codable, CaseIterable, Identifiable, Hashable {
    case difficult = "Difficult"
    case journalClub = "Journal Club"
    case memorable = "Memorable"
    case teaching = "Teaching"
    case complication = "Complication Review"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .difficult: return "exclamationmark.2"
        case .journalClub: return "book"
        case .memorable: return "star.fill"
        case .teaching: return "graduationcap"
        case .complication: return "bandage"
        }
    }
}

// MARK: - Follow-up Outcomes

enum ModifiedRankinScale: String, Codable, CaseIterable, Identifiable, Hashable {
    case notRecorded = "Not recorded"
    case score0 = "0 - No symptoms"
    case score1 = "1 - No significant disability"
    case score2 = "2 - Slight disability"
    case score3 = "3 - Moderate disability"
    case score4 = "4 - Moderately severe disability"
    case score5 = "5 - Severe disability"
    case score6 = "6 - Death"

    var id: String { rawValue }
}

enum GlasgowOutcomeScale: String, Codable, CaseIterable, Identifiable, Hashable {
    case notRecorded = "Not recorded"
    case death = "1 - Death"
    case vegetative = "2 - Vegetative state"
    case severeDisability = "3 - Severe disability"
    case moderateDisability = "4 - Moderate disability"
    case goodRecovery = "5 - Good recovery"

    var id: String { rawValue }
}
