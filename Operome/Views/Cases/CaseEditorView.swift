import SwiftUI
import PhotosUI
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
    @State private var aiQuickNote = ""
    @State private var pathologySnippet = ""
    @State private var isRunningAI = false
    @State private var isEnrichingHandover = false
    @State private var isExtractingPathology = false
    @State private var aiError: String?
    @State private var showDiscardConfirm = false
    @State private var showSpinalPicker = false
    @State private var showGradingSheet = false
    @State private var showICD10Picker = false
    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var pathologyPhotoItem: PhotosPickerItem?
    @State private var isScanningPathologyPhoto = false
    @State private var attachments: [StoredCaseAttachment] = []
    @State private var otTimer = OTTimerService.shared

    private let handoverCaseID: UUID?

    init(
        existing: SurgicalCaseDTO? = nil,
        handoverCaseID: UUID? = nil,
        preset: CaseEditorPreset = .standard
    ) {
        self.handoverCaseID = handoverCaseID
        _viewModel = State(initialValue: CaseEditorViewModel(existing: existing, preset: preset))
    }

    var body: some View {
        NavigationStack {
            Form {
                entryModeSection
                otTimerSection
                aiAssistSection
                basicDetailsSection
                specialtySection
                roleSection
                consultantSection
                operativeSection
                if viewModel.entryMode == .full {
                    equipmentSection
                    pathologySection
                    outcomeSection
                    followUpSection
                    learningSection
                    attachmentsSection
                    tagsSection
                } else {
                    Section {
                        Button {
                            withAnimation {
                                viewModel.entryMode = .full
                            }
                        } label: {
                            Label("Show Equipment, Pathology, Outcomes & Photos", systemImage: "slider.horizontal.3")
                        }
                    }
                }
            }
            .navigationTitle(viewModel.navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if viewModel.hasUnsavedChanges {
                            showDiscardConfirm = true
                        } else {
                            dismiss()
                        }
                    }
                }
            }
            .confirmationDialog("Discard unsaved changes?", isPresented: $showDiscardConfirm, titleVisibility: .visible) {
                Button("Discard Changes", role: .destructive) { dismiss() }
                Button("Keep Editing", role: .cancel) {}
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                stickyMiniHeader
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
            .sheet(isPresented: $showSpinalPicker) {
                SpinalLevelPickerSheet(spinalLevel: $viewModel.draft.spinalLevel)
            }
            .sheet(isPresented: $showGradingSheet) {
                NeuroGradingSheet(gradingSummary: $viewModel.draft.gradingSummary)
            }
            .sheet(isPresented: $showICD10Picker) {
                ICD10PickerSheet(selectedCode: $viewModel.draft.icd10Code)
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
                if viewModel.draft.consultantName.isEmpty && !store.preferences.defaultConsultant.isEmpty {
                    viewModel.draft.consultantName = store.preferences.defaultConsultant
                }
                if viewModel.draft.procedureName.isEmpty, let defaultRole = store.preferences.defaultRole {
                    viewModel.draft.role = defaultRole
                }
                if viewModel.draft.caseNumber.isEmpty {
                    viewModel.draft.caseNumber = store.nextCaseNumberSuggestion()
                }
                attachments = AttachmentStorageService.attachments(for: viewModel.draft.id)
            }
            .onChange(of: selectedPhotoItems) { _, items in
                guard !items.isEmpty else { return }
                Task {
                    for item in items {
                        if let data = try? await item.loadTransferable(type: Data.self) {
                            _ = try? AttachmentStorageService.saveImageData(data, for: viewModel.draft.id)
                        }
                    }
                    attachments = AttachmentStorageService.attachments(for: viewModel.draft.id)
                    viewModel.draft.attachmentCount = attachments.count
                    selectedPhotoItems = []
                }
            }
            .onChange(of: pathologyPhotoItem) { _, item in
                guard let item else { return }
                Task {
                    isScanningPathologyPhoto = true
                    defer {
                        isScanningPathologyPhoto = false
                        // Immediately discard photo reference so nothing is stored on disk
                        pathologyPhotoItem = nil
                    }
                    if let data = try? await item.loadTransferable(type: Data.self) {
                        do {
                            let result = try await HistopathologyOCRService.extractPathology(fromImageData: data)
                            viewModel.applyPathologyExtraction(result.extraction)
                            store.showToast("Pathology extracted & photo discarded")
                        } catch {
                            aiError = error.localizedDescription
                        }
                    }
                }
            }
            .onChange(of: dictation.transcript) { _, newValue in
                viewModel.replaceDictation(newValue)
            }
        }
    }

    // MARK: - Sections

    private var entryModeSection: some View {
        Section {
            Picker("Entry Mode", selection: $viewModel.entryMode) {
                ForEach(CaseEditorViewModel.EntryMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            if viewModel.canShowRepeatLastCase, let lastCase = store.cases.first {
                Button {
                    viewModel.applyTemplateFromLastCase(lastCase)
                } label: {
                    Label("Repeat Last Case (\(lastCase.procedureName))", systemImage: "doc.on.doc")
                        .font(.subheadline)
                }
            }

            if handoverCaseID != nil,
               !viewModel.draft.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Button {
                    Task { await runHandoverEnrichment() }
                } label: {
                    HStack {
                        if isEnrichingHandover {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Image(systemName: "sparkles")
                        }
                        Text(isEnrichingHandover ? "Extracting Handover Findings…" : "Auto-fill from Handover Findings")
                    }
                    .font(.subheadline.weight(.medium))
                }
                .disabled(isEnrichingHandover)
            }
        }
    }

    private var aiAssistSection: some View {
        Section {
            TextField("Paste or dictate a quick case summary…", text: $aiQuickNote, axis: .vertical)
                .lineLimit(2...4)

            HStack(spacing: 12) {
                Button {
                    Task { await runAutoFill() }
                } label: {
                    Label("Auto-Fill Fields", systemImage: "sparkles")
                }
                .disabled(isRunningAI || aiQuickNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Spacer()

                Button {
                    Task { await runTagAndPolish() }
                } label: {
                    Label("Tag & Polish", systemImage: "tag")
                }
                .disabled(isRunningAI || (viewModel.draft.procedureName.isEmpty && viewModel.draft.whatILearned.isEmpty && viewModel.draft.notes.isEmpty))
            }
            .font(.subheadline.weight(.medium))

            if isRunningAI {
                ProgressView("Analyzing on-device…")
                    .font(.caption)
            }
            if let aiError {
                Text(aiError)
                    .font(.caption)
                    .foregroundStyle(OperomeTheme.danger)
            }
        } header: {
            Label("On-Device AI Assist", systemImage: "sparkles")
        }
    }

    private func runAutoFill() async {
        isRunningAI = true
        aiError = nil
        defer { isRunningAI = false }
        do {
            let extraction = try await OperomeAIAnalyzer.shared.parseDictationToCase(aiQuickNote)
            viewModel.applyAIExtraction(extraction)
        } catch {
            aiError = error.localizedDescription
        }
    }

    private func runTagAndPolish() async {
        isRunningAI = true
        aiError = nil
        defer { isRunningAI = false }
        do {
            let suggestion = try await OperomeAIAnalyzer.shared.suggestTagsAndPolishNotes(for: viewModel.draft)
            viewModel.applyAITagAndNoteSuggestion(suggestion)
        } catch {
            aiError = error.localizedDescription
        }
    }

    private var stickyMiniHeader: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Text(viewModel.draft.procedureName.isEmpty ? "Untitled Case" : viewModel.draft.procedureName)
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
                Spacer()
                Text("\(DateFormatting.dayMonth.string(from: viewModel.draft.date)) · \(viewModel.draft.role.shortName)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 8) {
                ProgressView(value: Double(viewModel.essentialCompletedCount), total: 4)
                    .tint(viewModel.essentialCompletedCount == 4 ? .green : OperomeTheme.accent)
                Text("Essential \(viewModel.essentialCompletedCount)/4 · Optional \(viewModel.optionalCompletedCount)/7")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, OperomeTheme.screenPadding)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
        .overlay(alignment: .bottom) {
            Divider()
        }
    }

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
            if viewModel.isHospitalMissing {
                inlineRequiredHint("Hospital is required")
            }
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
            if viewModel.isDiagnosisMissing {
                inlineRequiredHint("Diagnosis is required")
            }
            Button {
                showICD10Picker = true
            } label: {
                HStack {
                    Text("ICD-10 Code")
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(viewModel.draft.icd10Code.isEmpty ? "Select" : viewModel.draft.icd10Code)
                        .foregroundStyle(viewModel.draft.icd10Code.isEmpty ? .secondary : OperomeTheme.accent)
                        .lineLimit(1)
                }
            }
            HStack {
                TextField("Procedure Performed", text: $viewModel.draft.procedureName)
                Button {
                    showProcedurePicker = true
                } label: {
                    Image(systemName: "list.bullet.rectangle")
                }
            }
            if viewModel.isProcedureMissing {
                inlineRequiredHint("Procedure is required")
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

    private var otTimerSection: some View {
        Section {
            if otTimer.isRunning {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label(otTimer.formattedElapsed, systemImage: "timer")
                            .font(.title3.weight(.bold).monospacedDigit())
                            .foregroundStyle(OperomeTheme.accent)
                        Spacer()
                        Text(otTimer.currentMilestone.rawValue)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(OperomeTheme.accent.opacity(0.14), in: Capsule())
                            .foregroundStyle(OperomeTheme.accent)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(OTTimerService.Milestone.allCases) { milestone in
                                Button(milestone.rawValue) {
                                    otTimer.stampMilestone(milestone)
                                    Haptics.light()
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.mini)
                                .tint(otTimer.currentMilestone == milestone ? OperomeTheme.accent : .secondary)
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        Button(otTimer.isPaused ? "Resume" : "Pause") {
                            otTimer.isPaused ? otTimer.resume() : otTimer.pause()
                        }
                        .buttonStyle(.bordered)

                        Button("Stop & Apply Duration") {
                            let mins = otTimer.stopAndReturnMinutes()
                            viewModel.draft.durationMinutes = mins
                            Haptics.success()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(OperomeTheme.accent)
                    }
                }
                .padding(.vertical, 4)
            } else {
                Button {
                    otTimer.start(
                        procedureName: viewModel.draft.procedureName,
                        specialty: viewModel.draft.specialty.rawValue
                    )
                    Haptics.light()
                } label: {
                    Label("Start Live OT Timer (Dynamic Island)", systemImage: "stopwatch")
                        .font(.subheadline.weight(.medium))
                }
            }
        } header: {
            OperomeFormSectionHeader(title: "Live OT Timer", systemImage: "stopwatch")
        }
    }

    private var operativeSection: some View {
        Section {
            TextField("Approach", text: $viewModel.draft.approach)
            CranialApproachPickerRow(approach: $viewModel.draft.approach)
            TextField("Position", text: $viewModel.draft.position)
            Picker("Side", selection: $viewModel.draft.side) {
                ForEach(OperativeSide.allCases) { Text($0.rawValue).tag($0) }
            }
            HStack {
                Text("Duration")
                Spacer()
                Picker("Hours", selection: Binding(
                    get: { viewModel.draft.durationMinutes / 60 },
                    set: { viewModel.draft.durationMinutes = ($0 * 60) + (viewModel.draft.durationMinutes % 60) }
                )) {
                    ForEach(0..<24, id: \.self) { h in
                        Text("\(h) h").tag(h)
                    }
                }
                .pickerStyle(.menu)
                Picker("Minutes", selection: Binding(
                    get: { (viewModel.draft.durationMinutes % 60) / 5 * 5 },
                    set: { viewModel.draft.durationMinutes = (viewModel.draft.durationMinutes / 60) * 60 + $0 }
                )) {
                    ForEach(Array(stride(from: 0, through: 55, by: 5)), id: \.self) { m in
                        Text("\(m) m").tag(m)
                    }
                }
                .pickerStyle(.menu)
            }
            if viewModel.isDurationMissing {
                inlineRequiredHint("Duration must be greater than 0")
            }
            Stepper("Blood loss: \(viewModel.draft.bloodLossML) mL", value: $viewModel.draft.bloodLossML, in: 0...10000, step: 50)
            Button {
                showSpinalPicker = true
            } label: {
                HStack {
                    Text("Spinal Level")
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(viewModel.draft.spinalLevel.isEmpty ? "Tap to select (C0–S1)" : viewModel.draft.spinalLevel)
                        .foregroundStyle(viewModel.draft.spinalLevel.isEmpty ? .secondary : OperomeTheme.accent)
                }
            }
            Button {
                showGradingSheet = true
            } label: {
                HStack {
                    Text("Neurosurgical Grading")
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(viewModel.draft.gradingSummary.isEmpty ? "Simpson, EOR, Hunt & Hess…" : viewModel.draft.gradingSummary)
                        .foregroundStyle(viewModel.draft.gradingSummary.isEmpty ? .secondary : OperomeTheme.accent)
                        .lineLimit(1)
                }
            }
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
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 8)], spacing: 8) {
                equipmentChip("Microscope", systemImage: "eye", isOn: $viewModel.draft.microscopeUsed)
                equipmentChip("Navigation", systemImage: "location.north.circle", isOn: $viewModel.draft.neuronavigationUsed)
                equipmentChip("Endoscope", systemImage: "camera.aperture", isOn: $viewModel.draft.endoscopeUsed)
                equipmentChip("IOM", systemImage: "waveform.path.ecg", isOn: $viewModel.draft.neurophysiologyMonitoring)
                equipmentChip("Fluoroscopy", systemImage: "rays", isOn: $viewModel.draft.fluoroscopyUsed)
                equipmentChip("Ultrasound", systemImage: "dot.radiowaves.left.and.right", isOn: $viewModel.draft.ultrasoundUsed)
                equipmentChip("Robot", systemImage: "cpu", isOn: $viewModel.draft.robotAssisted)
            }
            .padding(.vertical, 4)
        } header: {
            OperomeFormSectionHeader(title: "Equipment & Adjuncts", systemImage: "cpu")
        }
    }

    private func equipmentChip(_ title: String, systemImage: String, isOn: Binding<Bool>) -> some View {
        Button {
            isOn.wrappedValue.toggle()
            Haptics.light()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.caption.weight(.semibold))
                Text(title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity)
            .background(
                isOn.wrappedValue ? OperomeTheme.accent.opacity(0.18) : Color.secondary.opacity(0.08),
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isOn.wrappedValue ? OperomeTheme.accent.opacity(0.45) : Color.clear, lineWidth: 1)
            }
            .foregroundStyle(isOn.wrappedValue ? OperomeTheme.accent : .primary)
        }
        .buttonStyle(.plain)
    }

    private func inlineRequiredHint(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.circle.fill")
            .font(.caption)
            .foregroundStyle(OperomeTheme.danger)
    }

    private var pathologySection: some View {
        Section {
            PhotosPicker(
                selection: $pathologyPhotoItem,
                matching: .images
            ) {
                HStack(spacing: 8) {
                    if isScanningPathologyPhoto {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: "doc.viewfinder")
                            .foregroundStyle(OperomeTheme.accent)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(isScanningPathologyPhoto ? "Reading Histopathology Photo…" : "Scan Histopathology Photo (Auto-Deletes)")
                            .font(.subheadline.weight(.medium))
                        Text("Extracts diagnosis, WHO grade & molecular markers, then deletes the photo.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .disabled(isScanningPathologyPhoto)

            VStack(alignment: .leading, spacing: 8) {
                TextField("Paste pathology snippet to auto-fill…", text: $pathologySnippet, axis: .vertical)
                    .lineLimit(2...5)
                Button {
                    Task { await runPathologyExtraction() }
                } label: {
                    HStack(spacing: 6) {
                        if isExtractingPathology {
                            ProgressView().controlSize(.small)
                        } else {
                            Image(systemName: "sparkles")
                        }
                        Text(isExtractingPathology ? "Extracting…" : "Extract Pathology & WHO Grade")
                    }
                    .font(.caption.weight(.semibold))
                }
                .disabled(isExtractingPathology || pathologySnippet.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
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
        let isFieldRecording = dictation.isRecording && viewModel.activeDictationField == field
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                Spacer()
                if isFieldRecording {
                    HStack(spacing: 4) {
                        Image(systemName: "waveform")
                            .symbolEffect(.variableColor.iterative)
                        Text("Listening…")
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(OperomeTheme.danger)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(OperomeTheme.danger.opacity(0.12), in: Capsule())
                }
                Button {
                    if isFieldRecording {
                        dictation.stop()
                        viewModel.isListening = false
                        viewModel.activeDictationField = nil
                    } else {
                        viewModel.activeDictationField = field
                        viewModel.isListening = true
                        Task {
                            try? await dictation.start()
                        }
                        Haptics.light()
                    }
                } label: {
                    Image(systemName: isFieldRecording ? "stop.circle.fill" : "mic.circle")
                        .foregroundStyle(isFieldRecording ? OperomeTheme.danger : OperomeTheme.accent)
                }
            }
            TextField(title, text: text, axis: .vertical)
                .lineLimit(3...8)
        }
    }

    private var attachmentsSection: some View {
        Section("Images & Scans") {
            PhotosPicker(
                selection: $selectedPhotoItems,
                maxSelectionCount: 6,
                matching: .images
            ) {
                Label("Attach CT / MRI / Intra-op Photos", systemImage: "photo.on.rectangle.angled")
            }

            if !attachments.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(attachments) { attachment in
                            if let uiImage = UIImage(contentsOfFile: attachment.url.path) {
                                ZStack(alignment: .topTrailing) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 84, height: 84)
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                                    Button {
                                        AttachmentStorageService.delete(attachment)
                                        attachments = AttachmentStorageService.attachments(for: viewModel.draft.id)
                                        viewModel.draft.attachmentCount = attachments.count
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundStyle(.white, OperomeTheme.danger)
                                    }
                                    .offset(x: 4, y: -4)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private func runHandoverEnrichment() async {
        isEnrichingHandover = true
        aiError = nil
        defer { isEnrichingHandover = false }
        do {
            let enrichment = try await OperomeAIAnalyzer.shared.enrichHandoverFindings(
                viewModel.draft.notes,
                procedureName: viewModel.draft.procedureName
            )
            viewModel.applyHandoverEnrichment(enrichment)
        } catch {
            aiError = error.localizedDescription
        }
    }

    private func runPathologyExtraction() async {
        isExtractingPathology = true
        aiError = nil
        defer { isExtractingPathology = false }
        do {
            let extracted = try await OperomeAIAnalyzer.shared.extractPathology(from: pathologySnippet)
            viewModel.applyPathologyExtraction(extracted)
            pathologySnippet = ""
        } catch {
            aiError = error.localizedDescription
        }
    }

    private func save() async {
        guard viewModel.validate() else { return }
        viewModel.isSaving = true
        viewModel.prepareForSave(caseNumberSuggestion: store.nextCaseNumberSuggestion())
        let succeeded = await store.save(viewModel.draft)
        viewModel.isSaving = false
        if succeeded {
            if let handoverCaseID {
                store.markHandoverCaseImported(handoverCaseID)
            }
            store.showToast("Case saved")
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
