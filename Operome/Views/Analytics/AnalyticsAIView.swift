import SwiftUI

struct AnalyticsAICard: View {
    @Environment(AppStore.self) private var store

    var filteredCases: [SurgicalCaseDTO]? = nil
    var filteredAnalytics: AnalyticsSnapshot? = nil
    var filteredStatistics: StatisticsSummary? = nil

    @State private var availability: OperomeAIAvailability = OperomeAIAnalyzer.shared.availability()
    @State private var report: OperomeAnalyticsInsightReport?
    @State private var mmRootCauses: [OperomeMMRootCauseItem] = []
    @State private var appraisalDraft: String?
    @State private var isGeneratingReport = false
    @State private var isClassifyingMM = false
    @State private var isGeneratingAppraisal = false
    @State private var errorMessage: String?
    @State private var showAskSheet = false

    private var activeCases: [SurgicalCaseDTO] { filteredCases ?? store.cases }
    private var activeAnalytics: AnalyticsSnapshot { filteredAnalytics ?? store.analytics }
    private var activeStatistics: StatisticsSummary { filteredStatistics ?? store.statistics }

    var body: some View {
        if store.preferences.aiEnabled {
            GlassCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(
                        title: "On-Device AI Analysis",
                        subtitle: "Private Apple Intelligence synthesis over your logbook",
                        systemImage: "sparkles"
                    )

                    if availability.isAvailable {
                        actionRow

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundStyle(OperomeTheme.danger)
                        }

                        if isGeneratingReport && report == nil {
                            ProgressView("Streaming operative insights…")
                                .font(.subheadline)
                                .padding(.vertical, 6)
                        }
                        if let report {
                            reportView(report)
                        }

                        if isClassifyingMM {
                            ProgressView("Classifying complication root causes…")
                                .font(.subheadline)
                                .padding(.vertical, 6)
                        } else if !mmRootCauses.isEmpty {
                            mmRootCausesView(mmRootCauses)
                        }

                        if isGeneratingAppraisal {
                            ProgressView("Drafting rotation appraisal…")
                                .font(.subheadline)
                                .padding(.vertical, 6)
                        } else if let appraisalDraft {
                            appraisalView(appraisalDraft)
                        }
                    } else {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "apple.intelligence")
                                .foregroundStyle(.secondary)
                            Text(availability.statusMessage)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .onAppear {
                availability = OperomeAIAnalyzer.shared.availability()
            }
            .sheet(isPresented: $showAskSheet) {
                AnalyticsAskSheet(
                    cases: activeCases,
                    analytics: activeAnalytics,
                    statistics: activeStatistics
                )
            }
        }
    }

    private var actionRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    Task { await generateReport() }
                } label: {
                    Label(report == nil ? "Generate Insights" : "Refresh Insights", systemImage: "sparkles")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(OperomeTheme.accent)
                .disabled(isGeneratingReport || activeCases.isEmpty)

                Button {
                    showAskSheet = true
                } label: {
                    Label("Ask Logbook", systemImage: "bubble.left.and.text.bubble.right")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .tint(OperomeTheme.secondaryAccent)
                .disabled(activeCases.isEmpty)

                Button {
                    Task { await classifyComplications() }
                } label: {
                    Label("M&M Classifier", systemImage: "cross.case")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .tint(OperomeTheme.danger)
                .disabled(isClassifyingMM || activeCases.filter(\.hasComplicationFlag).isEmpty)

                Button {
                    Task { await generateAppraisal() }
                } label: {
                    Label("Appraisal Draft", systemImage: "doc.text")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .disabled(isGeneratingAppraisal || activeCases.isEmpty)
            }
        }
    }

    private func reportView(_ report: OperomeAnalyticsInsightReport) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if !report.headline.isEmpty {
                Text(report.headline)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(OperomeTheme.accent)
            }

            Divider()

            if !report.trainingTrajectory.isEmpty {
                reportBlock(title: "Training Trajectory", text: report.trainingTrajectory, symbol: "chart.line.uptrend.xyaxis")
            }
            if !report.autonomyAndExposure.isEmpty {
                reportBlock(title: "Autonomy & Exposure", text: report.autonomyAndExposure, symbol: "person.badge.shield.checkmark")
            }
            if !report.complicationThemes.isEmpty {
                reportBlock(title: "Complication Themes", text: report.complicationThemes, symbol: "cross.case")
            }
            if !report.topSurgicalPearls.isEmpty {
                reportBlock(title: "Top Surgical Pearls", text: report.topSurgicalPearls, symbol: "lightbulb")
            }
            if !report.nextFocusArea.isEmpty {
                reportBlock(title: "Next Focus", text: report.nextFocusArea, symbol: "target")
            }
        }
        .padding(.top, 4)
    }

    private func mmRootCausesView(_ items: [OperomeMMRootCauseItem]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            Label("M&M Root-Cause Classification", systemImage: "cross.case")
                .font(.caption.weight(.semibold))
                .foregroundStyle(OperomeTheme.danger)

            ForEach(items) { item in
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(item.category)
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(OperomeTheme.danger.opacity(0.14), in: Capsule())
                            .foregroundStyle(OperomeTheme.danger)
                        Text(item.procedure)
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                    }
                    Text(item.rootCauseSummary)
                        .font(.caption)
                    Text("Action: \(item.preventiveAction)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
            }
        }
        .padding(.top, 4)
    }

    private func reportBlock(title: String, text: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func appraisalView(_ draft: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            HStack {
                Label("Rotation Appraisal Draft", systemImage: "doc.text")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    UIPasteboard.general.string = draft
                    Haptics.success()
                } label: {
                    Label("Copy", systemImage: "doc.on.doc")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(OperomeTheme.accent)
            }
            Text(draft)
                .font(.subheadline)
                .textSelection(.enabled)
        }
        .padding(.top, 4)
    }

    private func generateReport() async {
        isGeneratingReport = true
        errorMessage = nil
        report = nil
        defer { isGeneratingReport = false }

        do {
            for try await partial in OperomeAIAnalyzer.shared.streamAnalyticsReport(
                cases: activeCases,
                analytics: activeAnalytics,
                statistics: activeStatistics
            ) {
                report = partial
            }
            Haptics.success()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func classifyComplications() async {
        isClassifyingMM = true
        errorMessage = nil
        defer { isClassifyingMM = false }

        do {
            mmRootCauses = try await OperomeAIAnalyzer.shared.classifyComplications(cases: activeCases)
            Haptics.success()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func generateAppraisal() async {
        isGeneratingAppraisal = true
        errorMessage = nil
        defer { isGeneratingAppraisal = false }

        do {
            appraisalDraft = try await OperomeAIAnalyzer.shared.generateAppraisalDraft(
                cases: activeCases,
                analytics: activeAnalytics,
                statistics: activeStatistics
            )
            Haptics.success()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct ChatTurn: Identifiable, Equatable {
    let id = UUID()
    let isUser: Bool
    let text: String
}

struct AnalyticsAskSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var cases: [SurgicalCaseDTO]? = nil
    var analytics: AnalyticsSnapshot? = nil
    var statistics: StatisticsSummary? = nil

    @State private var chatSession = OperomeLogbookChatSession()
    @State private var messages: [ChatTurn] = []
    @State private var question = ""
    @State private var isAsking = false
    @State private var errorMessage: String?

    private let suggestedQuestions = [
        "Summarize my complication themes and mistakes to avoid.",
        "Where is my surgical autonomy growing, and where am I still assisting?",
        "What are my top surgical pearls from recent cases?",
        "Which subspecialties or equipment need more exposure?"
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        if messages.isEmpty {
                            Text("Ask follow-up questions about your operative logbook. Conversations stay on-device.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                            VStack(alignment: .leading, spacing: 8) {
                                Text("Suggested Prompts")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)

                                ForEach(suggestedQuestions, id: \.self) { prompt in
                                    Button {
                                        question = prompt
                                        Task { await submit() }
                                    } label: {
                                        HStack {
                                            Text(prompt)
                                                .font(.subheadline)
                                                .multilineTextAlignment(.leading)
                                            Spacer()
                                            Image(systemName: "arrow.up.circle.fill")
                                                .foregroundStyle(OperomeTheme.accent)
                                        }
                                        .padding(10)
                                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                    .disabled(isAsking)
                                }
                            }
                        } else {
                            ForEach(messages) { turn in
                                HStack {
                                    if turn.isUser { Spacer(minLength: 36) }
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(turn.isUser ? "You" : "Operome AI")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(turn.isUser ? .white.opacity(0.85) : OperomeTheme.accent)
                                        Text(turn.text)
                                            .font(.subheadline)
                                            .textSelection(.enabled)
                                    }
                                    .padding(12)
                                    .background(
                                        turn.isUser
                                            ? AnyShapeStyle(OperomeTheme.accent)
                                            : AnyShapeStyle(.ultraThinMaterial),
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    )
                                    .foregroundStyle(turn.isUser ? .white : .primary)
                                    if !turn.isUser { Spacer(minLength: 24) }
                                }
                            }
                        }

                        if isAsking {
                            ProgressView("Analyzing logbook…")
                                .font(.subheadline)
                        } else if let errorMessage {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundStyle(OperomeTheme.danger)
                        }
                    }
                    .padding()
                }

                Divider()

                HStack(spacing: 8) {
                    TextField("Ask a follow-up question…", text: $question, axis: .vertical)
                        .lineLimit(1...4)
                        .padding(10)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    Button {
                        Task { await submit() }
                    } label: {
                        Image(systemName: "paperplane.fill")
                            .padding(10)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(OperomeTheme.accent)
                    .disabled(isAsking || question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding()
            }
            .navigationTitle("Ask Logbook")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !messages.isEmpty {
                        Button("New Chat") {
                            chatSession.reset()
                            messages.removeAll()
                            errorMessage = nil
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func submit() async {
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        messages.append(ChatTurn(isUser: true, text: trimmed))
        question = ""
        isAsking = true
        errorMessage = nil
        defer { isAsking = false }

        do {
            let reply = try await chatSession.send(
                trimmed,
                cases: cases ?? store.cases,
                analytics: analytics ?? store.analytics,
                statistics: statistics ?? store.statistics
            )
            messages.append(ChatTurn(isUser: false, text: reply))
            Haptics.success()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
