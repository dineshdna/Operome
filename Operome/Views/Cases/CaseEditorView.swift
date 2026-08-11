import SwiftUI
import UniformTypeIdentifiers

struct CaseEditorView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: CaseEditorViewModel
    @State private var dictation = SpeechDictationController()
    @State private var showProcedurePicker = false
    @State private var showConsultantPicker = false
    @State private var showAddConsultant = false
    @State private var newConsultantName = ""

    init(existing: SurgicalCaseDTO? = nil) {
        _viewModel = State(initialValue: CaseEditorViewModel(existing: existing))
    }

    var body: some View {
        NavigationStack {
            Form {
                basicDetailsSection
                specialtySection
                roleSection
                consultantSection
                operativeSection
                equipmentSection
                pathologySection
                outcomeSection
                followUpSection
                learningSection
                tagsSection
            }
            .navigationTitle(viewModel.navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                saveFooter
            }
            .alert("Missing details", isPresented: $viewModel.showValidationAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.validationMessage)
            }
            .sheet(isPresented: $showProcedurePicker) {
                ProcedurePickerView { name, category in
                    viewModel.applyProcedureSuggestion(name, category: category)
                }
            }
            .sheet(isPresented: $showConsultantPicker) {
                ConsultantPickerView { name in
                    viewModel.applyConsultant(name)
                }
            }
            .alert("Add Consultant", isPresented: $showAddConsultant) {
                TextField("Consultant name", text: $newConsultantName)
                Button("Add") {
                    Task {
                        await store.saveConsultant(name: newConsultantName)
                        viewModel.applyConsultant(newConsultantName)
                        newConsultantName = ""
                    }
                }
                Button("Cancel", role: .cancel) { newConsultantName = "" }
            }
            .onAppear {
                if viewModel.draft.hospital.isEmpty {
                    let defaultHospital = store.preferences.defaultHospital.trimmingCharacters(in: .whitespacesAndNewlines)
                    viewModel.draft.hospital = defaultHospital.isEmpty
                        ? "University Neurosurgery Centre"
                        : defaultHospital
                }
                if viewModel.draft.caseNumber.isEmpty {
                    viewModel.draft.caseNumber = store.nextCaseNumberSuggestion()
                }
                dictation.requestAuthorization()
            }
            .onChange(of: dictation.transcript) { _, newValue in
                viewModel.replaceDictation(newValue)
            }
        }
    }

    // MARK: - Sections

    private var saveFooter: some View {
        Button {
            Task { await save() }
        } label: {
            HStack(spacing: 10) {
                if viewModel.isSaving {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "checkmark.circle.fill")
                }
                Text(viewModel.isSaving ? "Saving…" : "Save Case")
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .tint(OperomeTheme.accent)
        .disabled(viewModel.isSaving)
        .padding(.horizontal, OperomeTheme.screenPadding)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .background(.ultraThinMaterial)
    }

    private var basicDetailsSection: some View {
        Section {
            DatePicker("Date", selection: $viewModel.draft.date, displayedComponents: [.date, .hourAndMinute])
                .fontDesign(.monospaced)
            TextField("Hospital", text: $viewModel.draft.hospital)
            TextField("OT Number", text: $viewModel.draft.otNumber)
                .fontDesign(.monospaced)
            TextField("Case Number", text: $viewModel.draft.caseNumber)
                .fontDesign(.monospaced)
            TextField("UHID / MRD", text: $viewModel.draft.uhid)
                .fontDesign(.monospaced)
            TextField("Patient Initials", text: $viewModel.draft.patientInitials)
                .textInputAutocapitalization(.characters)
            Stepper("Age: \(viewModel.draft.age)", value: $viewModel.draft.age, in: 0...120)
            Picker("Sex", selection: $viewModel.draft.sex) {
                ForEach(PatientSex.allCases) { Text($0.rawValue).tag($0) }
            }
            TextField("Diagnosis", text: $viewModel.draft.diagnosis, axis: .vertical)
                .lineLimit(2...4)
            HStack {
                TextField("Procedure Performed", text: $viewModel.draft.procedureName)
                Button {
                    showProcedurePicker = true
                } label: {
                    Image(systemName: "list.bullet.rectangle")
                }
            }
            if !store.recentProcedures.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(store.recentProcedures, id: \.self) { name in
                            Button(name) {
                                viewModel.draft.procedureName = name
                                Haptics.light()
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                }
            }
            Picker("Elective / Emergency", selection: $viewModel.draft.urgency) {
                ForEach(CaseUrgency.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
        } header: {
            OperomeFormSectionHeader(title: "Basic Details", systemImage: "person.text.rectangle")
        }
    }

    private var specialtySection: some View {
        Section {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], spacing: 8) {
                ForEach(Specialty.allCases) { specialty in
                    Button {
                        viewModel.draft.specialty = specialty
                        Haptics.light()
                    } label: {
                        Label(specialty.rawValue, systemImage: specialty.symbol)
                            .font(.caption2.weight(.semibold))
                            .labelStyle(.titleAndIcon)
                            .imageScale(.small)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                viewModel.draft.specialty == specialty
                                ? specialty.tint.opacity(0.22)
                                : Color.secondary.opacity(0.08),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                            .foregroundStyle(viewModel.draft.specialty == specialty ? specialty.tint : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4)
        } header: {
            OperomeFormSectionHeader(title: "Specialty", systemImage: "square.grid.3x3")
        }
    }

    private var roleSection: some View {
        Section {
            Picker("Role", selection: $viewModel.draft.role) {
                ForEach(SurgicalRole.allCases) { role in
                    Text(role.rawValue).tag(role)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } header: {
            OperomeFormSectionHeader(title: "My Role", systemImage: "person.badge.key")
        }
    }

    private var consultantSection: some View {
        Section {
            HStack {
                TextField("Consultant", text: $viewModel.draft.consultantName)
                Button {
                    showConsultantPicker = true
                } label: {
                    Image(systemName: "magnifyingglass")
                }
                Button {
                    showAddConsultant = true
                } label: {
                    Image(systemName: "plus.circle")
                }
            }
            if !store.recentConsultants.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(store.recentConsultants, id: \.self) { name in
                            Button(name) {
                                viewModel.applyConsultant(name)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                }
            }
        } header: {
            OperomeFormSectionHeader(title: "Consultant", systemImage: "person.crop.circle")
        }
    }

    private var operativeSection: some View {
        Section {
            TextField("Approach", text: $viewModel.draft.approach)
            TextField("Position", text: $viewModel.draft.position)
            Picker("Side", selection: $viewModel.draft.side) {
                ForEach(OperativeSide.allCases) { Text($0.rawValue).tag($0) }
            }
            Stepper(
                "Duration: \(DateFormatting.duration(minutes: viewModel.draft.durationMinutes))",
                value: $viewModel.draft.durationMinutes,
                in: 0...1440,
                step: 15
            )
            Stepper("Blood loss: \(viewModel.draft.bloodLossML) mL", value: $viewModel.draft.bloodLossML, in: 0...10000, step: 50)
            TextField("Spinal Level", text: $viewModel.draft.spinalLevel)
            TextField("Navigation System", text: $viewModel.draft.navigationSystem)
            TextField("Implants Used", text: $viewModel.draft.implantsUsed)
            TextField("Shunt Valve", text: $viewModel.draft.shuntValve)
            TextField("Drains", text: $viewModel.draft.drains)
            TextField("Closure Type", text: $viewModel.draft.closureType)
        } header: {
            OperomeFormSectionHeader(title: "Operative Details", systemImage: "scalpel")
        }
    }

    private var equipmentSection: some View {
        Section {
            Toggle("Microscope", isOn: $viewModel.draft.microscopeUsed)
            Toggle("Neuronavigation", isOn: $viewModel.draft.neuronavigationUsed)
            Toggle("Ultrasound", isOn: $viewModel.draft.ultrasoundUsed)
            Toggle("Neurophysiology Monitoring", isOn: $viewModel.draft.neurophysiologyMonitoring)
            Toggle("Fluoroscopy", isOn: $viewModel.draft.fluoroscopyUsed)
            Toggle("Endoscope", isOn: $viewModel.draft.endoscopeUsed)
            Toggle("Robot Assisted", isOn: $viewModel.draft.robotAssisted)
        } header: {
            OperomeFormSectionHeader(title: "Equipment & Adjuncts", systemImage: "cpu")
        }
    }

    private var pathologySection: some View {
        Section {
            TextField("Final Pathology", text: $viewModel.draft.finalPathology, axis: .vertical)
            Picker("WHO Grade", selection: $viewModel.draft.whoGrade) {
                ForEach(WHOGrade.allCases) { Text($0.rawValue).tag($0) }
            }
            TextField("Molecular Diagnosis", text: $viewModel.draft.molecularDiagnosis, axis: .vertical)
        } header: {
            OperomeFormSectionHeader(title: "Pathology", systemImage: "microbe")
        }
    }

    private var outcomeSection: some View {
        Section {
            Picker("Outcome", selection: $viewModel.draft.outcome) {
                Section("Immediate Post-op") {
                    ForEach(OutcomeDestination.allCases.filter { $0.group == .immediate }) { destination in
                        Text(destination.rawValue).tag(destination)
                    }
                }
                Section("Discharge / Disposition") {
                    ForEach(OutcomeDestination.allCases.filter { $0.group == .disposition }) { destination in
                        Text(destination.rawValue).tag(destination)
                    }
                }
                Section("Other") {
                    Text("Unknown").tag(OutcomeDestination.unknown)
                }
            }
            .pickerStyle(.menu)

            complicationsMenu

            if !viewModel.draft.resolvedComplications.isEmpty {
                ForEach(viewModel.draft.resolvedComplications) { kind in
                    HStack {
                        Label(kind.rawValue, systemImage: kind.symbol)
                            .font(.subheadline)
                        Spacer()
                        Button(role: .destructive) {
                            viewModel.toggleComplication(kind)
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            TextField("Complications Notes", text: $viewModel.draft.complicationsNotes, axis: .vertical)
        } header: {
            OperomeFormSectionHeader(title: "Outcome & Complications", systemImage: "heart.text.square")
        } footer: {
            Text("Use the menus to record post-op destination and any complications.")
        }
    }

    private var followUpSection: some View {
        Section {
            Toggle("Follow-up recorded", isOn: $viewModel.draft.hasFollowUp)
            if viewModel.draft.hasFollowUp {
                DatePicker(
                    "Follow-up date",
                    selection: Binding(
                        get: { viewModel.draft.followUpDate ?? .now },
                        set: { viewModel.draft.followUpDate = $0 }
                    ),
                    displayedComponents: .date
                )
                .fontDesign(.monospaced)
                Picker("mRS at follow-up", selection: $viewModel.draft.followUpMRS) {
                    ForEach(ModifiedRankinScale.allCases) { scale in
                        Text(scale.rawValue).tag(scale)
                    }
                }
                Picker("GOS at follow-up", selection: $viewModel.draft.followUpGOS) {
                    ForEach(GlasgowOutcomeScale.allCases) { scale in
                        Text(scale.rawValue).tag(scale)
                    }
                }
                Toggle("Delayed complication revisit", isOn: $viewModel.draft.delayedComplicationReview)
                TextField("Follow-up notes", text: $viewModel.draft.followUpNotes, axis: .vertical)
                    .fontDesign(.monospaced)
            }
        } header: {
            OperomeFormSectionHeader(title: "Follow-up Outcomes", systemImage: "calendar.badge.clock")
        } footer: {
            Text("Record mRS, GOS, and delayed complications at clinic or ward review.")
        }
    }

    private var complicationsMenu: some View {
        Menu {
            ForEach(ComplicationCategory.allCases) { category in
                Section(category.rawValue) {
                    ForEach(ComplicationKind.kinds(in: category)) { kind in
                        Button {
                            viewModel.toggleComplication(kind)
                        } label: {
                            if viewModel.draft.resolvedComplications.contains(kind) {
                                Label(kind.rawValue, systemImage: "checkmark")
                            } else {
                                Text(kind.rawValue)
                            }
                        }
                    }
                }
            }
        } label: {
            HStack {
                Text("Complications")
                    .foregroundStyle(.primary)
                Spacer()
                Text(complicationsSummary)
                    .foregroundStyle(.secondary)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private var complicationsSummary: String {
        let selected = viewModel.draft.resolvedComplications
        if selected.isEmpty { return "None" }
        if selected.count == 1 { return selected[0].rawValue }
        return "\(selected.count) selected"
    }

    private var learningSection: some View {
        Section {
            dictationField("What I learned", text: $viewModel.draft.whatILearned, field: .learning)
            dictationField("Technical pearls", text: $viewModel.draft.technicalPearls, field: .pearls)
            dictationField("Mistakes to avoid", text: $viewModel.draft.mistakesToAvoid, field: .mistakes)
            dictationField("Interesting anatomy", text: $viewModel.draft.interestingAnatomy, field: .anatomy)
            dictationField("Teaching points", text: $viewModel.draft.teachingPoints, field: .teaching)
            TextField("Learning resources", text: $viewModel.draft.learningResources, axis: .vertical)
        } header: {
            OperomeFormSectionHeader(title: "Learning Notes", systemImage: "lightbulb")
        } footer: {
            Text("Tap the microphone to dictate into a field. Requires microphone & speech recognition permission.")
        }
    }

    private var tagsSection: some View {
        Section {
            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8)
                ],
                spacing: 8
            ) {
                ForEach(CaseTag.allCases) { tag in
                    CaseTagChip(
                        tag: tag,
                        isSelected: viewModel.draft.tags.contains(tag)
                    ) {
                        viewModel.toggleTag(tag)
                    }
                }
            }
            .padding(.vertical, 4)

            Toggle("Star memorable case", isOn: $viewModel.draft.isStarred)
            ComplexityScalePicker(score: $viewModel.draft.complexityScore)
        } header: {
            OperomeFormSectionHeader(title: "Tags & Highlights", systemImage: "tag.fill")
        } footer: {
            Text("Tap tags to mark difficult cases, journal club topics, teaching cases, and more.")
        }
    }

    private func dictationField(_ title: String, text: Binding<String>, field: CaseEditorViewModel.DictationField) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                Spacer()
                Button {
                    if dictation.isRecording && viewModel.activeDictationField == field {
                        dictation.stop()
                        viewModel.isListening = false
                        viewModel.activeDictationField = nil
                    } else {
                        viewModel.activeDictationField = field
                        viewModel.isListening = true
                        try? dictation.start()
                        Haptics.light()
                    }
                } label: {
                    Image(systemName: dictation.isRecording && viewModel.activeDictationField == field ? "stop.circle.fill" : "mic.circle")
                        .foregroundStyle(dictation.isRecording && viewModel.activeDictationField == field ? OperomeTheme.danger : OperomeTheme.accent)
                }
            }
            TextField(title, text: text, axis: .vertical)
                .lineLimit(3...8)
        }
    }

    private func save() async {
        guard viewModel.validate() else { return }
        viewModel.isSaving = true
        viewModel.prepareForSave(caseNumberSuggestion: store.nextCaseNumberSuggestion())
        let succeeded = await store.save(viewModel.draft)
        viewModel.isSaving = false
        if succeeded {
            dismiss()
        }
    }
}

struct ProcedurePickerView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var showAdd = false

    var onSelect: (String, Specialty?) -> Void

    var body: some View {
        NavigationStack {
            List {
                ForEach(filtered) { procedure in
                    Button {
                        onSelect(procedure.name, procedure.category)
                        dismiss()
                    } label: {
                        ProcedureRowView(procedure: procedure)
                    }
                    .buttonStyle(.plain)
                }
            }
            .searchable(text: $query, prompt: "Search procedures")
            .navigationTitle("Procedures")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Add") { showAdd = true }
                }
            }
            .sheet(isPresented: $showAdd) {
                ProcedureFormSheet(mode: .add) { name, category in
                    Task {
                        await store.saveProcedure(name: name, category: category)
                        onSelect(name, category)
                        dismiss()
                    }
                }
            }
        }
    }

    private var filtered: [ProcedureDTO] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return store.procedures }
        return store.procedures.filter {
            $0.name.localizedCaseInsensitiveContains(q)
            || $0.aliases.contains(where: { $0.localizedCaseInsensitiveContains(q) })
            || $0.category.rawValue.localizedCaseInsensitiveContains(q)
        }
    }
}

struct ConsultantPickerView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    var onSelect: (String) -> Void

    var body: some View {
        NavigationStack {
            List(filtered, id: \.id) { consultant in
                Button {
                    onSelect(consultant.name)
                    dismiss()
                } label: {
                    VStack(alignment: .leading) {
                        Text(consultant.name)
                        if !consultant.hospital.isEmpty {
                            Text(consultant.hospital)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .searchable(text: $query, prompt: "Search consultants")
            .navigationTitle("Consultants")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private var filtered: [ConsultantDTO] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return store.consultants }
        return store.consultants.filter { $0.name.localizedCaseInsensitiveContains(q) }
    }
}
