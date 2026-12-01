import Foundation

struct ICD10CodeEntry: Identifiable, Hashable, Sendable {
    var id: String { code }
    let code: String
    let title: String
    let specialty: Specialty
}

enum ICD10NeurosurgeryCatalog {
    static let entries: [ICD10CodeEntry] = [
        // Neuro-Oncology
        .init(code: "C71.9", title: "Malignant neoplasm of brain, unspecified (Glioma / GBM)", specialty: .neuroOncology),
        .init(code: "C71.1", title: "Malignant neoplasm of frontal lobe", specialty: .neuroOncology),
        .init(code: "C71.2", title: "Malignant neoplasm of temporal lobe", specialty: .neuroOncology),
        .init(code: "C71.6", title: "Malignant neoplasm of cerebellum", specialty: .neuroOncology),
        .init(code: "C79.31", title: "Secondary malignant neoplasm of brain (Brain metastasis)", specialty: .neuroOncology),
        .init(code: "D32.0", title: "Benign neoplasm of cerebral meninges (Meningioma)", specialty: .neuroOncology),
        .init(code: "D32.1", title: "Benign neoplasm of spinal meninges", specialty: .neuroOncology),
        .init(code: "D33.3", title: "Benign neoplasm of cranial nerves (Vestibular schwannoma)", specialty: .skullBase),
        .init(code: "D35.2", title: "Benign neoplasm of pituitary gland (Pituitary adenoma)", specialty: .skullBase),
        .init(code: "D44.4", title: "Neoplasm of uncertain behavior of craniopharyngeal duct (Craniopharyngioma)", specialty: .skullBase),

        // Vascular
        .init(code: "I60.9", title: "Nontraumatic subarachnoid hemorrhage (Aneurysmal SAH)", specialty: .vascular),
        .init(code: "I61.9", title: "Nontraumatic intracerebral hemorrhage", specialty: .vascular),
        .init(code: "I67.1", title: "Cerebral aneurysm, nonruptured", specialty: .vascular),
        .init(code: "Q28.2", title: "Arteriovenous malformation of cerebral vessels (AVM)", specialty: .vascular),
        .init(code: "D18.02", title: "Hemangioma of intracranial structures (Cavernoma)", specialty: .vascular),
        .init(code: "I67.5", title: "Moyamoya disease", specialty: .vascular),

        // Trauma
        .init(code: "S06.5X0A", title: "Traumatic subdural hemorrhage (Acute / Chronic SDH)", specialty: .trauma),
        .init(code: "S06.4X0A", title: "Epidural hemorrhage (EDH)", specialty: .trauma),
        .init(code: "S06.300A", title: "Focal traumatic brain injury / Contusion", specialty: .trauma),
        .init(code: "S02.19XA", title: "Fracture of base of skull / Depressed skull fracture", specialty: .trauma),
        .init(code: "S14.109A", title: "Unspecified injury of cervical spinal cord", specialty: .trauma),
        .init(code: "S24.109A", title: "Unspecified injury of thoracic spinal cord", specialty: .trauma),

        // Spine
        .init(code: "M50.00", title: "Cervical disc disorder with myelopathy", specialty: .spine),
        .init(code: "M50.10", title: "Cervical disc disorder with radiculopathy", specialty: .spine),
        .init(code: "M48.02", title: "Spinal stenosis, cervical region", specialty: .spine),
        .init(code: "M51.16", title: "Intervertebral disc disorders with radiculopathy, lumbar", specialty: .spine),
        .init(code: "M51.26", title: "Other intervertebral disc displacement, lumbar (PID)", specialty: .spine),
        .init(code: "M48.06", title: "Spinal stenosis, lumbar region", specialty: .spine),
        .init(code: "M43.16", title: "Spondylolisthesis, lumbar region", specialty: .spine),
        .init(code: "M46.20", title: "Osteomyelitis of vertebra / Spondylodiscitis", specialty: .spine),

        // Pediatric & Hydrocephalus
        .init(code: "G91.0", title: "Communicating hydrocephalus", specialty: .pediatrics),
        .init(code: "G91.1", title: "Obstructive hydrocephalus", specialty: .pediatrics),
        .init(code: "G91.2", title: "Normal-pressure hydrocephalus (NPH)", specialty: .cranial),
        .init(code: "Q07.00", title: "Arnold-Chiari syndrome (Chiari I malformation)", specialty: .pediatrics),
        .init(code: "Q05.9", title: "Spina bifida / Myelomeningocele", specialty: .pediatrics),
        .init(code: "Q75.0", title: "Craniosynostosis", specialty: .pediatrics),
        .init(code: "T85.09XA", title: "Mechanical complication of ventricular intracranial shunt", specialty: .pediatrics),

        // Functional & Cranial
        .init(code: "G50.0", title: "Trigeminal neuralgia", specialty: .functional),
        .init(code: "G51.3", title: "Hemifacial spasm", specialty: .functional),
        .init(code: "G40.209", title: "Localization-related symptomatic epilepsy", specialty: .functional),
        .init(code: "G20", title: "Parkinson's disease (DBS candidate)", specialty: .functional),
        .init(code: "G06.0", title: "Intracranial abscess and granuloma", specialty: .cranial),
        .init(code: "G96.0", title: "Cerebrospinal fluid leak", specialty: .cranial)
    ]

    static func search(_ query: String) -> [ICD10CodeEntry] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return entries }
        return entries.filter {
            $0.code.localizedCaseInsensitiveContains(q) || $0.title.localizedCaseInsensitiveContains(q)
        }
    }
}
