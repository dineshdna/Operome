import SwiftUI
import UniformTypeIdentifiers

struct MoreView: View {
    @Environment(AppStore.self) private var store
    @State private var backupURL: URL?
    @State private var showShare = false
    @State private var backupMessage: String?
    @State private var showRestoreImporter = false
    @State private var restoreMessage: String?
    @State private var pendingRestoreURL: URL?
    @State private var restorePreview: BackupPreview?
    @State private var restoreMode: BackupRestoreMode = .replace
    @State private var showRestoreConfirmation = false
    @State private var isRestoring = false

    var body: some View {
        NavigationStack {
            List {
                Section("Profile") {
                    NavigationLink {
                        ResidentProfileView()
                    } label: {
                        HStack(spacing: 12) {
                            ProfileAvatarView(name: store.preferences.residentName, size: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(store.preferences.displayName)
                                if !store.preferences.residencyYear.isEmpty || !store.preferences.defaultHospital.isEmpty {
                                    Text([store.preferences.residencyYear, store.preferences.defaultHospital]
                                        .filter { !$0.isEmpty }
                                        .joined(separator: " · "))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }

                Section("Insights") {
                    NavigationLink {
                        AnalyticsView()
                    } label: {
                        Label("Analytics", systemImage: "chart.bar")
                    }
                    NavigationLink {
                        StatisticsView()
                    } label: {
                        Label("Statistics", systemImage: "function")
                    }
                    NavigationLink {
                        PortfolioView()
                    } label: {
                        Label("Surgical Portfolio", systemImage: "doc.richtext")
                    }
                    NavigationLink {
                        ExportView()
                    } label: {
                        Label("Export", systemImage: "square.and.arrow.up")
                    }
                }

                Section("Library") {
                    NavigationLink {
                        ProcedureLibraryView()
                    } label: {
                        Label("Procedure Database", systemImage: "books.vertical")
                    }
                    NavigationLink {
                        ConsultantLibraryView()
                    } label: {
                        Label("Consultants", systemImage: "person.2")
                    }
                }

                Section("Backup") {
                    Button {
                        Task { await createBackup() }
                    } label: {
                        Label("Create Local Backup", systemImage: "externaldrive")
                    }
                    Button {
                        showRestoreImporter = true
                    } label: {
                        Label("Restore from Backup", systemImage: "arrow.counterclockwise")
                    }
                    if let backupMessage {
                        Text(backupMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if let restoreMessage {
                        Text(restoreMessage)
                            .font(.caption)
                            .foregroundStyle(restoreMessage.contains("Restored") ? .green : .secondary)
                    }
                }

                Section("Notifications") {
                    HStack(spacing: 8) {
                        NotificationStatusPill(label: "Daily", isOn: store.preferences.remindIfNoCaseToday)
                        NotificationStatusPill(label: "Weekly", isOn: store.preferences.weeklySummaryEnabled)
                        NotificationStatusPill(label: "Monthly", isOn: store.preferences.monthlySummaryEnabled)
                    }
                    .listRowSeparator(.hidden, edges: .bottom)

                    Button("Enable Reminders") {
                        Task {
                            await store.refreshNotifications()
                            Haptics.success()
                        }
                    }
                    Text("Daily reminder only if no case is logged today. Reschedules when you save a case.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("About") {
                    LabeledContent("App", value: "Operome")
                    LabeledContent("Architecture", value: "MVVM + SwiftData")
                    LabeledContent("Cases", value: "\(store.cases.count)")
                }
            }
            .operomeFormListSurface()
            .operomeNavigationChrome()
            .navigationTitle("More")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showShare) {
                if let backupURL {
                    ShareSheet(items: [backupURL])
                }
            }
            .fileImporter(
                isPresented: $showRestoreImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    Task { await prepareRestore(from: url) }
                case .failure(let error):
                    restoreMessage = error.localizedDescription
                }
            }
            .sheet(isPresented: $showRestoreConfirmation) {
                if let restorePreview {
                    RestoreBackupSheet(
                        preview: restorePreview,
                        mode: $restoreMode,
                        isRestoring: isRestoring
                    ) {
                        Task { await confirmRestore() }
                    }
                }
            }
        }
        .operomeScreenBackground()
    }

    private func prepareRestore(from url: URL) async {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }
        do {
            restorePreview = try await store.previewBackup(from: url)
            pendingRestoreURL = url
            restoreMode = .replace
            showRestoreConfirmation = true
        } catch {
            restoreMessage = error.localizedDescription
        }
    }

    private func confirmRestore() async {
        guard let pendingRestoreURL else { return }
        isRestoring = true
        defer { isRestoring = false }

        let accessed = pendingRestoreURL.startAccessingSecurityScopedResource()
        defer {
            if accessed { pendingRestoreURL.stopAccessingSecurityScopedResource() }
        }

        let succeeded = await store.restoreBackup(from: pendingRestoreURL, mode: restoreMode)
        if succeeded {
            restoreMessage = "Restored \(store.cases.count) cases from backup."
            showRestoreConfirmation = false
            self.pendingRestoreURL = nil
            restorePreview = nil
        } else {
            restoreMessage = store.errorMessage
        }
    }

    private func createBackup() async {
        do {
            let url = try BackupService.createLocalBackup(
                cases: store.cases,
                consultants: store.consultants,
                procedures: store.procedures,
                preferences: store.preferences
            )
            backupURL = url
            backupMessage = "Backup saved with Complete File Protection."
            showShare = true
            Haptics.success()
        } catch {
            backupMessage = error.localizedDescription
        }
    }
}

struct ProcedureLibraryView: View {
    @Environment(AppStore.self) private var store
    @State private var query = ""
    @State private var showAdd = false
    @State private var procedureToEdit: ProcedureDTO?
    @State private var procedureToDelete: ProcedureDTO?

    var body: some View {
        Group {
            if groupedProcedures.isEmpty {
                EmptyStateView(
                    title: "No procedures",
                    message: "Build your procedure database with specialty categories.",
                    systemImage: "books.vertical",
                    actionTitle: "Add Procedure"
                ) {
                    showAdd = true
                }
            } else {
                List {
                    ForEach(groupedProcedures, id: \.specialty) { group in
                        Section(group.specialty.rawValue) {
                            ForEach(group.procedures) { procedure in
                                Button {
                                    procedureToEdit = procedure
                                } label: {
                                    ProcedureRowView(procedure: procedure)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button("Edit", systemImage: "pencil") {
                                        procedureToEdit = procedure
                                    }
                                    Button(procedure.isFavorite ? "Unfavorite" : "Favorite", systemImage: "star") {
                                        Task { await store.toggleFavoriteProcedure(procedure) }
                                    }
                                    Button("Delete", systemImage: "trash", role: .destructive) {
                                        procedureToDelete = procedure
                                    }
                                }
                                .swipeActions(edge: .leading) {
                                    Button {
                                        Task { await store.toggleFavoriteProcedure(procedure) }
                                    } label: {
                                        Label(procedure.isFavorite ? "Unfavorite" : "Favorite", systemImage: "star")
                                    }
                                    .tint(.orange)
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        procedureToDelete = procedure
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .searchable(text: $query, prompt: "Search procedures or specialties")
        .navigationTitle("Procedures")
        .toolbar {
            Button("Add", systemImage: "plus") { showAdd = true }
        }
        .sheet(isPresented: $showAdd) {
            ProcedureFormSheet(mode: .add) { name, category in
                Task { await store.saveProcedure(name: name, category: category) }
            }
        }
        .sheet(item: $procedureToEdit) { procedure in
            ProcedureFormSheet(mode: .edit(procedure)) { name, category in
                Task { await store.updateProcedure(procedure, name: name, category: category) }
            }
        }
        .confirmationDialog(
            "Remove procedure?",
            isPresented: Binding(
                get: { procedureToDelete != nil },
                set: { if !$0 { procedureToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let procedure = procedureToDelete {
                Button("Remove \(procedure.name)", role: .destructive) {
                    Task {
                        await store.deleteProcedure(id: procedure.id)
                        procedureToDelete = nil
                    }
                }
            }
            Button("Cancel", role: .cancel) {
                procedureToDelete = nil
            }
        } message: {
            if let procedure = procedureToDelete {
                Text("This removes \(procedure.name) from your procedure database. Existing cases will keep their procedure name.")
            }
        }
    }

    private var filtered: [ProcedureDTO] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return store.procedures }
        return store.procedures.filter {
            $0.name.localizedCaseInsensitiveContains(q)
            || $0.category.rawValue.localizedCaseInsensitiveContains(q)
            || $0.aliases.contains(where: { $0.localizedCaseInsensitiveContains(q) })
        }
    }

    private var groupedProcedures: [(specialty: Specialty, procedures: [ProcedureDTO])] {
        let grouped = Dictionary(grouping: filtered, by: \.category)
        return Specialty.allCases.compactMap { specialty in
            guard let items = grouped[specialty], !items.isEmpty else { return nil }
            return (specialty, items.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending })
        }
    }
}

struct ConsultantLibraryView: View {
    @Environment(AppStore.self) private var store
    @State private var showAdd = false
    @State private var name = ""
    @State private var consultantToDelete: ConsultantDTO?

    var body: some View {
        Group {
            if store.consultants.isEmpty {
                EmptyStateView(
                    title: "No consultants",
                    message: "Add consultants you operate with. You can remove them anytime.",
                    systemImage: "person.2",
                    actionTitle: "Add Consultant"
                ) {
                    showAdd = true
                }
            } else {
                List {
                    ForEach(store.consultants) { consultant in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(consultant.name)
                                HStack(spacing: 8) {
                                    Text("Used \(consultant.useCount) times")
                                    if consultant.isCustom {
                                        Text("Custom")
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .contextMenu {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                consultantToDelete = consultant
                            }
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                consultantToDelete = consultant
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Consultants")
        .toolbar {
            Button("Add", systemImage: "plus") { showAdd = true }
        }
        .alert("Add Consultant", isPresented: $showAdd) {
            TextField("Name", text: $name)
            Button("Save") {
                Task {
                    await store.saveConsultant(name: name)
                    name = ""
                }
            }
            Button("Cancel", role: .cancel) { name = "" }
        }
        .confirmationDialog(
            "Remove consultant?",
            isPresented: Binding(
                get: { consultantToDelete != nil },
                set: { if !$0 { consultantToDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let consultant = consultantToDelete {
                Button("Remove \(consultant.name)", role: .destructive) {
                    Task {
                        await store.deleteConsultant(id: consultant.id)
                        consultantToDelete = nil
                    }
                }
            }
            Button("Cancel", role: .cancel) {
                consultantToDelete = nil
            }
        } message: {
            if let consultant = consultantToDelete {
                Text("This removes \(consultant.name) from your consultant list. Existing cases will keep their consultant name.")
            }
        }
    }
}

struct RestoreBackupSheet: View {
    @Environment(\.dismiss) private var dismiss

    let preview: BackupPreview
    @Binding var mode: BackupRestoreMode
    let isRestoring: Bool
    let onRestore: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Backup Summary") {
                    LabeledContent("Schema", value: "v\(preview.schemaVersion)")
                    if let exportedAt = preview.exportedAt {
                        LabeledContent("Exported", value: DateFormatting.medium.string(from: exportedAt))
                    }
                    LabeledContent("Cases", value: "\(preview.caseCount)")
                    LabeledContent("Consultants", value: "\(preview.consultantCount)")
                    LabeledContent("Procedures", value: "\(preview.procedureCount)")
                    LabeledContent("Preferences", value: preview.includesPreferences ? "Included" : "Not included")
                }

                Section("Restore Mode") {
                    Picker("Mode", selection: $mode) {
                        ForEach(BackupRestoreMode.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.inline)
                    Text(mode.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button(isRestoring ? "Restoring…" : "Restore Backup") {
                        onRestore()
                    }
                    .disabled(isRestoring)
                } footer: {
                    Text("Operome validates the backup first and rolls back automatically if restore fails.")
                }
            }
            .navigationTitle("Restore Backup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
