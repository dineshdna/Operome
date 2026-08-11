import SwiftUI

struct CaseDetailView: View {
    @Environment(AppStore.self) private var store
    let caseID: UUID

    @State private var showEdit = false
    @State private var showDeleteConfirm = false

    private var item: SurgicalCaseDTO? {
        store.caseByID(caseID)
    }

    var body: some View {
        Group {
            if let item {
                ScrollView {
                    VStack(spacing: 12) {
                        header(item)
                        basicCard(item)
                        operativeCard(item)
                        pathologyCard(item)
                        outcomeCard(item)
                        learningCard(item)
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
                                    await store.save(updated)
                                }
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
                .confirmationDialog("Delete this case?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                    Button("Delete", role: .destructive) {
                        Task {
                            await store.delete(id: item.id)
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

    private func pathologyCard(_ item: SurgicalCaseDTO) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Pathology", systemImage: "microbe")
                detailRow("Final", item.finalPathology)
                detailRow("WHO Grade", item.whoGrade.rawValue)
                detailRow("Molecular", item.molecularDiagnosis)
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
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Learning Notes", systemImage: "lightbulb")
                learningBlock("What I learned", item.whatILearned)
                learningBlock("Technical pearls", item.technicalPearls)
                learningBlock("Mistakes to avoid", item.mistakesToAvoid)
                learningBlock("Interesting anatomy", item.interestingAnatomy)
                learningBlock("Teaching points", item.teachingPoints)
                learningBlock("Resources", item.learningResources)
            }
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
