import Foundation
import SwiftData

enum SeedData {
    static let defaultProcedures: [(String, Specialty, [String])] = [
        // Cranial
        ("Craniotomy", .cranial, ["crani"]),
        ("Awake Craniotomy", .cranial, ["awake crani", "mapping"]),
        ("Burr Hole Evacuation", .cranial, ["burr hole", "SDH tap"]),
        ("Stereotactic Biopsy", .cranial, ["stereotaxy", "frame biopsy"]),
        ("Cranioplasty", .cranial, ["autologous bone", "PEEK cranioplasty"]),
        ("Convexity Meningioma Excision", .cranial, ["meningioma"]),
        ("Chiari Decompression", .cranial, ["foramen magnum decompression", "CM-I"]),
        ("Subdural Hematoma Evacuation", .cranial, ["SDH evacuation"]),
        ("Orbitotomy", .cranial, ["orbital approach"]),
        ("Temporal Lobectomy", .cranial, ["epilepsy surgery"]),
        ("Corpus Callosotomy", .cranial, ["callosotomy"]),
        ("Craniosynostosis Repair", .cranial, ["vault remodeling"]),

        // Spine
        ("ACDF", .spine, ["anterior cervical discectomy", "ACDF"]),
        ("Corpectomy", .spine, ["vertebrectomy", "corpectomy"]),
        ("Laminectomy", .spine, ["laminoplasty", "decompression"]),
        ("Microdiscectomy", .spine, ["lumbar discectomy", "microdiscectomy"]),
        ("TLIF", .spine, ["transforaminal lumbar interbody fusion"]),
        ("PLIF", .spine, ["posterior lumbar interbody fusion"]),
        ("ALIF", .spine, ["anterior lumbar interbody fusion"]),
        ("OLIF", .spine, ["oblique lateral interbody fusion"]),
        ("XLIF", .spine, ["lateral interbody fusion", "LLIF"]),
        ("Pedicle Screw Fixation", .spine, ["PSF", "instrumentation"]),
        ("Cervical Laminoplasty", .spine, ["open door laminoplasty"]),
        ("Posterior Cervical Fusion", .spine, ["PCF", "lateral mass screws"]),
        ("Occipito-Cervical Fusion", .spine, ["OC fusion", "O-C fusion"]),
        ("C1-C2 Fusion", .spine, ["atlantoaxial fusion", "Goel-Harms"]),
        ("Odontoid Screw Fixation", .spine, ["dens screw"]),
        ("Thoracic Discectomy", .spine, ["thoracic decompression"]),
        ("Thoracic Corpectomy", .spine, ["thoracic vertebrectomy"]),
        ("Vertebroplasty", .spine, ["cement augmentation"]),
        ("Kyphoplasty", .spine, ["balloon kyphoplasty"]),
        ("Spinal Tumor Resection", .spine, ["intradural tumor", "extradural tumor"]),
        ("Spinal Cord Stimulator Implant", .spine, ["SCS", "neuromodulation"]),

        // Functional
        ("Microvascular Decompression", .functional, ["MVD", "trigeminal neuralgia"]),
        ("Functional DBS", .functional, ["deep brain stimulation", "DBS"]),
        ("Baclofen Pump", .functional, ["ITB", "intrathecal baclofen"]),
        ("Trigeminal RF", .functional, ["radiofrequency rhizotomy", "TGN RF"]),
        ("Rhizotomy", .functional, ["selective rhizotomy"]),
        ("Vagus Nerve Stimulator", .functional, ["VNS", "epilepsy"]),
        ("Responsive Neurostimulation", .functional, ["RNS"]),
        ("Spinal Cord Stimulation", .functional, ["SCS trial", "SCS implant"]),
        ("DREZ Lesioning", .functional, ["dorsal root entry zone"]),
        ("Motor Cortex Stimulation", .functional, ["MCS"]),
        ("Epilepsy Grid Implantation", .functional, ["subdural grid", "strip electrodes"]),

        // Peripheral nerve
        ("Peripheral Nerve Repair", .peripheralNerve, ["neurorrhaphy", "nerve coaptation"]),
        ("Carpal Tunnel Release", .peripheralNerve, ["CTR", "median nerve decompression"]),
        ("Ulnar Nerve Decompression", .peripheralNerve, ["cubital tunnel"]),
        ("Guyon's Canal Release", .peripheralNerve, ["ulnar tunnel wrist"]),
        ("Brachial Plexus Exploration", .peripheralNerve, ["plexus repair"]),
        ("Nerve Graft", .peripheralNerve, ["autograft", "cable graft"]),
        ("Nerve Transfer", .peripheralNerve, ["neurotization"]),
        ("Tarsal Tunnel Release", .peripheralNerve, ["posterior tibial nerve"]),
        ("Meralgia Paresthetica Release", .peripheralNerve, ["lateral femoral cutaneous"]),

        // Pediatrics
        ("VP Shunt", .pediatrics, ["ventriculoperitoneal", "VPS"]),
        ("ETV", .pediatrics, ["endoscopic third ventriculostomy"]),
        ("ETV+CPC", .pediatrics, ["choroid plexus cauterization"]),
        ("Endoscopic Fenestration", .pediatrics, ["cyst fenestration"]),
        ("Myelomeningocele Repair", .pediatrics, ["MMC repair", "spina bifida"]),
        ("Tethered Cord Release", .pediatrics, ["detethering"]),
        ("Endoscopic Colloid Cyst Removal", .pediatrics, ["colloid cyst"]),
        ("Growing Rod Insertion", .pediatrics, ["early onset scoliosis"]),
        ("Endoscopic Aqueductoplasty", .pediatrics, ["aqueduct stent"]),

        // Neuro-oncology
        ("Tumor Excision", .neuroOncology, ["tumor resection", "oncology"]),
        ("Glioma Resection", .neuroOncology, ["high-grade glioma", "low-grade glioma"]),
        ("Metastasectomy", .neuroOncology, ["brain metastasis"]),
        ("Brainstem Biopsy", .neuroOncology, ["DIPG biopsy", "brainstem"]),
        ("Awake Tumor Resection", .neuroOncology, ["mapping", "language mapping"]),
        ("Pituitary Adenoma Resection", .neuroOncology, ["pituitary tumor"]),
        ("Skull Base Meningioma Excision", .neuroOncology, ["skull base meningioma"]),
        ("Intraventricular Tumor Excision", .neuroOncology, ["choroid plexus tumor", "ependymoma"]),

        // Trauma
        ("Decompressive Craniectomy", .trauma, ["DC", "craniectomy"]),
        ("Evacuation of ICH", .trauma, ["hematoma evacuation", "intracerebral hemorrhage"]),
        ("EVD Insertion", .trauma, ["external ventricular drain"]),
        ("EDH Evacuation", .trauma, ["epidural hematoma"]),
        ("Penetrating Brain Injury Exploration", .trauma, ["PBI", "missile injury"]),
        ("Decompressive Hemicraniectomy", .trauma, ["malignant MCA infarct"]),
        ("Traumatic SDH Evacuation", .trauma, ["acute SDH"]),
        ("Depressed Skull Fracture Elevation", .trauma, ["skull fracture"]),
        ("Spinal Trauma Decompression", .trauma, ["burst fracture", "cord compression"]),

        // Vascular
        ("Aneurysm Clipping", .vascular, ["clipping", "aneurysm"]),
        ("Aneurysm Coiling", .vascular, ["endovascular coiling", "EVT"]),
        ("Bypass", .vascular, ["EC-IC", "STA-MCA", "superficial temporal artery"]),
        ("AVM Excision", .vascular, ["arteriovenous malformation"]),
        ("Cavernous Malformation Excision", .vascular, ["cavernoma"]),
        ("DAVF Obliteration", .vascular, ["dural arteriovenous fistula"]),
        ("Carotid Endarterectomy", .vascular, ["CEA"]),
        ("Vertebral Artery Decompression", .vascular, ["V3 segment"]),
        ("Moyamoya Bypass", .vascular, ["EDAS", "indirect bypass"]),
        ("Stent-Assisted Coiling", .vascular, ["flow diverter", "stent coiling"]),

        // Endoscopic
        ("Endoscopic Transsphenoidal", .endoscopic, ["TSS", "pituitary"]),
        ("Endoscopic Colloid Cyst Fenestration", .endoscopic, ["colloid cyst"]),
        ("Endoscopic Biopsy", .endoscopic, ["ventricular biopsy"]),
        ("Endoscopic Third Ventriculostomy", .endoscopic, ["ETV"]),
        ("Endoscopic Aqueductoplasty", .endoscopic, ["aqueductoplasty"]),
        ("Endoscopic Tumor Resection", .endoscopic, ["intraventricular endoscopy"]),

        // Skull base
        ("Skull Base Approach", .skullBase, ["pterional", "orbitozygomatic"]),
        ("Retrosigmoid Approach", .skullBase, ["CPA tumor", "acoustic neuroma"]),
        ("Far Lateral Approach", .skullBase, ["foramen magnum", "PICA aneurysm"]),
        ("Anterior Petrosectomy", .skullBase, ["Kawase", "petrous apex"]),
        ("Subtemporal Approach", .skullBase, ["temporal lobe elevation"]),
        ("Transpetrosal Approach", .skullBase, ["combined petrosal"]),
        ("Transoral Odontoidectomy", .skullBase, ["odontoid resection"]),
        ("Expanded Endonasal Approach", .skullBase, ["EEA", "clival"]),
        ("Presigmoid Approach", .skullBase, ["petroclival"])
    ]

    @MainActor
    static func seedIfNeeded(context: ModelContext, includeDemoCases: Bool = true) {
        seedDefaultProcedures(context: context)

        let prefsCount = (try? context.fetchCount(FetchDescriptor<AppPreferences>())) ?? 0
        if prefsCount == 0 {
            context.insert(AppPreferences(defaultHospital: "University Neurosurgery Centre", residentName: "Resident"))
        }

        if includeDemoCases {
            let consultantCount = (try? context.fetchCount(FetchDescriptor<Consultant>())) ?? 0
            if consultantCount == 0 {
                for name in sampleConsultants {
                    context.insert(Consultant(name: name, isCustom: false))
                }
            }

            let caseCount = (try? context.fetchCount(FetchDescriptor<SurgicalCase>())) ?? 0
            if caseCount == 0 {
                seedDemoCases(context: context)
            }
        }

        try? context.save()
    }

    @MainActor
    private static func seedDefaultProcedures(context: ModelContext) {
        let existing = (try? context.fetch(FetchDescriptor<ProcedureTemplate>())) ?? []
        let existingNames = Set(existing.map { $0.name.lowercased() })

        for item in defaultProcedures {
            guard !existingNames.contains(item.0.lowercased()) else { continue }
            context.insert(
                ProcedureTemplate(
                    name: item.0,
                    category: item.1,
                    aliases: item.2,
                    isCustom: false
                )
            )
        }
    }

    static let sampleConsultants = [
        "Dr. A. Krishnan",
        "Dr. Meera Rao",
        "Dr. S. Banerjee",
        "Dr. Vikram Patel",
        "Dr. N. Okonkwo"
    ]

    @MainActor
    private static func seedDemoCases(context: ModelContext) {
        struct Demo {
            let diagnosis: String
            let procedure: String
            let specialty: Specialty
            let role: SurgicalRole
            let urgency: CaseUrgency
            let duration: Int
            let consultant: String
            let spinalLevel: String
        }

        let calendar = Calendar.current
        let demos: [Demo] = [
            .init(diagnosis: "Glioblastoma", procedure: "Tumor Excision", specialty: .neuroOncology, role: .firstAssistant, urgency: .elective, duration: 280, consultant: "Dr. A. Krishnan", spinalLevel: ""),
            .init(diagnosis: "Cervical Myelopathy", procedure: "ACDF", specialty: .spine, role: .scrubbed, urgency: .elective, duration: 150, consultant: "Dr. Meera Rao", spinalLevel: "C5-C6"),
            .init(diagnosis: "ACom Aneurysm", procedure: "Aneurysm Clipping", specialty: .vascular, role: .observer, urgency: .elective, duration: 320, consultant: "Dr. S. Banerjee", spinalLevel: ""),
            .init(diagnosis: "Acute SDH", procedure: "Decompressive Craniectomy", specialty: .trauma, role: .scrubbed, urgency: .emergency, duration: 110, consultant: "Dr. Vikram Patel", spinalLevel: ""),
            .init(diagnosis: "Hydrocephalus", procedure: "VP Shunt", specialty: .pediatrics, role: .underSupervision, urgency: .elective, duration: 90, consultant: "Dr. N. Okonkwo", spinalLevel: ""),
            .init(diagnosis: "Trigeminal Neuralgia", procedure: "Microvascular Decompression", specialty: .functional, role: .secondAssistant, urgency: .elective, duration: 180, consultant: "Dr. A. Krishnan", spinalLevel: ""),
            .init(diagnosis: "Lumbar Stenosis", procedure: "TLIF", specialty: .spine, role: .independent, urgency: .elective, duration: 210, consultant: "Dr. Meera Rao", spinalLevel: "L4-L5"),
            .init(diagnosis: "Pituitary Adenoma", procedure: "Endoscopic Transsphenoidal", specialty: .endoscopic, role: .firstAssistant, urgency: .elective, duration: 160, consultant: "Dr. S. Banerjee", spinalLevel: ""),
            .init(diagnosis: "Chiari I", procedure: "Chiari Decompression", specialty: .cranial, role: .scrubbed, urgency: .elective, duration: 200, consultant: "Dr. Vikram Patel", spinalLevel: ""),
            .init(diagnosis: "EDH", procedure: "Craniotomy", specialty: .trauma, role: .primarySurgeon, urgency: .emergency, duration: 95, consultant: "Dr. N. Okonkwo", spinalLevel: ""),
            .init(diagnosis: "Parkinson Disease", procedure: "Functional DBS", specialty: .functional, role: .observer, urgency: .elective, duration: 240, consultant: "Dr. A. Krishnan", spinalLevel: ""),
            .init(diagnosis: "Lumbar Disc Herniation", procedure: "Laminectomy", specialty: .spine, role: .scrubbed, urgency: .elective, duration: 100, consultant: "Dr. Meera Rao", spinalLevel: "L5-S1")
        ]

        for (index, demo) in demos.enumerated() {
            let daysAgo = index * 9 + (index % 3)
            let date = calendar.date(byAdding: .day, value: -daysAgo, to: .now) ?? .now
            let hourDate = calendar.date(bySettingHour: 8 + (index % 10), minute: 30, second: 0, of: date) ?? date

            let model = SurgicalCase(
                date: hourDate,
                hospital: "University Neurosurgery Centre",
                otNumber: "OT-\(index % 4 + 1)",
                caseNumber: String(format: "NS-%04d", 100 + index),
                uhid: String(format: "UHID%06d", 240000 + index),
                patientInitials: ["A.K.", "R.S.", "M.P.", "J.D.", "S.T.", "P.N."][index % 6],
                age: 18 + (index * 7) % 60,
                sex: index % 2 == 0 ? .male : .female,
                diagnosis: demo.diagnosis,
                procedureName: demo.procedure,
                urgency: demo.urgency,
                specialty: demo.specialty,
                role: demo.role,
                consultantName: demo.consultant,
                approach: demo.specialty == .spine ? "Posterior" : "Pterional",
                position: demo.specialty == .spine ? "Prone" : "Supine",
                side: .right,
                durationMinutes: demo.duration,
                bloodLossML: 150 + index * 20,
                microscopeUsed: true,
                neuronavigationUsed: index % 3 == 0,
                ultrasoundUsed: false,
                neurophysiologyMonitoring: demo.specialty == .spine || demo.specialty == .functional,
                fluoroscopyUsed: demo.specialty == .spine,
                endoscopeUsed: demo.specialty == .endoscopic,
                robotAssisted: false,
                navigationSystem: index % 3 == 0 ? "StealthStation" : "",
                implantsUsed: demo.specialty == .spine ? "Cage + screws" : "",
                shuntValve: demo.procedure.contains("Shunt") ? "Programmable valve" : "",
                drains: index % 2 == 0 ? "Subgaleal" : "",
                closureType: "Watertight dural closure",
                spinalLevel: demo.spinalLevel,
                finalPathology: demo.specialty == .neuroOncology ? "GBM IDH-wildtype" : "",
                whoGrade: demo.specialty == .neuroOncology ? .grade4 : .notApplicable,
                molecularDiagnosis: demo.specialty == .neuroOncology ? "IDH-wt, MGMT unmethylated" : "",
                outcome: [OutcomeDestination.icu, .ward, .dischargedHome, .icu, .ward, .rehab, .dischargedHome, .ward, .extubated, .icu, .ward, .sameDay][index],
                complications: {
                    switch index {
                    case 1: [ComplicationKind.iomAlert]
                    case 2: [ComplicationKind.csfLeak, .pneumocephalus]
                    case 3: [ComplicationKind.hemorrhage, .unplannedICU]
                    case 4: [ComplicationKind.shuntMalfunction]
                    case 6: [ComplicationKind.ssi]
                    case 9: [ComplicationKind.neuroDeficit]
                    default: []
                    }
                }(),
                whatILearned: "Key steps and decision points reviewed with consultant.",
                technicalPearls: "Maintain meticulous hemostasis at every layer.",
                complexityScore: demo.urgency == .emergency ? 7 : 4 + (index % 3),
                tags: index % 4 == 0 ? [.memorable] : (index == 2 ? [.complication] : [])
            )
            model.syncLegacyComplicationFlags()
            context.insert(model)
        }
    }
}
