import Foundation
import Observation
import Speech
import AVFoundation

enum CaseEditorPreset: Hashable {
    case standard
    case emergency
}

@Observable
@MainActor
final class CaseEditorViewModel {
    enum EntryMode: String, CaseIterable, Identifiable {
        case essential = "Quick Log"
        case full = "Full Details"
        var id: String { rawValue }
    }

    var draft: SurgicalCaseDTO
    var entryMode: EntryMode
    var isSaving = false
    var attemptedSave = false
    var showValidationAlert = false
    var validationMessage = ""
    var isListening = false
    var activeDictationField: DictationField?

    private let initialDraft: SurgicalCaseDTO
    private let isNew: Bool
    enum DictationField {
        case learning, pearls, mistakes, anatomy, teaching, notes
    }

    init(existing: SurgicalCaseDTO? = nil, defaultHospital: String = "", preset: CaseEditorPreset = .standard) {
        if let existing {
            self.draft = existing
            self.initialDraft = existing
            self.isNew = false
            self.entryMode = .full
        } else {
            var blank = SurgicalCaseDTO.blank(hospital: defaultHospital)
            if preset == .emergency {
                blank.urgency = .emergency
                blank.specialty = .trauma
            }
            self.draft = blank
            self.initialDraft = blank
            self.isNew = true
            self.entryMode = .essential
        }
    }

    var hasUnsavedChanges: Bool {
        draft != initialDraft
    }

    var canShowRepeatLastCase: Bool {
        isNew
    }

    var navigationTitle: String {
        isNew ? "New Case" : "Edit Case"
    }

    func applyProcedureSuggestion(_ name: String, category: Specialty?) {
        draft.procedureName = name
        if let category {
            draft.specialty = category
        }
        let lower = name.lowercased()
        if lower.contains("craniotomy") || lower.contains("tumor") || lower.contains("clipping") || lower.contains("microdiscectomy") || lower.contains("mvd") {
            draft.microscopeUsed = true
        }
        if lower.contains("endoscopic") || lower.contains("etv") || lower.contains("transsphenoidal") {
            draft.endoscopeUsed = true
        }
        if draft.approach.isEmpty {
            if lower.contains("pterional") { draft.approach = "Pterional" }
            else if lower.contains("retrosigmoid") { draft.approach = "Retrosigmoid" }
            else if lower.contains("suboccipital") { draft.approach = "Suboccipital" }
            else if lower.contains("transsphenoidal") || lower.contains("endonasal") { draft.approach = "Endonasal Transsphenoidal" }
        }
    }

    func applyTemplateFromLastCase(_ lastCase: SurgicalCaseDTO) {
        draft.hospital = lastCase.hospital
        draft.procedureName = lastCase.procedureName
        draft.specialty = lastCase.specialty
        draft.role = lastCase.role
        draft.consultantName = lastCase.consultantName
        draft.approach = lastCase.approach
        draft.position = lastCase.position
        draft.microscopeUsed = lastCase.microscopeUsed
        draft.neuronavigationUsed = lastCase.neuronavigationUsed
        draft.endoscopeUsed = lastCase.endoscopeUsed
        draft.neurophysiologyMonitoring = lastCase.neurophysiologyMonitoring
        draft.fluoroscopyUsed = lastCase.fluoroscopyUsed
        draft.ultrasoundUsed = lastCase.ultrasoundUsed
        draft.robotAssisted = lastCase.robotAssisted
        Haptics.light()
    }

    func applyConsultant(_ name: String) {
        draft.consultantName = name
    }

    func toggleComplication(_ kind: ComplicationKind) {
        draft.toggleComplication(kind)
        Haptics.light()
    }

    func toggleTag(_ tag: CaseTag) {
        if draft.tags.contains(tag) {
            draft.tags.removeAll { $0 == tag }
        } else {
            draft.tags.append(tag)
        }
        Haptics.light()
    }

    var isProcedureMissing: Bool {
        attemptedSave && draft.procedureName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var isDiagnosisMissing: Bool {
        attemptedSave && draft.diagnosis.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var isHospitalMissing: Bool {
        attemptedSave && draft.hospital.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var isDurationMissing: Bool {
        attemptedSave && draft.durationMinutes <= 0
    }

    var essentialCompletedCount: Int {
        var count = 0
        if !draft.procedureName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { count += 1 }
        if !draft.diagnosis.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { count += 1 }
        if !draft.hospital.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { count += 1 }
        if draft.durationMinutes > 0 { count += 1 }
        return count
    }

    var optionalCompletedCount: Int {
        var count = 0
        if !draft.consultantName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { count += 1 }
        if !draft.approach.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { count += 1 }
        if draft.bloodLossML > 0 { count += 1 }
        if draft.microscopeUsed || draft.neuronavigationUsed || draft.endoscopeUsed || draft.neurophysiologyMonitoring || draft.fluoroscopyUsed || draft.ultrasoundUsed || draft.robotAssisted { count += 1 }
        if !draft.finalPathology.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { count += 1 }
        if draft.hasFollowUp { count += 1 }
        if !draft.whatILearned.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !draft.technicalPearls.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { count += 1 }
        return count
    }

    func validate() -> Bool {
        attemptedSave = true
        var issues: [String] = []
        if draft.procedureName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            issues.append("Procedure is required")
        }
        if draft.diagnosis.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            issues.append("Diagnosis is required")
        }
        if draft.hospital.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            issues.append("Hospital is required")
        }
        if draft.durationMinutes <= 0 {
            issues.append("Duration must be greater than zero")
        }
        if issues.isEmpty { return true }
        validationMessage = issues.joined(separator: "\n")
        showValidationAlert = true
        return false
    }

    func prepareForSave(caseNumberSuggestion: String) {
        if draft.caseNumber.isEmpty {
            draft.caseNumber = caseNumberSuggestion
        }
        draft.complexityScore = AnalyticsEngine.complexityScore(for: draft)
        draft.syncLegacyComplicationFlags()
        draft.updatedAt = .now
        if isNew {
            draft.createdAt = .now
        }
    }

    func replaceDictation(_ text: String) {
        guard let field = activeDictationField else { return }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch field {
        case .learning: draft.whatILearned = trimmed
        case .pearls: draft.technicalPearls = trimmed
        case .mistakes: draft.mistakesToAvoid = trimmed
        case .anatomy: draft.interestingAnatomy = trimmed
        case .teaching: draft.teachingPoints = trimmed
        case .notes: draft.notes = trimmed
        }
    }

    func applyAIExtraction(_ extraction: OperomeCaseExtraction) {
        if !extraction.procedureName.isEmpty { draft.procedureName = extraction.procedureName }
        if !extraction.diagnosis.isEmpty { draft.diagnosis = extraction.diagnosis }
        if let specialty = extraction.specialty { draft.specialty = specialty }
        if let urgency = extraction.urgency { draft.urgency = urgency }
        if let role = extraction.role { draft.role = role }
        if let side = extraction.side { draft.side = side }
        if !extraction.consultantName.isEmpty { draft.consultantName = extraction.consultantName }
        if let duration = extraction.durationMinutes, duration > 0 { draft.durationMinutes = duration }
        if let ebl = extraction.bloodLossML, ebl >= 0 { draft.bloodLossML = ebl }
        if extraction.microscopeUsed { draft.microscopeUsed = true }
        if extraction.neuronavigationUsed { draft.neuronavigationUsed = true }
        if extraction.endoscopeUsed { draft.endoscopeUsed = true }
        if !extraction.whatILearned.isEmpty { draft.whatILearned = extraction.whatILearned }
        if !extraction.technicalPearls.isEmpty { draft.technicalPearls = extraction.technicalPearls }
        if !extraction.mistakesToAvoid.isEmpty { draft.mistakesToAvoid = extraction.mistakesToAvoid }
        Haptics.success()
    }

    func applyAITagAndNoteSuggestion(_ suggestion: OperomeTagAndNoteSuggestion) {
        for tag in suggestion.suggestedTags where !draft.tags.contains(tag) {
            draft.tags.append(tag)
        }
        if !suggestion.polishedLearningNote.isEmpty {
            draft.whatILearned = suggestion.polishedLearningNote
        }
        if !suggestion.polishedTeachingPoints.isEmpty {
            draft.teachingPoints = suggestion.polishedTeachingPoints
        }
        Haptics.success()
    }

    func applyHandoverEnrichment(_ enrichment: OperomeHandoverEnrichment) {
        if !enrichment.approach.isEmpty { draft.approach = enrichment.approach }
        if let side = enrichment.side { draft.side = side }
        if let ebl = enrichment.bloodLossML, ebl >= 0 { draft.bloodLossML = ebl }
        if !enrichment.implantsUsed.isEmpty { draft.implantsUsed = enrichment.implantsUsed }
        if enrichment.microscopeUsed { draft.microscopeUsed = true }
        if enrichment.neuronavigationUsed { draft.neuronavigationUsed = true }
        if enrichment.endoscopeUsed { draft.endoscopeUsed = true }
        if !enrichment.complicationsNotes.isEmpty {
            draft.complicationsNotes = enrichment.complicationsNotes
        }
        Haptics.success()
    }

    func applyPathologyExtraction(_ extraction: OperomePathologyExtraction) {
        if !extraction.finalPathology.isEmpty { draft.finalPathology = extraction.finalPathology }
        if let grade = extraction.whoGrade { draft.whoGrade = grade }
        if !extraction.molecularDiagnosis.isEmpty { draft.molecularDiagnosis = extraction.molecularDiagnosis }
        Haptics.success()
    }
}

/// Lightweight speech helper for learning notes (requires microphone permission at runtime).
@MainActor
final class SpeechDictationController: NSObject, ObservableObject {
    @Published var transcript = ""
    @Published var isRecording = false
    @Published var authorizationDenied = false

    private let audioEngine = AVAudioEngine()
    private var recognizer = SFSpeechRecognizer(locale: Locale.current) ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?

    func requestAuthorizationAsync() async -> Bool {
        let speechGranted = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
        guard speechGranted else {
            authorizationDenied = true
            return false
        }

        let micGranted = await AVAudioApplication.requestRecordPermission()
        authorizationDenied = !micGranted
        return micGranted
    }

    func start() async throws {
        let granted = await requestAuthorizationAsync()
        guard granted else { return }

        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

        request = SFSpeechAudioBufferRecognitionRequest()
        guard let request else { return }
        request.shouldReportPartialResults = true

        let input = audioEngine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        if #available(iOS 27.0, *) {
            try input.__installTap(onBus: 0, bufferSize: 1024, format: format, error: ()) { buffer, _ in
                request.append(buffer)
            }
        } else {
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                request.append(buffer)
            }
        }

        audioEngine.prepare()
        try audioEngine.start()
        isRecording = true

        task = recognizer?.recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }
            if let result {
                Task { @MainActor in
                    self.transcript = result.bestTranscription.formattedString
                }
            }
            if error != nil || result?.isFinal == true {
                Task { @MainActor in
                    self.stop()
                }
            }
        }
    }

    func stop() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        isRecording = false
    }
}
