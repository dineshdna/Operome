import SwiftUI

struct PearlsReviewView: View {
    @Environment(AppStore.self) private var store
    @State private var mode: ReviewMode = .pearls
    @State private var searchText = ""
    @State private var selectedProcedure = ""
    @State private var playbook: OperomeProcedurePlaybook?
    @State private var mmBrief: OperomeMMBrief?
    @State private var isGeneratingAI = false
    @State private var aiError: String?

    enum ReviewMode: String, CaseIterable, Identifiable {
        case pearls = "Technical Pearls"
        case learned = "What I Learned"
        case mistakes = "Mistakes & M&M"

        var id: String { rawValue }
    }

    private var proceduresWithNotes: [String] {
        let names = store.cases
            .filter {
                !$0.procedureName.isEmpty
                    && (!$0.technicalPearls.isEmpty || !$0.mistakesToAvoid.isEmpty || !$0.whatILearned.isEmpty || !$0.interestingAnatomy.isEmpty)
            }
            .map(\.procedureName)
        return Array(Set(names)).sorted()
    }

    private var matchingCases: [SurgicalCaseDTO] {
        let base = store.cases.filter { item in
            switch mode {
            case .pearls:
                return !item.technicalPearls.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    || !item.interestingAnatomy.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            case .learned:
                return !item.whatILearned.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    || !item.teachingPoints.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            case .mistakes:
                return !item.mistakesToAvoid.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    || item.hasComplicationFlag
            }
        }

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return base }
        return base.filter { item in
            [
                item.procedureName,
                item.diagnosis,
                item.technicalPearls,
                item.whatILearned,
                item.mistakesToAvoid,
                item.interestingAnatomy,
                item.complicationsNotes
            ]
            .joined(separator: " ")
            .localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                Picker("Review Mode", selection: $mode) {
                    ForEach(ReviewMode.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)

                OperomeSearchBar(text: $searchText, prompt: "Filter pearls, procedures, M&M…")
            }
            .padding(.horizontal, OperomeTheme.screenPadding)
            .padding(.vertical, 8)

            ScrollView {
                LazyVStack(spacing: 12) {
                    aiSynthesisCard

                    if matchingCases.isEmpty {
                        EmptyStateView(
                            title: "Nothing here yet",
                            message: "Add learning notes, technical pearls, or complication reviews to your cases to study them here.",
                            systemImage: "lightbulb"
                        )
                        .padding(.top, 24)
                    } else {
                        ForEach(matchingCases) { item in
                            NavigationLink(value: item.id) {
                                GlassCard {
                                    VStack(alignment: .leading, spacing: 8) {
                                        HStack {
                                            Text(item.procedureName)
                                                .font(.headline)
                                                .foregroundStyle(.primary)
                                            Spacer()
                                            Text(DateFormatting.medium.string(from: item.date))
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        if !item.diagnosis.isEmpty {
                                            Text(item.diagnosis)
                                                .font(.subheadline)
                                                .foregroundStyle(.secondary)
                                        }
                                        pearlBody(for: item)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, OperomeTheme.screenPadding)
                .padding(.bottom, 16)
            }
            .operomeScrollSurface()
        }
        .operomeNavigationChrome()
        .navigationTitle("Pearls & M&M")
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(for: UUID.self) { id in
            CaseDetailView(caseID: id)
        }
        .operomeScreenBackground()
        .onAppear {
            if selectedProcedure.isEmpty {
                selectedProcedure = proceduresWithNotes.first ?? ""
            }
        }
    }

    private var aiSynthesisCard: some View {
        GlassCard(backgroundTint: OperomeTheme.accent) {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(
                    title: mode == .mistakes ? "AI M&M Conference Brief" : "Personal Procedure Playbook",
                    subtitle: mode == .mistakes
                        ? "Synthesize patterns and preventive actions"
                        : "Compile your past pearls into a 1-page checklist",
                    systemImage: "sparkles"
                )

                if mode == .mistakes {
                    Button {
                        Task { await generateMMBrief() }
                    } label: {
                        HStack(spacing: 6) {
                            if isGeneratingAI { ProgressView().controlSize(.small) }
                            else { Image(systemName: "sparkles") }
                            Text(isGeneratingAI ? "Synthesizing M&M Brief…" : "Generate M&M Brief")
                                .font(.caption.weight(.semibold))
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(OperomeTheme.danger)
                    .disabled(isGeneratingAI || matchingCases.isEmpty)

                    if let mmBrief {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(mmBrief.headline).font(.subheadline.weight(.semibold))
                            noteBlock("Themes", mmBrief.complicationThemes, tint: OperomeTheme.danger)
                            noteBlock("Preventive Actions", mmBrief.preventiveActions, tint: OperomeTheme.accent)
                            noteBlock("Discussion Points", mmBrief.discussionPoints, tint: OperomeTheme.secondaryAccent)
                        }
                        .padding(.top, 4)
                    }
                } else if !proceduresWithNotes.isEmpty {
                    HStack {
                        Picker("Procedure", selection: $selectedProcedure) {
                            ForEach(proceduresWithNotes, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                        .pickerStyle(.menu)

                        Spacer()

                        Button {
                            Task { await generatePlaybook() }
                        } label: {
                            HStack(spacing: 6) {
                                if isGeneratingAI { ProgressView().controlSize(.small) }
                                else { Image(systemName: "sparkles") }
                                Text("Build Playbook")
                                    .font(.caption.weight(.semibold))
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(OperomeTheme.accent)
                        .disabled(isGeneratingAI || selectedProcedure.isEmpty)
                    }

                    if let playbook {
                        VStack(alignment: .leading, spacing: 8) {
                            noteBlock("Key Steps & Pearls", playbook.keyStepsAndPearls, tint: OperomeTheme.accent)
                            noteBlock("Common Pitfalls", playbook.commonPitfalls, tint: .orange)
                            if !playbook.anatomyHighlights.isEmpty {
                                noteBlock("Anatomy", playbook.anatomyHighlights, tint: OperomeTheme.secondaryAccent)
                            }
                            noteBlock("Pre-Op Checklist", playbook.preOpChecklist, tint: .green)
                        }
                        .padding(.top, 4)
                    }
                }

                if let aiError {
                    Text(aiError)
                        .font(.caption)
                        .foregroundStyle(OperomeTheme.danger)
                }
            }
        }
    }

    private func generatePlaybook() async {
        isGeneratingAI = true
        aiError = nil
        defer { isGeneratingAI = false }
        do {
            playbook = try await OperomeAIAnalyzer.shared.synthesizeProcedurePlaybook(
                procedureName: selectedProcedure,
                cases: store.cases
            )
            Haptics.success()
        } catch {
            aiError = error.localizedDescription
        }
    }

    private func generateMMBrief() async {
        isGeneratingAI = true
        aiError = nil
        defer { isGeneratingAI = false }
        do {
            mmBrief = try await OperomeAIAnalyzer.shared.generateMMConferenceBrief(cases: store.cases)
            Haptics.success()
        } catch {
            aiError = error.localizedDescription
        }
    }

    @ViewBuilder
    private func pearlBody(for item: SurgicalCaseDTO) -> some View {
        switch mode {
        case .pearls:
            if !item.technicalPearls.isEmpty {
                noteBlock("Pearls", item.technicalPearls, tint: OperomeTheme.accent)
            }
            if !item.interestingAnatomy.isEmpty {
                noteBlock("Anatomy", item.interestingAnatomy, tint: OperomeTheme.secondaryAccent)
            }
        case .learned:
            if !item.whatILearned.isEmpty {
                noteBlock("Learned", item.whatILearned, tint: OperomeTheme.accent)
            }
            if !item.teachingPoints.isEmpty {
                noteBlock("Teaching", item.teachingPoints, tint: OperomeTheme.secondaryAccent)
            }
        case .mistakes:
            if !item.mistakesToAvoid.isEmpty {
                noteBlock("Mistakes to Avoid", item.mistakesToAvoid, tint: .orange)
            }
            if item.hasComplicationFlag {
                let comps = item.resolvedComplications.map(\.rawValue).joined(separator: ", ")
                noteBlock("Complications", comps.isEmpty ? item.complicationsNotes : comps, tint: OperomeTheme.danger)
            }
        }
    }

    private func noteBlock(_ label: String, _ text: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption.weight(.bold))
                .foregroundStyle(tint)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.leading)
        }
    }
}
