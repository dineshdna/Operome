import SwiftUI

struct CaseDetailView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let caseID: UUID

    @State private var showEdit = false
    @State private var showDeleteConfirm = false
    @State private var showShareSummary = false
    @State private var galleryState: GallerySelection?
    @State private var expandOperative = true
    @State private var expandPathology = true
    @State private var expandOutcome = true
    @State private var expandLearning = true
    @State private var preOpPearls: String?
    @State private var presentationBrief: OperomeCasePresentationBrief?
    @State private var isLoadingPreOp = false
    @State private var isLoadingBrief = false
    @State private var aiError: String?

    private var item: SurgicalCaseDTO? {
        store.caseByID(caseID)
    }

    var body: some View {
        Group {
            if let item {
                ScrollView {
                    VStack(spacing: 12) {
                        header(item)
                        outcomeTimelineCard(item)
                        basicCard(item)
                        operativeCard(item)
                        pathologyCard(item)
                        outcomeCard(item)
                        learningCard(item)
                        attachmentsCard(item)
                        aiCaseCard(item)
                        auditTrailFooter(item)
                    }
                    .padding(.horizontal, OperomeTheme.screenPadding)
                    .padding(.top, 4)
                    .padding(.bottom, 16)
                }
                .operomeScrollSurface()
                .operomeNavigationChrome()
                .navigationTitle(item.procedureName)
                .navigationBarTitleDisplayMode(.large)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Button("Edit", systemImage: "pencil") { showEdit = true }
                            Button("Duplicate", systemImage: "plus.square.on.square") {
                                Task { await store.duplicate(item) }
                            }
                            Button(item.isStarred ? "Unstar" : "Star", systemImage: item.isStarred ? "star.slash" : "star") {
                                Task {
                                    var updated = item
                                    updated.isStarred.toggle()
                                    _ = await store.save(updated)
                                }
                            }
                            Button("Share Case Summary", systemImage: "square.and.arrow.up") {
                                showShareSummary = true
                            }
                            Divider()
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                showDeleteConfirm = true
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                    }
                }
                .sheet(isPresented: $showEdit) {
                    CaseEditorView(existing: item)
                }
                .sheet(isPresented: $showShareSummary) {
                    ShareSheet(items: [formattedSummary(for: item)])
                }
                .sheet(item: $galleryState) { state in
                    AttachmentGallerySheet(attachments: state.items, initialID: state.selectedID)
                }
                .confirmationDialog("Delete this case?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                    Button("Delete", role: .destructive) {
                        Task {
                            await store.delete(id: item.id)
                            dismiss()
                        }
                    }
                }
                .operomeScreenBackground()
            } else {
                EmptyStateView(title: "Case unavailable", message: "This case may have been deleted.")
            }
        }
    }

    private func header(_ item: SurgicalCaseDTO) -> some View {
        GlassCard(backgroundTint: item.specialty.tint) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(item.specialty.tint.opacity(0.18))
                            .frame(width: 52, height: 52)
                        Image(systemName: item.specialty.symbol)
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(item.specialty.tint)
                            .symbolRenderingMode(.hierarchical)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            UrgencyBadge(urgency: item.urgency)
                            RoleBadge(role: item.role)
                            if item.isStarred {
                                Image(systemName: "star.fill")
                                    .foregroundStyle(.yellow)
                                    .font(.caption)
                                    .symbolRenderingMode(.hierarchical)
                            }
                        }
                        Text(item.specialty.rawValue)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(item.specialty.tint)
                    }

                    Spacer(minLength: 0)
                }

                Text(item.diagnosis)
                    .font(.headline.weight(.semibold))
                Text(DateFormatting.mediumWithTime.string(from: item.date))
                    .fontDesign(.monospaced)
                    .foregroundStyle(.secondary)
                HStack {
                    Label(item.hospital, systemImage: "building.2")
                        .symbolRenderingMode(.hierarchical)
                    Spacer()
                    Label(DateFormatting.duration(minutes: item.durationMinutes), systemImage: "clock")
                        .symbolRenderingMode(.hierarchical)
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                if !item.tags.isEmpty {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 140), spacing: 8)],
                        alignment: .leading,
                        spacing: 8
                    ) {
                        ForEach(item.tags) { tag in
                            CaseTagChip(tag: tag, isSelected: true)
                        }
                    }
                }
            }
        }
    }

    private func basicCard(_ item: SurgicalCaseDTO) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Basic Details", systemImage: "person.text.rectangle")
                detailRow("Patient", "\(item.patientInitials) · \(item.age)\(item.sex.rawValue.prefix(1))")
                detailRow("UHID / MRD", item.uhid, monospaced: true)
                detailRow("Case No.", item.caseNumber, monospaced: true)
                detailRow("OT", item.otNumber, monospaced: true)
                detailRow("Consultant", item.consultantName)
                detailRow("ICD-10", item.icd10Code)
                detailRow("Complexity", "\(item.complexityScore)/10")
            }
        }
    }

    private func operativeCard(_ item: SurgicalCaseDTO) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Operative Details", systemImage: "scalpel")
                detailRow("Approach", item.approach)
                detailRow("Position", item.position)
                detailRow("Side", item.side.rawValue)
                detailRow("Blood loss", "\(item.bloodLossML) mL")
                detailRow("Spinal level", item.spinalLevel)
                detailRow("Grading", item.gradingSummary)
                detailRow("Implants", item.implantsUsed)
                detailRow("Shunt valve", item.shuntValve)
                detailRow("Drains", item.drains)
                detailRow("Closure", item.closureType)

                FlowLayout {
                    equipmentChip("Microscope", item.microscopeUsed)
                    equipmentChip("Navigation", item.neuronavigationUsed)
                    equipmentChip("Ultrasound", item.ultrasoundUsed)
                    equipmentChip("IOM", item.neurophysiologyMonitoring)
                    equipmentChip("Fluoro", item.fluoroscopyUsed)
                    equipmentChip("Endoscope", item.endoscopeUsed)
                    equipmentChip("Robot", item.robotAssisted)
                }
            }
        }
    }

    private func outcomeTimelineCard(_ item: SurgicalCaseDTO) -> some View {
        let hasPathology = !item.finalPathology.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let daysSinceSurgery = Calendar.current.dateComponents([.day], from: item.date, to: .now).day ?? 0
        let has30d = item.hasFollowUp
        let has90d = item.hasFollowUp && ((item.followUpDate.flatMap { Calendar.current.dateComponents([.day], from: item.date, to: $0).day } ?? 0) >= 85)

        return GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Care Timeline", systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                HStack(spacing: 0) {
                    timelineStep("Surgery", done: true, active: true)
                    timelineConnector(active: hasPathology)
                    timelineStep("Pathology", done: hasPathology, active: hasPathology || CaseMetrics.isTumor(item))
                    timelineConnector(active: has30d)
                    timelineStep("30d F/U", done: has30d, active: has30d || daysSinceSurgery >= 30)
                    timelineConnector(active: has90d)
                    timelineStep("90d F/U", done: has90d, active: has90d || daysSinceSurgery >= 90)
                }
            }
        }
    }

    private func timelineStep(_ title: String, done: Bool, active: Bool) -> some View {
        VStack(spacing: 4) {
            Image(systemName: done ? "checkmark.circle.fill" : (active ? "clock.badge.exclamationmark" : "circle"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(done ? .green : (active ? .orange : .secondary))
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(done || active ? .primary : .secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private func timelineConnector(active: Bool) -> some View {
        Rectangle()
            .fill(active ? Color.green.opacity(0.5) : Color.secondary.opacity(0.25))
            .frame(height: 2)
            .frame(maxWidth: 20)
            .padding(.bottom, 14)
    }

    private func pathologyCard(_ item: SurgicalCaseDTO) -> some View {
        let isEmpty = item.finalPathology.isEmpty && item.whoGrade == .notApplicable && item.molecularDiagnosis.isEmpty
        return GlassCard {
            DisclosureGroup(isExpanded: $expandPathology) {
                if isEmpty {
                    Button {
                        showEdit = true
                    } label: {
                        Label("Add Pathology & WHO Grade", systemImage: "plus.circle")
                            .font(.subheadline.weight(.medium))
                            .padding(.top, 6)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        detailRow("Final", item.finalPathology)
                        detailRow("WHO Grade", item.whoGrade.rawValue)
                        detailRow("Molecular", item.molecularDiagnosis)
                    }
                    .padding(.top, 6)
                }
            } label: {
                SectionHeader(title: "Pathology", systemImage: "microbe")
            }
        }
    }

    private func outcomeCard(_ item: SurgicalCaseDTO) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Outcome & Complications", systemImage: "heart.text.square")
                detailRow("Destination", item.outcome.rawValue)

                if !item.resolvedComplications.isEmpty {
                    Divider()
                    Text("Complications")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    ForEach(ComplicationCategory.allCases) { category in
                        let items = item.resolvedComplications.filter { $0.category == category }
                        if !items.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                Label(category.rawValue, systemImage: category.symbol)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(OperomeTheme.danger)
                                ForEach(items) { kind in
                                    Label(kind.rawValue, systemImage: kind.symbol)
                                        .font(.subheadline)
                                }
                            }
                        }
                    }
                } else {
                    detailRow("Complications", "None recorded")
                }

                if !item.complicationsNotes.isEmpty {
                    Divider()
                    Text(item.complicationsNotes)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if item.hasFollowUp {
                    Divider()
                    Text("Follow-up")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    if let followUpDate = item.followUpDate {
                        detailRow("Review date", DateFormatting.medium.string(from: followUpDate))
                    }
                    if item.followUpMRS != .notRecorded {
                        detailRow("mRS", item.followUpMRS.rawValue)
                    }
                    if item.followUpGOS != .notRecorded {
                        detailRow("GOS", item.followUpGOS.rawValue)
                    }
                    if item.delayedComplicationReview {
                        detailRow("Delayed complication", "Revisit recorded")
                    }
                    if !item.followUpNotes.isEmpty {
                        detailRow("Follow-up notes", item.followUpNotes)
                    }
                }
            }
        }
    }

    private func learningCard(_ item: SurgicalCaseDTO) -> some View {
        let isEmpty = item.whatILearned.isEmpty && item.technicalPearls.isEmpty && item.mistakesToAvoid.isEmpty && item.interestingAnatomy.isEmpty && item.teachingPoints.isEmpty && item.learningResources.isEmpty
        return GlassCard {
            DisclosureGroup(isExpanded: $expandLearning) {
                if isEmpty {
                    Button {
                        showEdit = true
                    } label: {
                        Label("Add Learning Notes & Pearls", systemImage: "plus.circle")
                            .font(.subheadline.weight(.medium))
                            .padding(.top, 6)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        learningBlock("What I learned", item.whatILearned)
                        learningBlock("Technical pearls", item.technicalPearls)
                        learningBlock("Mistakes to avoid", item.mistakesToAvoid)
                        learningBlock("Interesting anatomy", item.interestingAnatomy)
                        learningBlock("Teaching points", item.teachingPoints)
                        learningBlock("Resources", item.learningResources)
                    }
                    .padding(.top, 6)
                }
            } label: {
                SectionHeader(title: "Learning Notes", systemImage: "lightbulb")
            }
        }
    }

    private func auditTrailFooter(_ item: SurgicalCaseDTO) -> some View {
        GlassCard(padding: 10) {
            HStack {
                Label("Created \(DateFormatting.medium.string(from: item.createdAt))", systemImage: "clock.badge.checkmark")
                Spacer()
                Text("Edited \(DateFormatting.medium.string(from: item.updatedAt))")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func attachmentsCard(_ item: SurgicalCaseDTO) -> some View {
        let items = AttachmentStorageService.attachments(for: item.id)
        if !items.isEmpty {
            GlassCard {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Images & Scans", systemImage: "photo.on.rectangle.angled")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(items) { attachment in
                                if let uiImage = UIImage(contentsOfFile: attachment.url.path) {
                                    Button {
                                        galleryState = GallerySelection(items: items, selectedID: attachment.id)
                                    } label: {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 96, height: 96)
                                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func formattedSummary(for item: SurgicalCaseDTO) -> String {
        var lines: [String] = [
            "\(item.procedureName) — \(item.diagnosis)",
            "Date: \(DateFormatting.medium.string(from: item.date))",
            "Hospital: \(item.hospital) · Role: \(item.role.rawValue) · Consultant: \(item.consultantName)",
            "Duration: \(DateFormatting.duration(minutes: item.durationMinutes)) · EBL: \(item.bloodLossML) mL"
        ]
        if !item.finalPathology.isEmpty {
            lines.append("Pathology: \(item.finalPathology) (\(item.whoGrade.rawValue))")
        }
        if item.hasComplicationFlag {
            lines.append("Complications: \(item.resolvedComplications.map(\.rawValue).joined(separator: ", "))")
        }
        if !item.whatILearned.isEmpty {
            lines.append("What I Learned: \(item.whatILearned)")
        }
        if !item.technicalPearls.isEmpty {
            lines.append("Technical Pearls: \(item.technicalPearls)")
        }
        return lines.joined(separator: "\n")
    }

    private func aiCaseCard(_ item: SurgicalCaseDTO) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(
                    title: "AI Case Prep",
                    subtitle: "On-device pearls & presentation brief",
                    systemImage: "sparkles"
                )

                HStack(spacing: 10) {
                    Button {
                        Task { await loadPreOpPearls(for: item) }
                    } label: {
                        Label("Pre-Op Pearls", systemImage: "checklist")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(OperomeTheme.accent)
                    .disabled(isLoadingPreOp)

                    Button {
                        Task { await loadPresentationBrief(for: item) }
                    } label: {
                        Label("Presentation Brief", systemImage: "person.wave.2")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .tint(OperomeTheme.secondaryAccent)
                    .disabled(isLoadingBrief)
                }

                if let aiError {
                    Text(aiError)
                        .font(.caption)
                        .foregroundStyle(OperomeTheme.danger)
                }

                if isLoadingPreOp {
                    ProgressView("Checking past similar cases…")
                        .font(.subheadline)
                } else if let preOpPearls {
                    Divider()
                    learningBlock("Pre-Op Pearls from Past Cases", preOpPearls)
                }

                if isLoadingBrief {
                    ProgressView("Drafting presentation brief…")
                        .font(.subheadline)
                } else if let presentationBrief {
                    Divider()
                    learningBlock("Clinical Summary", presentationBrief.clinicalSummary)
                    learningBlock("Operative Highlights", presentationBrief.operativeHighlights)
                    learningBlock("Key Pearls", presentationBrief.keyPearls)
                    learningBlock("Outcome & Follow-Up", presentationBrief.outcomeAndFollowUp)
                }
            }
        }
    }

    private func loadPreOpPearls(for item: SurgicalCaseDTO) async {
        isLoadingPreOp = true
        aiError = nil
        defer { isLoadingPreOp = false }
        do {
            preOpPearls = try await OperomeAIAnalyzer.shared.synthesizePreOpPearls(for: item, allCases: store.cases)
            Haptics.success()
        } catch {
            aiError = error.localizedDescription
        }
    }

    private func loadPresentationBrief(for item: SurgicalCaseDTO) async {
        isLoadingBrief = true
        aiError = nil
        defer { isLoadingBrief = false }
        do {
            presentationBrief = try await OperomeAIAnalyzer.shared.generatePresentationBrief(for: item)
            Haptics.success()
        } catch {
            aiError = error.localizedDescription
        }
    }

    private func detailRow(_ title: String, _ value: String, monospaced: Bool = false) -> some View {
        HStack(alignment: .top) {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Group {
                if monospaced {
                    Text(value.isEmpty ? "—" : value)
                        .fontDesign(.monospaced)
                } else {
                    Text(value.isEmpty ? "—" : value)
                }
            }
            .multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }

    private func learningBlock(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(value.isEmpty ? "—" : value)
                .font(.subheadline)
        }
    }

    @ViewBuilder
    private func equipmentChip(_ title: String, _ on: Bool) -> some View {
        if on {
            Text(title)
                .font(.caption2.weight(.bold))
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(OperomeTheme.secondaryAccent.opacity(0.18), in: Capsule())
                .foregroundStyle(OperomeTheme.secondaryAccent)
        }
    }
}

private struct GallerySelection: Identifiable {
    var id: String { selectedID }
    let items: [StoredCaseAttachment]
    let selectedID: String
}

private struct AttachmentGallerySheet: View {
    let attachments: [StoredCaseAttachment]
    @State var selection: String
    @Environment(\.dismiss) private var dismiss

    init(attachments: [StoredCaseAttachment], initialID: String) {
        self.attachments = attachments
        self._selection = State(initialValue: initialID)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                TabView(selection: $selection) {
                    ForEach(attachments) { attachment in
                        ZoomableAttachmentImage(url: attachment.url)
                            .tag(attachment.id)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .automatic))
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                        .tint(.white)
                }
            }
        }
    }
}

private struct ZoomableAttachmentImage: View {
    let url: URL
    @State private var scale: CGFloat = 1

    var body: some View {
        if let uiImage = UIImage(contentsOfFile: url.path) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFit()
                .scaleEffect(scale)
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in scale = max(1, min(4, value)) }
                        .onEnded { _ in
                            withAnimation(.spring()) {
                                if scale < 1.1 { scale = 1 }
                            }
                        }
                )
                .onTapGesture(count: 2) {
                    withAnimation(.spring()) {
                        scale = scale > 1 ? 1 : 2.2
                    }
                }
        }
    }
}
