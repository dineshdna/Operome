import Foundation
import Observation
import Speech
import AVFoundation

@Observable
@MainActor
final class CaseEditorViewModel {
    var draft: SurgicalCaseDTO
    var isSaving = false
    var showValidationAlert = false
    var validationMessage = ""
    var isListening = false
    var activeDictationField: DictationField?

    private let isNew: Bool
    enum DictationField {
        case learning, pearls, mistakes, anatomy, teaching, notes
    }

    init(existing: SurgicalCaseDTO? = nil, defaultHospital: String = "") {
        if let existing {
            self.draft = existing
            self.isNew = false
        } else {
            self.draft = .blank(hospital: defaultHospital)
            self.isNew = true
        }
    }

    var navigationTitle: String {
        isNew ? "New Case" : "Edit Case"
    }

    func applyProcedureSuggestion(_ name: String, category: Specialty?) {
        draft.procedureName = name
        if let category {
            draft.specialty = category
        }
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

    func validate() -> Bool {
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
}

/// Lightweight speech helper for learning notes (requires microphone permission at runtime).
@MainActor
final class SpeechDictationController: NSObject, ObservableObject {
    @Published var transcript = ""
    @Published var isRecording = false
    @Published var authorizationDenied = false

    private let audioEngine = AVAudioEngine()
    private var recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?

    func requestAuthorization() {
        SFSpeechRecognizer.requestAuthorization { status in
            Task { @MainActor in
                self.authorizationDenied = status != .authorized
            }
        }
    }

    func start() throws {
        requestAuthorization()
        guard !authorizationDenied else { return }

        request = SFSpeechAudioBufferRecognitionRequest()
        guard let request else { return }
        request.shouldReportPartialResults = true

        let input = audioEngine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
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
        isRecording = false
    }
}
