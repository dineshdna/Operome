import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

enum OperomeAIAvailability: Equatable, Sendable {
    case available
    case simulatorNotSupported
    case requiresNewerOS
    case deviceNotEligible
    case appleIntelligenceNotEnabled
    case modelNotReady
    case unavailable(String)

    var isAvailable: Bool {
        self == .available
    }

    var statusMessage: String {
        switch self {
        case .available:
            return "On-device Apple Intelligence ready"
        case .simulatorNotSupported:
            return "Apple Foundation Models inference is not supported in the iOS Simulator. Run on a physical Apple Intelligence device (iOS 26+) to generate AI insights."
        case .requiresNewerOS:
            return "On-device AI insights require iOS 26 or later."
        case .deviceNotEligible:
            return "This device does not support Apple Intelligence."
        case .appleIntelligenceNotEnabled:
            return "Turn on Apple Intelligence in Settings to enable on-device AI insights."
        case .modelNotReady:
            return "On-device model is still downloading or preparing."
        case .unavailable(let reason):
            return reason
        }
    }
}

struct OperomeAnalyticsInsightReport: Equatable, Sendable {
    var headline: String
    var trainingTrajectory: String
    var autonomyAndExposure: String
    var complicationThemes: String
    var topSurgicalPearls: String
    var nextFocusArea: String
}

struct OperomeCaseExtraction: Equatable, Sendable {
    var procedureName: String
    var diagnosis: String
    var specialty: Specialty?
    var urgency: CaseUrgency?
    var role: SurgicalRole?
    var side: OperativeSide?
    var consultantName: String
    var durationMinutes: Int?
    var bloodLossML: Int?
    var microscopeUsed: Bool
    var neuronavigationUsed: Bool
    var endoscopeUsed: Bool
    var whatILearned: String
    var technicalPearls: String
    var mistakesToAvoid: String
}

struct OperomeTagAndNoteSuggestion: Equatable, Sendable {
    var suggestedTags: [CaseTag]
    var polishedLearningNote: String
    var polishedTeachingPoints: String
}

struct OperomeCasePresentationBrief: Equatable, Sendable {
    var clinicalSummary: String
    var operativeHighlights: String
    var keyPearls: String
    var outcomeAndFollowUp: String
}

struct OperomeHandoverEnrichment: Equatable, Sendable {
    var approach: String
    var side: OperativeSide?
    var bloodLossML: Int?
    var implantsUsed: String
    var microscopeUsed: Bool
    var neuronavigationUsed: Bool
    var endoscopeUsed: Bool
    var complicationsNotes: String
}

struct OperomePathologyExtraction: Equatable, Sendable {
    var finalPathology: String
    var whoGrade: WHOGrade?
    var molecularDiagnosis: String
}

struct OperomeProcedurePlaybook: Equatable, Sendable {
    var keyStepsAndPearls: String
    var commonPitfalls: String
    var anatomyHighlights: String
    var preOpChecklist: String
}

struct OperomeMMBrief: Equatable, Sendable {
    var headline: String
    var complicationThemes: String
    var preventiveActions: String
    var discussionPoints: String
}

struct OperomeDuplicateMergeSuggestion: Identifiable, Equatable, Sendable {
    var id: String { "\(canonicalName)|\(duplicateNames.joined(separator: ","))" }
    var canonicalName: String
    var duplicateNames: [String]
    var reason: String
}

struct OperomeMMRootCauseItem: Identifiable, Equatable, Sendable {
    var id: String { "\(category)|\(procedure)" }
    var category: String
    var procedure: String
    var rootCauseSummary: String
    var preventiveAction: String
}

struct OperomeHandoverMapping: Equatable, Sendable {
    var normalizedProcedure: String
    var normalizedDiagnosis: String
    var specialty: Specialty
    var urgency: CaseUrgency
    var side: OperativeSide?
    var suggestedRole: SurgicalRole?
    var notesSummary: String
}

enum OperomeAIError: LocalizedError {
    case unavailable(String)
    case emptyLogbook
    case contextLimitExceeded

    var errorDescription: String? {
        switch self {
        case .unavailable(let message):
            return message
        case .emptyLogbook:
            return "Add at least one surgical case before running AI analysis."
        case .contextLimitExceeded:
            return "The query exceeded the on-device 4,096-token window. Try a narrower question."
        }
    }
}

@MainActor
final class OperomeAIAnalyzer {
    static let shared = OperomeAIAnalyzer()

    private init() {}

    func availability() -> OperomeAIAvailability {
        #if targetEnvironment(simulator)
        return .simulatorNotSupported
        #elseif canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available:
                return .available
            case .unavailable(let reason):
                switch reason {
                case .deviceNotEligible:
                    return .deviceNotEligible
                case .appleIntelligenceNotEnabled:
                    return .appleIntelligenceNotEnabled
                case .modelNotReady:
                    return .modelNotReady
                @unknown default:
                    return .unavailable("On-device model is currently unavailable.")
                }
            }
        }
        return .requiresNewerOS
        #else
        return .requiresNewerOS
        #endif
    }

    func generateAnalyticsReport(
        cases: [SurgicalCaseDTO],
        analytics: AnalyticsSnapshot,
        statistics: StatisticsSummary
    ) async throws -> OperomeAnalyticsInsightReport {
        guard !cases.isEmpty else { throw OperomeAIError.emptyLogbook }

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else {
                throw OperomeAIError.unavailable(status.statusMessage)
            }

            let summaryContext = Self.compactSummary(cases: cases, analytics: analytics, statistics: statistics)
            let notesContext = Self.compactLearningAndComplicationDigest(cases: cases, maxCases: 12)

            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                You are a concise surgical residency analytics assistant for a neurosurgery resident's logbook (Operome).
                Use only the provided precomputed statistics and anonymized case notes. Never invent numbers.
                Keep each field crisp (1-3 sentences), practical, and clinically focused.
                """
            )

            let prompt = """
            Analyze this neurosurgery resident's operative logbook and produce a structured report.

            PRECOMPUTED METRICS:
            \(summaryContext)

            RECENT CASE NOTES & COMPLICATIONS (ANONYMIZED):
            \(notesContext)
            """

            do {
                let response = try await session.respond(
                    to: prompt,
                    generating: GeneratedAnalyticsReport.self
                )
                return response.content.toReport()
            } catch {
                if #available(iOS 27.0, *), case LanguageModelError.contextSizeExceeded = error {
                    throw OperomeAIError.contextLimitExceeded
                }
                if String(describing: error).contains("exceededContextWindowSize") {
                    throw OperomeAIError.contextLimitExceeded
                }
                throw error
            }
        }
        #endif

        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    // MARK: - Streaming Analytics Report

    func streamAnalyticsReport(
        cases: [SurgicalCaseDTO],
        analytics: AnalyticsSnapshot,
        statistics: StatisticsSummary
    ) -> AsyncThrowingStream<OperomeAnalyticsInsightReport, Error> {
        AsyncThrowingStream { continuation in
            Task { @MainActor in
                guard !cases.isEmpty else {
                    continuation.finish(throwing: OperomeAIError.emptyLogbook)
                    return
                }

                #if canImport(FoundationModels)
                if #available(iOS 26.0, *) {
                    let status = availability()
                    guard status.isAvailable else {
                        continuation.finish(throwing: OperomeAIError.unavailable(status.statusMessage))
                        return
                    }

                    let summaryContext = Self.compactSummary(cases: cases, analytics: analytics, statistics: statistics)
                    let notesContext = Self.compactLearningAndComplicationDigest(cases: cases, maxCases: 12)
                    let session = LanguageModelSession(
                        model: SystemLanguageModel.default,
                        instructions: """
                        You are a concise surgical residency analytics assistant for a neurosurgery resident's logbook (Operome).
                        Use only the provided precomputed statistics and anonymized case notes. Never invent numbers.
                        Keep each field crisp (1-3 sentences), practical, and clinically focused.
                        """
                    )

                    let prompt = """
                    Analyze this neurosurgery resident's operative logbook and produce a structured report.

                    PRECOMPUTED METRICS:
                    \(summaryContext)

                    RECENT CASE NOTES & COMPLICATIONS (ANONYMIZED):
                    \(notesContext)
                    """

                    do {
                        let stream = session.streamResponse(to: prompt, generating: GeneratedAnalyticsReport.self)
                        for try await partial in stream {
                            let content = partial.content
                            continuation.yield(
                                OperomeAnalyticsInsightReport(
                                    headline: content.headline ?? "Synthesizing insights…",
                                    trainingTrajectory: content.trainingTrajectory ?? "",
                                    autonomyAndExposure: content.autonomyAndExposure ?? "",
                                    complicationThemes: content.complicationThemes ?? "",
                                    topSurgicalPearls: content.topSurgicalPearls ?? "",
                                    nextFocusArea: content.nextFocusArea ?? ""
                                )
                            )
                        }
                        continuation.finish()
                        return
                    } catch {
                        if #available(iOS 27.0, *), case LanguageModelError.contextSizeExceeded = error {
                            continuation.finish(throwing: OperomeAIError.contextLimitExceeded)
                            return
                        }
                        continuation.finish(throwing: error)
                        return
                    }
                }
                #endif

                continuation.finish(throwing: OperomeAIError.unavailable(availability().statusMessage))
            }
        }
    }

    // MARK: - M&M Root-Cause & Complication Classifier

    func classifyComplications(cases: [SurgicalCaseDTO]) async throws -> [OperomeMMRootCauseItem] {
        let flagged = cases.filter(\.hasComplicationFlag).sorted { $0.date > $1.date }
        guard !flagged.isEmpty else { return [] }

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else {
                throw OperomeAIError.unavailable(status.statusMessage)
            }

            let digest = Self.compactLearningAndComplicationDigest(cases: flagged, maxCases: 10)
            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                Classify neurosurgical complications into root-cause categories:
                Pre-op Planning, Positioning & Exposure, Hemostasis, Closure & CSF Seal, or Post-op Care.
                Provide a concise root cause and actionable preventive measure for each.
                """
            )

            let prompt = "Classify these anonymized complication cases:\n\(digest)"
            do {
                let response = try await session.respond(to: prompt, generating: GeneratedMMRootCauseList.self)
                return response.content.toItems()
            } catch {
                if #available(iOS 27.0, *), case LanguageModelError.contextSizeExceeded = error {
                    throw OperomeAIError.contextLimitExceeded
                }
                throw error
            }
        }
        #endif

        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    // MARK: - Handover-to-Operome Smart Mapper

    func mapHandoverCase(_ handover: HandoverOutboxCase) async throws -> OperomeHandoverMapping {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else {
                throw OperomeAIError.unavailable(status.statusMessage)
            }

            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                Normalize a clinical handover record into structured Operome neurosurgery logbook fields.
                """
            )

            let prompt = """
            Valid specialties: \(Specialty.allCases.map(\.rawValue).joined(separator: ", "))
            Valid urgencies: \(CaseUrgency.allCases.map(\.rawValue).joined(separator: ", "))
            Valid sides: \(OperativeSide.allCases.map(\.rawValue).joined(separator: ", "))
            Valid roles: \(SurgicalRole.allCases.map(\.rawValue).joined(separator: ", "))

            Handover Procedure: \(handover.procedureName)
            Diagnosis: \(handover.diagnosis)
            Care Unit: \(handover.careUnit) | Drains: \(handover.drains)
            Findings: \(handover.intraoperativeFindings.prefix(400))
            """

            do {
                let response = try await session.respond(to: prompt, generating: GeneratedHandoverMapping.self)
                return response.content.toMapping()
            } catch {
                if #available(iOS 27.0, *), case LanguageModelError.contextSizeExceeded = error {
                    throw OperomeAIError.contextLimitExceeded
                }
                throw error
            }
        }
        #endif

        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    // MARK: - Statistics AI Digest

    func generateStatisticsDigest(statistics: StatisticsSummary) async throws -> String {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else {
                throw OperomeAIError.unavailable(status.statusMessage)
            }

            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                Summarize these neurosurgical residency statistics into 3 crisp, actionable bullet points covering volume/trends, risk-stratified safety, and data completeness.
                """
            )

            let prompt = """
            Last 30d: \(statistics.casesLast30Days) (delta vs prior 30d: \(statistics.casesLast30DaysDelta)) | Avg duration: \(statistics.averageDurationMinutes)m (delta: \(statistics.avgDurationDeltaMinutes)m)
            Independent: \(String(format: "%.0f", statistics.independentPercentage))% (delta: \(String(format: "%.0f", statistics.independentPctDelta))%)
            Elective comp: \(String(format: "%.1f", statistics.electiveComplicationRate))% | Emergency comp: \(String(format: "%.1f", statistics.emergencyComplicationRate))% | High-complexity comp: \(String(format: "%.1f", statistics.highComplexityComplicationRate))%
            Shunt cases: \(statistics.shuntCases) (CSF leak: \(statistics.shuntCSFLeakCount), SSI: \(statistics.shuntSSICount))
            Audit readiness: \(String(format: "%.0f", statistics.auditReadinessScore))% (Pending pathology: \(statistics.pendingPathologyCount))
            """

            do {
                let response = try await session.respond(to: prompt)
                return response.content
            } catch {
                if #available(iOS 27.0, *), case LanguageModelError.contextSizeExceeded = error {
                    throw OperomeAIError.contextLimitExceeded
                }
                throw error
            }
        }
        #endif

        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    func askLogbook(
        question: String,
        cases: [SurgicalCaseDTO],
        analytics: AnalyticsSnapshot,
        statistics: StatisticsSummary
    ) async throws -> String {
        guard !cases.isEmpty else { throw OperomeAIError.emptyLogbook }
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else {
                throw OperomeAIError.unavailable(status.statusMessage)
            }

            let statsTool = OperomeStatsTool(cases: cases, analytics: analytics, statistics: statistics)
            let searchTool = OperomeCaseSearchTool(cases: cases)

            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                tools: [statsTool, searchTool],
                instructions: """
                You are an on-device surgical logbook analyst for a neurosurgery resident.
                Always call getLogbookStats for counts, rates, and breakdowns, and searchCases when the user asks about specific procedures, complications, or learning notes.
                Never invent case counts or details. Keep answers concise and structured with bullet points when helpful.
                """
            )

            do {
                let response = try await session.respond(to: trimmed)
                return response.content
            } catch {
                if #available(iOS 27.0, *), case LanguageModelError.contextSizeExceeded = error {
                    throw OperomeAIError.contextLimitExceeded
                }
                if String(describing: error).contains("exceededContextWindowSize") {
                    throw OperomeAIError.contextLimitExceeded
                }
                throw error
            }
        }
        #endif

        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    func generateAppraisalDraft(
        cases: [SurgicalCaseDTO],
        analytics: AnalyticsSnapshot,
        statistics: StatisticsSummary
    ) async throws -> String {
        guard !cases.isEmpty else { throw OperomeAIError.emptyLogbook }

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else {
                throw OperomeAIError.unavailable(status.statusMessage)
            }

            let summaryContext = Self.compactSummary(cases: cases, analytics: analytics, statistics: statistics)
            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                Write a concise, first-person residency portfolio/rotation appraisal summary suitable for a surgical training evaluation.
                Use only the exact figures provided. Keep it to one focused paragraph (90-130 words).
                """
            )

            let prompt = "Draft a rotation appraisal summary from these operative metrics:\n\(summaryContext)"
            do {
                let response = try await session.respond(to: prompt)
                return response.content
            } catch {
                if #available(iOS 27.0, *), case LanguageModelError.contextSizeExceeded = error {
                    throw OperomeAIError.contextLimitExceeded
                }
                if String(describing: error).contains("exceededContextWindowSize") {
                    throw OperomeAIError.contextLimitExceeded
                }
                throw error
            }
        }
        #endif

        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    // MARK: - 1. Voice / Text -> Structured Case Fields & Auto-Tagging

    func parseDictationToCase(_ dictatedText: String) async throws -> OperomeCaseExtraction {
        let trimmed = dictatedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw OperomeAIError.unavailable("Enter or dictate a brief case summary first.")
        }

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else {
                throw OperomeAIError.unavailable(status.statusMessage)
            }

            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                Extract structured neurosurgical case fields from a resident's dictated or typed note.
                Only fill values clearly stated or strongly implied; leave unknown fields empty or nil.
                """
            )

            let prompt = """
            Valid specialties: \(Specialty.allCases.map(\.rawValue).joined(separator: ", "))
            Valid urgencies: \(CaseUrgency.allCases.map(\.rawValue).joined(separator: ", "))
            Valid roles: \(SurgicalRole.allCases.map(\.rawValue).joined(separator: ", "))
            Valid sides: \(OperativeSide.allCases.map(\.rawValue).joined(separator: ", "))

            Case note:
            \(trimmed.prefix(1500))
            """

            do {
                let response = try await session.respond(to: prompt, generating: GeneratedCaseExtraction.self)
                return response.content.toExtraction()
            } catch {
                if #available(iOS 27.0, *), case LanguageModelError.contextSizeExceeded = error {
                    throw OperomeAIError.contextLimitExceeded
                }
                if String(describing: error).contains("exceededContextWindowSize") {
                    throw OperomeAIError.contextLimitExceeded
                }
                throw error
            }
        }
        #endif

        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    func suggestTagsAndPolishNotes(for draft: SurgicalCaseDTO) async throws -> OperomeTagAndNoteSuggestion {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else {
                throw OperomeAIError.unavailable(status.statusMessage)
            }

            let taggingModel = SystemLanguageModel(useCase: .contentTagging)
            let modelToUse = taggingModel.availability == .available ? taggingModel : SystemLanguageModel.default

            let session = LanguageModelSession(
                model: modelToUse,
                instructions: """
                Suggest relevant Operome case tags and polish the resident's learning notes into crisp, professional surgical phrasing.
                """
            )

            let prompt = """
            Valid tags: \(CaseTag.allCases.map(\.rawValue).joined(separator: ", "))
            Procedure: \(draft.procedureName) | Diagnosis: \(draft.diagnosis) | Complexity: \(draft.complexityScore) | Complications: \(draft.hasComplicationFlag)
            What I learned: \(draft.whatILearned.prefix(400))
            Teaching points: \(draft.teachingPoints.prefix(400))
            Notes: \(draft.notes.prefix(400))
            """

            do {
                let response = try await session.respond(to: prompt, generating: GeneratedTagAndNoteSuggestion.self)
                return response.content.toSuggestion()
            } catch {
                if #available(iOS 27.0, *), case LanguageModelError.contextSizeExceeded = error {
                    throw OperomeAIError.contextLimitExceeded
                }
                if String(describing: error).contains("exceededContextWindowSize") {
                    throw OperomeAIError.contextLimitExceeded
                }
                throw error
            }
        }
        #endif

        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    // MARK: - 2. Natural-Language Search -> CaseSearchQuery

    func parseSearchQuery(_ naturalQuery: String) async throws -> CaseSearchQuery {
        let trimmed = naturalQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return CaseSearchQuery() }

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else {
                throw OperomeAIError.unavailable(status.statusMessage)
            }

            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                Convert a natural-language surgical logbook search request into structured filter fields.
                Use exact enum names when applicable; leave unspecified filters nil.
                """
            )

            let prompt = """
            Valid specialties: \(Specialty.allCases.map(\.rawValue).joined(separator: ", "))
            Valid roles: \(SurgicalRole.allCases.map(\.rawValue).joined(separator: ", "))
            Valid urgencies: \(CaseUrgency.allCases.map(\.rawValue).joined(separator: ", "))

            Query: \(trimmed)
            """

            do {
                let response = try await session.respond(to: prompt, generating: GeneratedSearchQuery.self)
                return response.content.toSearchQuery()
            } catch {
                if #available(iOS 27.0, *), case LanguageModelError.contextSizeExceeded = error {
                    throw OperomeAIError.contextLimitExceeded
                }
                if String(describing: error).contains("exceededContextWindowSize") {
                    throw OperomeAIError.contextLimitExceeded
                }
                throw error
            }
        }
        #endif

        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    // MARK: - 3. Pre-Op Pearls & Case Presentation Prep

    func synthesizePreOpPearls(for item: SurgicalCaseDTO, allCases: [SurgicalCaseDTO]) async throws -> String {
        let related = allCases
            .filter { $0.id != item.id }
            .filter {
                (!item.procedureName.isEmpty && $0.procedureName.localizedCaseInsensitiveContains(item.procedureName))
                || (!item.diagnosis.isEmpty && $0.diagnosis.localizedCaseInsensitiveContains(item.diagnosis))
                || $0.specialty == item.specialty
            }
            .sorted { $0.date > $1.date }

        let digest = Self.compactLearningAndComplicationDigest(cases: related, maxCases: 8)

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else {
                throw OperomeAIError.unavailable(status.statusMessage)
            }

            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                Synthesize a concise, bulleted pre-op checklist of surgical pearls and pitfalls to avoid based on the resident's past similar cases.
                """
            )

            let prompt = """
            Target case: \(item.displayTitle) | Dx: \(item.diagnosis) | Specialty: \(item.specialty.rawValue)
            Past similar cases (anonymized):
            \(digest)
            """

            do {
                let response = try await session.respond(to: prompt)
                return response.content
            } catch {
                if #available(iOS 27.0, *), case LanguageModelError.contextSizeExceeded = error {
                    throw OperomeAIError.contextLimitExceeded
                }
                if String(describing: error).contains("exceededContextWindowSize") {
                    throw OperomeAIError.contextLimitExceeded
                }
                throw error
            }
        }
        #endif

        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    func generatePresentationBrief(for item: SurgicalCaseDTO) async throws -> OperomeCasePresentationBrief {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else {
                throw OperomeAIError.unavailable(status.statusMessage)
            }

            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                Format this anonymized neurosurgical case into a crisp 60-second case presentation / journal club brief.
                Do not include patient identifiers.
                """
            )

            let prompt = """
            Procedure: \(item.displayTitle) | Specialty: \(item.specialty.rawValue) | Urgency: \(item.urgency.rawValue) | Role: \(item.role.rawValue)
            Age/Sex: \(item.age)y \(item.sex.rawValue) | Diagnosis: \(item.diagnosis) | Approach: \(item.approach)
            Duration: \(item.durationMinutes)m | EBL: \(item.bloodLossML)mL | Pathology: \(item.finalPathology)
            Complications: \(item.resolvedComplications.map(\.rawValue).joined(separator: ", ")) \(item.complicationsNotes.prefix(200))
            Outcome: \(item.outcome.rawValue) | Follow-up mRS: \(item.followUpMRS.rawValue) | GOS: \(item.followUpGOS.rawValue)
            Pearls: \(item.technicalPearls.prefix(250)) | Learned: \(item.whatILearned.prefix(250)) | Avoid: \(item.mistakesToAvoid.prefix(200))
            """

            do {
                let response = try await session.respond(to: prompt, generating: GeneratedPresentationBrief.self)
                return response.content.toBrief()
            } catch {
                if #available(iOS 27.0, *), case LanguageModelError.contextSizeExceeded = error {
                    throw OperomeAIError.contextLimitExceeded
                }
                if String(describing: error).contains("exceededContextWindowSize") {
                    throw OperomeAIError.contextLimitExceeded
                }
                throw error
            }
        }
        #endif

        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    // MARK: - 4. Portfolio / Export Executive Summary

    func generatePortfolioExecutiveSummary(cases: [SurgicalCaseDTO], rangeSummary: String) async throws -> String {
        guard !cases.isEmpty else { throw OperomeAIError.emptyLogbook }

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else {
                throw OperomeAIError.unavailable(status.statusMessage)
            }

            let stats = AnalyticsEngine.statistics(from: cases)
            let analytics = AnalyticsEngine.analytics(from: cases)
            let summaryContext = Self.compactSummary(cases: cases, analytics: analytics, statistics: stats)

            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                Write a concise, formal executive summary suitable as a cover paragraph for a neurosurgery resident's exported PDF portfolio.
                Use only the exact figures provided. Keep it to 90-130 words.
                """
            )

            let prompt = """
            Export range: \(rangeSummary)
            \(summaryContext)
            """

            do {
                let response = try await session.respond(to: prompt)
                return response.content
            } catch {
                if #available(iOS 27.0, *), case LanguageModelError.contextSizeExceeded = error {
                    throw OperomeAIError.contextLimitExceeded
                }
                if String(describing: error).contains("exceededContextWindowSize") {
                    throw OperomeAIError.contextLimitExceeded
                }
                throw error
            }
        }
        #endif

        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    // MARK: - 5. Dashboard Smart Recap

    func generateDashboardRecap(
        cases: [SurgicalCaseDTO],
        dashboard: DashboardMetrics,
        statistics: StatisticsSummary
    ) async throws -> String {
        guard !cases.isEmpty else { throw OperomeAIError.emptyLogbook }

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else {
                throw OperomeAIError.unavailable(status.statusMessage)
            }

            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                Write a crisp 2-sentence operative recap for the resident's home dashboard.
                Highlight recent volume, autonomy, and any complication or follow-up items worth reviewing.
                """
            )

            let prompt = """
            Total cases: \(dashboard.totalCases) | This month: \(dashboard.casesThisMonth) | Last 30d: \(statistics.casesLast30Days)
            Independent cases: \(dashboard.independentCases) | Assisted: \(dashboard.assistedCases) | Total hours: \(String(format: "%.1f", dashboard.totalOperativeHours))h
            Complication cases: \(statistics.complicationCases) (\(String(format: "%.1f", statistics.complicationRate))%)
            """

            do {
                let response = try await session.respond(to: prompt)
                return response.content
            } catch {
                if #available(iOS 27.0, *), case LanguageModelError.contextSizeExceeded = error {
                    throw OperomeAIError.contextLimitExceeded
                }
                if String(describing: error).contains("exceededContextWindowSize") {
                    throw OperomeAIError.contextLimitExceeded
                }
                throw error
            }
        }
        #endif

        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    // MARK: - Token-Efficient Context Builders (No Patient Identifiers)

    // MARK: - Additional On-Device Workflows

    func enrichHandoverFindings(_ findings: String, procedureName: String) async throws -> OperomeHandoverEnrichment {
        let trimmed = findings.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw OperomeAIError.unavailable("No intraoperative findings to extract.")
        }

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else { throw OperomeAIError.unavailable(status.statusMessage) }

            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                Extract structured neurosurgical operative details from a handover intraoperative findings note.
                Only fill fields clearly supported by the text. Never invent values.
                Allowed OperativeSide values: \(OperativeSide.allCases.map(\.rawValue).joined(separator: ", ")).
                """
            )
            let prompt = "Procedure: \(procedureName)\nIntraoperative findings:\n\(trimmed)"
            let response = try await session.respond(to: prompt, generating: GeneratedHandoverEnrichment.self)
            return response.content.toEnrichment()
        }
        #endif
        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    func extractPathology(from snippet: String) async throws -> OperomePathologyExtraction {
        let trimmed = snippet.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw OperomeAIError.unavailable("Paste a pathology snippet first.")
        }

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else { throw OperomeAIError.unavailable(status.statusMessage) }

            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                Extract structured neuropathology fields from a histopathology report snippet.
                Allowed WHOGrade values: \(WHOGrade.allCases.map(\.rawValue).joined(separator: ", ")).
                Never invent markers not present in the snippet.
                """
            )
            let response = try await session.respond(to: trimmed, generating: GeneratedPathologyExtraction.self)
            return response.content.toExtraction()
        }
        #endif
        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    func synthesizeProcedurePlaybook(procedureName: String, cases: [SurgicalCaseDTO]) async throws -> OperomeProcedurePlaybook {
        let matching = cases.filter {
            $0.procedureName.localizedCaseInsensitiveContains(procedureName)
                && (!$0.technicalPearls.isEmpty || !$0.mistakesToAvoid.isEmpty || !$0.whatILearned.isEmpty || !$0.interestingAnatomy.isEmpty)
        }
        guard !matching.isEmpty else {
            throw OperomeAIError.unavailable("No learning notes or pearls recorded yet for \(procedureName).")
        }

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else { throw OperomeAIError.unavailable(status.statusMessage) }

            let digest = matching.prefix(10).map { item in
                [
                    "Diagnosis: \(item.diagnosis)",
                    item.approach.isEmpty ? nil : "Approach: \(item.approach)",
                    item.technicalPearls.isEmpty ? nil : "Pearls: \(item.technicalPearls)",
                    item.mistakesToAvoid.isEmpty ? nil : "Mistakes: \(item.mistakesToAvoid)",
                    item.interestingAnatomy.isEmpty ? nil : "Anatomy: \(item.interestingAnatomy)",
                    item.whatILearned.isEmpty ? nil : "Learned: \(item.whatILearned)"
                ]
                .compactMap { $0 }
                .joined(separator: " | ")
            }.joined(separator: "\n")

            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                Synthesize a concise personal neurosurgical pre-op playbook strictly from the resident's own logged pearls and mistakes.
                Keep each field to 2-4 crisp bullet points or sentences. Never invent facts not in the notes.
                """
            )
            let prompt = "Procedure: \(procedureName)\n\nRESIDENT NOTES:\n\(digest)"
            let response = try await session.respond(to: prompt, generating: GeneratedProcedurePlaybook.self)
            return response.content.toPlaybook()
        }
        #endif
        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    func generateMMConferenceBrief(cases: [SurgicalCaseDTO]) async throws -> OperomeMMBrief {
        let complicated = cases.filter { $0.hasComplicationFlag || !$0.mistakesToAvoid.isEmpty }
        guard !complicated.isEmpty else {
            throw OperomeAIError.unavailable("No complication or M&M cases logged yet.")
        }

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else { throw OperomeAIError.unavailable(status.statusMessage) }

            let digest = complicated.prefix(12).map { item in
                let comps = item.resolvedComplications.map(\.rawValue).joined(separator: ", ")
                return [
                    "\(item.procedureName) (\(item.diagnosis))",
                    comps.isEmpty ? nil : "Complications: \(comps)",
                    item.complicationsNotes.isEmpty ? nil : "Notes: \(item.complicationsNotes)",
                    item.mistakesToAvoid.isEmpty ? nil : "Lesson: \(item.mistakesToAvoid)"
                ]
                .compactMap { $0 }
                .joined(separator: " | ")
            }.joined(separator: "\n")

            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                Prepare a concise, de-identified neurosurgical Morbidity & Mortality (M&M) review brief from the provided logged cases.
                Focus on patterns, preventable technical/workflow factors, and constructive discussion points. Never invent numbers.
                """
            )
            let response = try await session.respond(to: "CASES:\n\(digest)", generating: GeneratedMMBrief.self)
            return response.content.toBrief()
        }
        #endif
        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    func suggestDuplicateMerges(names: [String], kind: String) async throws -> [OperomeDuplicateMergeSuggestion] {
        let cleaned = Array(Set(names.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty })).sorted()
        guard cleaned.count >= 2 else { return [] }

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = availability()
            guard status.isAvailable else { throw OperomeAIError.unavailable(status.statusMessage) }

            let session = LanguageModelSession(
                model: SystemLanguageModel.default,
                instructions: """
                Identify near-duplicate or inconsistent spellings in a neurosurgery \(kind) list (e.g. 'VP shunt' vs 'Ventriculoperitoneal Shunt', or 'Dr Patel' vs 'Dr. Vikram Patel').
                Only group items that clearly refer to the exact same \(kind). Use exact strings from the provided list. Return an empty list if none are duplicates.
                """
            )
            let prompt = "LIST:\n" + cleaned.prefix(80).joined(separator: "\n")
            let response = try await session.respond(to: prompt, generating: GeneratedDuplicateMergeList.self)
            return response.content.toSuggestions(validNames: Set(cleaned))
        }
        #endif
        throw OperomeAIError.unavailable(availability().statusMessage)
    }

    nonisolated static func compactSummary(
        cases: [SurgicalCaseDTO],
        analytics: AnalyticsSnapshot,
        statistics: StatisticsSummary
    ) -> String {
        let topSpecs = analytics.bySpecialty.prefix(4).map { "\($0.name): \($0.count)" }.joined(separator: ", ")
        let topProcs = statistics.topProcedures.prefix(4).map { "\($0.name) (\($0.count))" }.joined(separator: ", ")
        let topDiags = statistics.topDiagnoses.prefix(4).map { "\($0.name) (\($0.count))" }.joined(separator: ", ")
        let topComps = statistics.complicationBreakdown.filter { $0.count > 0 }.prefix(4)
            .map { "\($0.name) (\($0.count))" }.joined(separator: ", ")
        let equip = analytics.equipmentUsage.filter { $0.count > 0 }.prefix(4)
            .map { "\($0.name): \($0.count)" }.joined(separator: ", ")

        return """
        Total cases: \(cases.count) | Last 30d: \(statistics.casesLast30Days) | Last 90d: \(statistics.casesLast90Days)
        Total hours: \(String(format: "%.1f", statistics.totalOperativeHours))h | Avg duration: \(statistics.averageDurationMinutes)m | Avg complexity: \(String(format: "%.1f", statistics.averageComplexity))
        Roles: Independent \(String(format: "%.0f", statistics.independentPercentage))%, Assistant \(String(format: "%.0f", statistics.assistantPercentage))%, Observer \(String(format: "%.0f", statistics.observerPercentage))%
        Urgency: Elective \(String(format: "%.0f", statistics.electivePercentage))% (\(statistics.electiveCases)), Emergency \(statistics.emergencyCases) (Night: \(statistics.nightEmergencyCases), Weekend: \(statistics.weekendCases))
        Exposure score avg: \(String(format: "%.1f", analytics.averageExposureScore))
        Complication rate: \(String(format: "%.1f", statistics.complicationRate))% (\(statistics.complicationCases) cases) | Mortality: \(String(format: "%.1f", statistics.mortalityRate))% | Return to OT: \(String(format: "%.1f", statistics.unplannedReturnRate))%
        Specialties: \(topSpecs.isEmpty ? "None" : topSpecs)
        Top procedures: \(topProcs.isEmpty ? "None" : topProcs)
        Top diagnoses: \(topDiags.isEmpty ? "None" : topDiags)
        Top complications: \(topComps.isEmpty ? "None" : topComps)
        Equipment: \(equip.isEmpty ? "None" : equip)
        """
    }

    nonisolated static func compactLearningAndComplicationDigest(
        cases: [SurgicalCaseDTO],
        maxCases: Int
    ) -> String {
        let sorted = cases.sorted { $0.date > $1.date }
        let selected = sorted.filter {
            $0.hasComplicationFlag
            || !$0.whatILearned.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !$0.technicalPearls.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !$0.mistakesToAvoid.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }.prefix(maxCases)

        if selected.isEmpty {
            return "No free-text learning or complication notes recorded yet."
        }

        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"

        return selected.map { item in
            var parts: [String] = [
                "[\(df.string(from: item.date))] \(item.displayTitle) | \(item.specialty.rawValue) | \(item.role.rawValue) | \(item.urgency.rawValue)"
            ]
            if !item.diagnosis.isEmpty {
                parts.append("Dx: \(item.diagnosis.prefix(80))")
            }
            if !item.resolvedComplications.isEmpty {
                parts.append("Complications: \(item.resolvedComplications.map(\.rawValue).joined(separator: ", "))")
            }
            if !item.complicationsNotes.isEmpty {
                parts.append("CompNotes: \(item.complicationsNotes.prefix(120))")
            }
            if !item.whatILearned.isEmpty {
                parts.append("Learned: \(item.whatILearned.prefix(120))")
            }
            if !item.technicalPearls.isEmpty {
                parts.append("Pearls: \(item.technicalPearls.prefix(120))")
            }
            if !item.mistakesToAvoid.isEmpty {
                parts.append("Avoid: \(item.mistakesToAvoid.prefix(120))")
            }
            return parts.joined(separator: " | ")
        }.joined(separator: "\n")
    }
}

#if canImport(FoundationModels)
@available(iOS 26.0, *)
@Generable
private struct GeneratedAnalyticsReport {
    @Guide(description: "A 1-sentence headline summarizing overall operative progress.")
    var headline: String

    @Guide(description: "1-3 sentences on case volume trends, specialty mix, and elective vs emergency balance.")
    var trainingTrajectory: String

    @Guide(description: "1-3 sentences on surgical autonomy (independent vs assistant/observer), complexity, and exposure quality.")
    var autonomyAndExposure: String

    @Guide(description: "1-3 sentences summarizing complication patterns and recurring themes from notes, or noting zero complications.")
    var complicationThemes: String

    @Guide(description: "1-3 sentences synthesizing key surgical pearls and lessons learned from recent cases.")
    var topSurgicalPearls: String

    @Guide(description: "1-2 actionable sentences on what to focus on next in training.")
    var nextFocusArea: String

    func toReport() -> OperomeAnalyticsInsightReport {
        OperomeAnalyticsInsightReport(
            headline: headline,
            trainingTrajectory: trainingTrajectory,
            autonomyAndExposure: autonomyAndExposure,
            complicationThemes: complicationThemes,
            topSurgicalPearls: topSurgicalPearls,
            nextFocusArea: nextFocusArea
        )
    }
}

@available(iOS 26.0, *)
private struct OperomeStatsTool: Tool {
    let name = "getLogbookStats"
    let description = "Returns exact precomputed counts, percentages, role distribution, complication rates, and top procedures from the resident's surgical logbook."

    let cases: [SurgicalCaseDTO]
    let analytics: AnalyticsSnapshot
    let statistics: StatisticsSummary

    @Generable
    struct Arguments {
        @Guide(description: "Optional focus area such as 'overview', 'roles', 'complications', or 'specialties'.")
        var focus: String?
    }

    func call(arguments: Arguments) async throws -> String {
        OperomeAIAnalyzer.compactSummary(cases: cases, analytics: analytics, statistics: statistics)
    }
}

@available(iOS 26.0, *)
private struct OperomeCaseSearchTool: Tool {
    let name = "searchCases"
    let description = "Searches anonymized surgical cases by keyword (procedure, diagnosis, consultant, or notes), specialty, or complication status, returning up to 8 recent matches with learning notes."

    let cases: [SurgicalCaseDTO]

    @Generable
    struct Arguments {
        @Guide(description: "Optional search keyword for procedure, diagnosis, or notes.")
        var query: String?

        @Guide(description: "Optional specialty name filter (e.g. Cranial, Spine, Vascular, Trauma, Pediatric, Functional).")
        var specialty: String?

        @Guide(description: "If true, only return cases that had complications.")
        var complicationsOnly: Bool?
    }

    func call(arguments: Arguments) async throws -> String {
        var filtered = cases.sorted { $0.date > $1.date }

        if arguments.complicationsOnly == true {
            filtered = filtered.filter { $0.hasComplicationFlag }
        }

        if let specialty = arguments.specialty?.trimmingCharacters(in: .whitespacesAndNewlines), !specialty.isEmpty {
            filtered = filtered.filter {
                $0.specialty.rawValue.localizedCaseInsensitiveContains(specialty)
            }
        }

        if let query = arguments.query?.trimmingCharacters(in: .whitespacesAndNewlines), !query.isEmpty {
            filtered = filtered.filter {
                $0.procedureName.localizedCaseInsensitiveContains(query)
                || $0.diagnosis.localizedCaseInsensitiveContains(query)
                || $0.whatILearned.localizedCaseInsensitiveContains(query)
                || $0.technicalPearls.localizedCaseInsensitiveContains(query)
                || $0.mistakesToAvoid.localizedCaseInsensitiveContains(query)
                || $0.complicationsNotes.localizedCaseInsensitiveContains(query)
            }
        }

        let top = Array(filtered.prefix(8))
        if top.isEmpty {
            return "No matching cases found."
        }
        return OperomeAIAnalyzer.compactLearningAndComplicationDigest(cases: top, maxCases: 8)
    }
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedCaseExtraction {
    @Guide(description: "Surgical procedure name, or empty string if unknown.")
    var procedureName: String

    @Guide(description: "Primary diagnosis, or empty string if unknown.")
    var diagnosis: String

    @Guide(description: "Exact Specialty rawValue if identifiable, else empty string.")
    var specialtyRaw: String

    @Guide(description: "Exact CaseUrgency rawValue ('Elective' or 'Emergency') if identifiable, else empty string.")
    var urgencyRaw: String

    @Guide(description: "Exact SurgicalRole rawValue if identifiable, else empty string.")
    var roleRaw: String

    @Guide(description: "Exact OperativeSide rawValue if identifiable, else empty string.")
    var sideRaw: String

    @Guide(description: "Consultant/attending name if mentioned, else empty string.")
    var consultantName: String

    @Guide(description: "Duration in minutes if mentioned, else nil.")
    var durationMinutes: Int?

    @Guide(description: "Estimated blood loss in mL if mentioned, else nil.")
    var bloodLossML: Int?

    var microscopeUsed: Bool
    var neuronavigationUsed: Bool
    var endoscopeUsed: Bool

    @Guide(description: "Concise summary of what was learned.")
    var whatILearned: String

    @Guide(description: "Key technical pearls mentioned.")
    var technicalPearls: String

    @Guide(description: "Mistakes or pitfalls to avoid mentioned.")
    var mistakesToAvoid: String

    func toExtraction() -> OperomeCaseExtraction {
        OperomeCaseExtraction(
            procedureName: procedureName,
            diagnosis: diagnosis,
            specialty: Specialty.allCases.first { $0.rawValue.caseInsensitiveCompare(specialtyRaw) == .orderedSame },
            urgency: CaseUrgency.allCases.first { $0.rawValue.caseInsensitiveCompare(urgencyRaw) == .orderedSame },
            role: SurgicalRole.allCases.first { $0.rawValue.caseInsensitiveCompare(roleRaw) == .orderedSame },
            side: OperativeSide.allCases.first { $0.rawValue.caseInsensitiveCompare(sideRaw) == .orderedSame },
            consultantName: consultantName,
            durationMinutes: durationMinutes,
            bloodLossML: bloodLossML,
            microscopeUsed: microscopeUsed,
            neuronavigationUsed: neuronavigationUsed,
            endoscopeUsed: endoscopeUsed,
            whatILearned: whatILearned,
            technicalPearls: technicalPearls,
            mistakesToAvoid: mistakesToAvoid
        )
    }
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedTagAndNoteSuggestion {
    @Guide(description: "List of matching CaseTag rawValues from the valid tags list.")
    var tagNames: [String]

    @Guide(description: "Polished, concise 'What I Learned' note.")
    var polishedLearningNote: String

    @Guide(description: "Polished, concise teaching points.")
    var polishedTeachingPoints: String

    func toSuggestion() -> OperomeTagAndNoteSuggestion {
        let tags = tagNames.compactMap { raw in
            CaseTag.allCases.first { $0.rawValue.caseInsensitiveCompare(raw) == .orderedSame }
        }
        return OperomeTagAndNoteSuggestion(
            suggestedTags: tags,
            polishedLearningNote: polishedLearningNote,
            polishedTeachingPoints: polishedTeachingPoints
        )
    }
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedSearchQuery {
    @Guide(description: "Remaining free-text keyword for diagnosis/notes, or empty string.")
    var keyword: String

    @Guide(description: "Exact Specialty rawValue if requested, else empty string.")
    var specialtyRaw: String

    @Guide(description: "Exact SurgicalRole rawValue if requested, else empty string.")
    var roleRaw: String

    @Guide(description: "Exact CaseUrgency rawValue if requested, else empty string.")
    var urgencyRaw: String

    @Guide(description: "Consultant name if specified, else empty string.")
    var consultant: String

    @Guide(description: "Hospital name if specified, else empty string.")
    var hospital: String

    @Guide(description: "True if user asked for cases with complications, false if without, nil if unspecified.")
    var hasComplications: Bool?

    func toSearchQuery() -> CaseSearchQuery {
        CaseSearchQuery(
            text: keyword,
            hospital: hospital.isEmpty ? nil : hospital,
            consultant: consultant.isEmpty ? nil : consultant,
            specialty: Specialty.allCases.first { $0.rawValue.caseInsensitiveCompare(specialtyRaw) == .orderedSame },
            role: SurgicalRole.allCases.first { $0.rawValue.caseInsensitiveCompare(roleRaw) == .orderedSame },
            urgency: CaseUrgency.allCases.first { $0.rawValue.caseInsensitiveCompare(urgencyRaw) == .orderedSame },
            hasComplications: hasComplications
        )
    }
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedPresentationBrief {
    @Guide(description: "1-2 sentence anonymized clinical presentation and diagnosis.")
    var clinicalSummary: String

    @Guide(description: "1-2 sentences on approach, equipment, duration, and operative role.")
    var operativeHighlights: String

    @Guide(description: "1-2 sentences on key surgical pearls and lessons.")
    var keyPearls: String

    @Guide(description: "1-2 sentences on post-op outcome, complications, and follow-up.")
    var outcomeAndFollowUp: String

    func toBrief() -> OperomeCasePresentationBrief {
        OperomeCasePresentationBrief(
            clinicalSummary: clinicalSummary,
            operativeHighlights: operativeHighlights,
            keyPearls: keyPearls,
            outcomeAndFollowUp: outcomeAndFollowUp
        )
    }
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedHandoverEnrichment {
    @Guide(description: "Surgical approach if mentioned (e.g., Pterional, Retrosigmoid), else empty string.")
    var approach: String

    @Guide(description: "Exact OperativeSide rawValue if mentioned, else empty string.")
    var sideRaw: String

    @Guide(description: "Estimated blood loss in mL if mentioned, else nil.")
    var bloodLossML: Int?

    @Guide(description: "Implants, plates, screws, or shunt valve if mentioned, else empty string.")
    var implantsUsed: String

    @Guide(description: "True if operative microscope was used.")
    var microscopeUsed: Bool

    @Guide(description: "True if neuronavigation was used.")
    var neuronavigationUsed: Bool

    @Guide(description: "True if endoscope was used.")
    var endoscopeUsed: Bool

    @Guide(description: "Any intraoperative complication noted, else empty string.")
    var complicationsNotes: String

    func toEnrichment() -> OperomeHandoverEnrichment {
        OperomeHandoverEnrichment(
            approach: approach,
            side: OperativeSide.allCases.first { $0.rawValue.caseInsensitiveCompare(sideRaw) == .orderedSame },
            bloodLossML: bloodLossML,
            implantsUsed: implantsUsed,
            microscopeUsed: microscopeUsed,
            neuronavigationUsed: neuronavigationUsed,
            endoscopeUsed: endoscopeUsed,
            complicationsNotes: complicationsNotes
        )
    }
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedPathologyExtraction {
    @Guide(description: "Concise final histopathological diagnosis (e.g., Glioblastoma, Meningioma), or empty string.")
    var finalPathology: String

    @Guide(description: "Exact WHOGrade rawValue if mentioned, else empty string.")
    var whoGradeRaw: String

    @Guide(description: "Molecular markers (e.g., IDH-wildtype, MGMT methylated, 1p/19q codeleted), or empty string.")
    var molecularDiagnosis: String

    func toExtraction() -> OperomePathologyExtraction {
        OperomePathologyExtraction(
            finalPathology: finalPathology,
            whoGrade: WHOGrade.allCases.first { $0.rawValue.caseInsensitiveCompare(whoGradeRaw) == .orderedSame },
            molecularDiagnosis: molecularDiagnosis
        )
    }
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedProcedurePlaybook {
    @Guide(description: "2-4 crisp bullet points of key surgical steps and pearls from the notes.")
    var keyStepsAndPearls: String

    @Guide(description: "2-3 common pitfalls or mistakes to avoid from the notes.")
    var commonPitfalls: String

    @Guide(description: "Notable anatomical landmarks or variations noted.")
    var anatomyHighlights: String

    @Guide(description: "Short pre-op checklist derived from past experience.")
    var preOpChecklist: String

    func toPlaybook() -> OperomeProcedurePlaybook {
        OperomeProcedurePlaybook(
            keyStepsAndPearls: keyStepsAndPearls,
            commonPitfalls: commonPitfalls,
            anatomyHighlights: anatomyHighlights,
            preOpChecklist: preOpChecklist
        )
    }
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedMMBrief {
    @Guide(description: "One-line M&M summary headline.")
    var headline: String

    @Guide(description: "2-3 sentences summarizing recurring complication themes.")
    var complicationThemes: String

    @Guide(description: "2-3 concrete preventive actions or workflow improvements.")
    var preventiveActions: String

    @Guide(description: "2-3 constructive discussion questions for M&M conference.")
    var discussionPoints: String

    func toBrief() -> OperomeMMBrief {
        OperomeMMBrief(
            headline: headline,
            complicationThemes: complicationThemes,
            preventiveActions: preventiveActions,
            discussionPoints: discussionPoints
        )
    }
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedDuplicateMergeGroup {
    @Guide(description: "The cleanest canonical name from the provided list.")
    var canonicalName: String

    @Guide(description: "Array of exact duplicate names from the list that should be merged into canonicalName.")
    var duplicateNames: [String]

    @Guide(description: "Short reason why these are duplicates.")
    var reason: String
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedDuplicateMergeList {
    @Guide(description: "List of duplicate merge groups, or empty if no clear duplicates exist.")
    var groups: [GeneratedDuplicateMergeGroup]

    func toSuggestions(validNames: Set<String>) -> [OperomeDuplicateMergeSuggestion] {
        groups.compactMap { group in
            guard validNames.contains(group.canonicalName) else { return nil }
            let dupes = group.duplicateNames.filter { validNames.contains($0) && $0 != group.canonicalName }
            guard !dupes.isEmpty else { return nil }
            return OperomeDuplicateMergeSuggestion(
                canonicalName: group.canonicalName,
                duplicateNames: dupes,
                reason: group.reason
            )
        }
    }
}

// MARK: - Multi-Turn Conversational Memory Session

@MainActor
final class OperomeLogbookChatSession {
    #if canImport(FoundationModels)
    private var sessionStorage: Any?
    #endif

    func reset() {
        #if canImport(FoundationModels)
        sessionStorage = nil
        #endif
    }

    func send(
        _ question: String,
        cases: [SurgicalCaseDTO],
        analytics: AnalyticsSnapshot,
        statistics: StatisticsSummary
    ) async throws -> String {
        guard !cases.isEmpty else { throw OperomeAIError.emptyLogbook }
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let status = OperomeAIAnalyzer.shared.availability()
            guard status.isAvailable else {
                throw OperomeAIError.unavailable(status.statusMessage)
            }

            let session: LanguageModelSession
            if let existing = sessionStorage as? LanguageModelSession {
                session = existing
            } else {
                let statsTool = OperomeStatsTool(cases: cases, analytics: analytics, statistics: statistics)
                let searchTool = OperomeCaseSearchTool(cases: cases)
                session = LanguageModelSession(
                    model: SystemLanguageModel.default,
                    tools: [statsTool, searchTool],
                    instructions: """
                    You are an on-device surgical logbook analyst for a neurosurgery resident.
                    Use getLogbookStats for counts/rates and searchCases for specific procedures, complications, or notes.
                    Remember prior turns in this conversation. Keep answers concise and structured.
                    """
                )
                sessionStorage = session
            }

            do {
                let response = try await session.respond(to: trimmed)
                return response.content
            } catch {
                if #available(iOS 27.0, *), case LanguageModelError.contextSizeExceeded = error {
                    sessionStorage = nil
                    throw OperomeAIError.contextLimitExceeded
                }
                if String(describing: error).contains("exceededContextWindowSize") {
                    sessionStorage = nil
                    throw OperomeAIError.contextLimitExceeded
                }
                throw error
            }
        }
        #endif

        throw OperomeAIError.unavailable(OperomeAIAnalyzer.shared.availability().statusMessage)
    }
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedMMRootCauseItem {
    @Guide(description: "One of: Pre-op Planning, Positioning & Exposure, Hemostasis, Closure & CSF Seal, Post-op Care.")
    var category: String

    @Guide(description: "Procedure name.")
    var procedure: String

    @Guide(description: "1-sentence root cause summary.")
    var rootCauseSummary: String

    @Guide(description: "1-sentence preventive action.")
    var preventiveAction: String
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedMMRootCauseList {
    @Guide(description: "List of classified complication root causes.")
    var items: [GeneratedMMRootCauseItem]

    func toItems() -> [OperomeMMRootCauseItem] {
        items.map {
            OperomeMMRootCauseItem(
                category: $0.category,
                procedure: $0.procedure,
                rootCauseSummary: $0.rootCauseSummary,
                preventiveAction: $0.preventiveAction
            )
        }
    }
}

@available(iOS 26.0, *)
@Generable
private struct GeneratedHandoverMapping {
    var normalizedProcedure: String
    var normalizedDiagnosis: String
    var specialtyRaw: String
    var urgencyRaw: String
    var sideRaw: String
    var suggestedRoleRaw: String
    var notesSummary: String

    func toMapping() -> OperomeHandoverMapping {
        OperomeHandoverMapping(
            normalizedProcedure: normalizedProcedure,
            normalizedDiagnosis: normalizedDiagnosis,
            specialty: Specialty.allCases.first { $0.rawValue.caseInsensitiveCompare(specialtyRaw) == .orderedSame } ?? .cranial,
            urgency: CaseUrgency.allCases.first { $0.rawValue.caseInsensitiveCompare(urgencyRaw) == .orderedSame } ?? .elective,
            side: OperativeSide.allCases.first { $0.rawValue.caseInsensitiveCompare(sideRaw) == .orderedSame },
            suggestedRole: SurgicalRole.allCases.first { $0.rawValue.caseInsensitiveCompare(suggestedRoleRaw) == .orderedSame },
            notesSummary: notesSummary
        )
    }
}
#endif
