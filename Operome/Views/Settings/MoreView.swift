import SwiftUI
import UniformTypeIdentifiers

struct MoreView: View {
    var showDoneButton: Bool = false
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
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
    @State private var showHandoverSignIn = false
    @State private var isSyncingHandover = false
    @State private var showClearAllConfirm = false
    @State private var appLock = AppLockService.shared
    @State private var themeSettings = ThemeSettings.shared
    @State private var showEncryptedBackupPrompt = false
    @State private var backupPassphrase = ""
    @State private var showRestorePassphrasePrompt = false
    @State private var restorePassphrase = ""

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

                Section("Insights & Tools") {
                    NavigationLink {
                        PortfolioView()
                    } label: {
                        Label("Surgical Portfolio", systemImage: "doc.richtext")
                    }
                    NavigationLink {
                        PearlsReviewView()
                    } label: {
                        Label("Pearls & M&M Review", systemImage: "lightbulb")
                    }
                    NavigationLink {
                        ConsultantHospitalProfilesView()
                    } label: {
                        Label("Consultant & Hospital Profiles", systemImage: "person.text.rectangle")
                    }
                    NavigationLink {
                        ScrollView {
                            AnalyticsAICard()
                                .padding(OperomeTheme.screenPadding)
                        }
                        .navigationTitle("AI Logbook Assistant")
                        .operomeScreenBackground()
                    } label: {
                        Label("AI Logbook Assistant", systemImage: "sparkles")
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

                Section("Backup & Trash") {
                    if let lastDate = BackupService.lastBackupDate {
                        LabeledContent("Last Backup", value: DateFormatting.medium.string(from: lastDate))
                    }
                    Button {
                        Task { await createBackup(passphrase: nil) }
                    } label: {
                        Label("Create Local Backup", systemImage: "externaldrive")
                    }
                    Button {
                        backupPassphrase = ""
                        showEncryptedBackupPrompt = true
                    } label: {
                        Label("Create Encrypted Backup", systemImage: "lock.doc")
                    }
                    Button {
                        showRestoreImporter = true
                    } label: {
                        Label("Restore from Backup", systemImage: "arrow.counterclockwise")
                    }
                    NavigationLink {
                        RecentlyDeletedView()
                    } label: {
                        HStack {
                            Label("Recently Deleted", systemImage: "trash")
                            Spacer()
                            if !store.recentlyDeletedCases.isEmpty {
                                Text("\(store.recentlyDeletedCases.count)")
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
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

                Section("Handover Sync (Supabase)") {
                    if let email = store.handoverAccountEmail {
                        LabeledContent("Account", value: email)
                        LabeledContent("Pending Import", value: "\(store.pendingHandoverCases.count)")
                        Button {
                            Task {
                                isSyncingHandover = true
                                await store.refreshHandoverOutbox()
                                isSyncingHandover = false
                            }
                        } label: {
                            Label(isSyncingHandover ? "Syncing…" : "Sync Handover Cases", systemImage: "arrow.triangle.2.circlepath")
                        }
                        .disabled(isSyncingHandover)

                        Button("Sign Out of Handover", role: .destructive) {
                            store.signOutFromHandover()
                        }
                    } else {
                        Button {
                            showHandoverSignIn = true
                        } label: {
                            Label("Connect Handover Account", systemImage: "person.badge.key")
                        }
                        Text("Sign in with your Handover Supabase account to pull cases exported from Handover.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if let error = store.handoverSyncError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(OperomeTheme.danger)
                    }
                }

                Section("Notifications") {
                    HStack(spacing: 8) {
                        NotificationStatusPill(label: "Daily", isOn: store.preferences.remindIfNoCaseToday)
                        NotificationStatusPill(label: "Weekly", isOn: store.preferences.weeklySummaryEnabled)
                        NotificationStatusPill(label: "Monthly", isOn: store.preferences.monthlySummaryEnabled)
                    }
                    .listRowSeparator(.hidden, edges: .bottom)

                    DatePicker(
                        "Daily Reminder Time",
                        selection: Binding(
                            get: { store.preferences.dailyReminderDate },
                            set: { newDate in
                                var updated = store.preferences
                                updated.dailyReminderDate = newDate
                                Task { await store.savePreferences(updated) }
                            }
                        ),
                        displayedComponents: .hourAndMinute
                    )

                    Toggle("Pending Pathology Reminders", isOn: Binding(
                        get: { store.preferences.remindPendingPathology },
                        set: { value in
                            var updated = store.preferences
                            updated.remindPendingPathology = value
                            Task { await store.savePreferences(updated) }
                        }
                    ))

                    Toggle("Due Follow-Up Reminders", isOn: Binding(
                        get: { store.preferences.remindDueFollowUp },
                        set: { value in
                            var updated = store.preferences
                            updated.remindDueFollowUp = value
                            Task { await store.savePreferences(updated) }
                        }
                    ))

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

                Section("AI & Privacy Controls") {
                    Toggle("Enable On-Device AI", isOn: Binding(
                        get: { store.preferences.aiEnabled },
                        set: { value in
                            var updated = store.preferences
                            updated.aiEnabled = value
                            Task { await store.savePreferences(updated) }
                        }
                    ))

                    Toggle("Include Consultant & Hospital", isOn: Binding(
                        get: { store.preferences.aiIncludeConsultantAndHospital },
                        set: { value in
                            var updated = store.preferences
                            updated.aiIncludeConsultantAndHospital = value
                            Task { await store.savePreferences(updated) }
                        }
                    ))
                    .disabled(!store.preferences.aiEnabled)

                    LabeledContent("Engine", value: "Apple Foundation Models")
                    Text(OperomeAIAnalyzer.shared.availability().statusMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Appearance & Security") {
                    Picker("Accent Theme", selection: $themeSettings.selectedAccent) {
                        ForEach(OperomeAccentOption.allCases) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                    Toggle("App Lock (Face ID / Passcode)", isOn: $appLock.isEnabled)
                    Toggle("PHI Vault Separation (AES-GCM)", isOn: Binding(
                        get: { PHIVaultService.isEnabled },
                        set: { PHIVaultService.isEnabled = $0 }
                    ))
                    Toggle("Weekly Auto-Backup", isOn: Binding(
                        get: { BackgroundBackupScheduler.isEnabled },
                        set: { BackgroundBackupScheduler.isEnabled = $0 }
                    ))
                }

                Section("About & Diagnostics") {
                    LabeledContent("App", value: "Operome")
                    LabeledContent("Version", value: appVersionString)
                    LabeledContent("Storage", value: "On-device encrypted")
                    LabeledContent("Cases", value: "\(store.cases.count)")
                    Button {
                        if let logURL = try? OperomeLogger.shared.exportDiagnosticLogURL() {
                            backupURL = logURL
                            showShare = true
                        }
                    } label: {
                        Label("Export PHI-Free Diagnostic Log", systemImage: "doc.text.magnifyingglass")
                    }
                }

                if !store.cases.isEmpty {
                    Section("Reset") {
                        Button("Clear All Cases", role: .destructive) {
                            showClearAllConfirm = true
                        }
                    }
                }
            }
            .confirmationDialog("Delete all \(store.cases.count) cases?", isPresented: $showClearAllConfirm, titleVisibility: .visible) {
                Button("Delete All Cases", role: .destructive) {
                    Task { await store.deleteAllCases() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This permanently deletes all logged and demo cases from this device. Create a backup first if you want to keep a copy.")
            }
            .operomeFormListSurface()
            .operomeNavigationChrome()
            .navigationTitle("Settings & More")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                if showDoneButton {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
            }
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
            .sheet(isPresented: $showHandoverSignIn) {
                HandoverSignInSheet()
            }
            .alert("Encrypted Backup Passphrase", isPresented: $showEncryptedBackupPrompt) {
                SecureField("Enter passphrase", text: $backupPassphrase)
                Button("Create Backup") {
                    let pass = backupPassphrase
                    backupPassphrase = ""
                    Task { await createBackup(passphrase: pass) }
                }
                Button("Cancel", role: .cancel) { backupPassphrase = "" }
            } message: {
                Text("Remember this passphrase—it is required to decrypt and restore this backup.")
            }
            .alert("Encrypted Backup", isPresented: $showRestorePassphrasePrompt) {
                SecureField("Backup passphrase", text: $restorePassphrase)
                Button("Decrypt & Preview") {
                    let pass = restorePassphrase
                    restorePassphrase = ""
                    if let url = pendingRestoreURL {
                        Task { await prepareRestore(from: url, passphrase: pass) }
                    }
                }
                Button("Cancel", role: .cancel) {
                    restorePassphrase = ""
                    pendingRestoreURL = nil
                }
            } message: {
                Text("Enter the passphrase used to encrypt this backup.")
            }
        }
        .operomeScreenBackground()
    }

    private func prepareRestore(from url: URL, passphrase: String? = nil) async {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }
        pendingRestoreURL = url
        do {
            restorePreview = try await store.previewBackup(from: url, passphrase: passphrase)
            if let passphrase, !passphrase.isEmpty {
                restorePassphrase = passphrase
            }
            restoreMode = .replace
            showRestoreConfirmation = true
        } catch BackupService.BackupError.passphraseRequired {
            showRestorePassphrasePrompt = true
        } catch {
            restoreMessage = error.localizedDescription
            pendingRestoreURL = nil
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

        let pass = restorePassphrase.isEmpty ? nil : restorePassphrase
        let succeeded = await store.restoreBackup(from: pendingRestoreURL, mode: restoreMode, passphrase: pass)
        if succeeded {
            restoreMessage = "Restored \(store.cases.count) cases from backup."
            showRestoreConfirmation = false
            self.pendingRestoreURL = nil
            restorePreview = nil
            restorePassphrase = ""
        } else {
            restoreMessage = store.errorMessage
        }
    }

    private var appVersionString: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    private func createBackup(passphrase: String?) async {
        do {
            let url = try BackupService.createLocalBackup(
                cases: store.cases,
                consultants: store.consultants,
                procedures: store.procedures,
                preferences: store.preferences,
                passphrase: passphrase
            )
            backupURL = url
            backupMessage = (passphrase?.isEmpty == false)
                ? "Encrypted backup saved."
                : "Backup saved with Complete File Protection."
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
    @State private var showDeduplicate = false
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
            Button("Clean Up", systemImage: "sparkles") { showDeduplicate = true }
            Button("Add", systemImage: "plus") { showAdd = true }
        }
        .sheet(isPresented: $showDeduplicate) {
            DuplicateCleanupSheet(
                title: "Clean Up Procedures",
                kind: "procedure",
                names: store.procedures.map(\.name)
            ) { canonical, dupes in
                await store.mergeProcedures(canonicalName: canonical, duplicateNames: dupes)
            }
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
    @State private var showDeduplicate = false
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
            Button("Clean Up", systemImage: "sparkles") { showDeduplicate = true }
            Button("Add", systemImage: "plus") { showAdd = true }
        }
        .sheet(isPresented: $showDeduplicate) {
            DuplicateCleanupSheet(
                title: "Clean Up Consultants",
                kind: "consultant",
                names: store.consultants.map(\.name)
            ) { canonical, dupes in
                await store.mergeConsultants(canonicalName: canonical, duplicateNames: dupes)
            }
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

private struct HandoverSignInSheet: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var password = ""
    @State private var isSubmitting = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("Password", text: $password)
                } header: {
                    Text("Handover Account")
                } footer: {
                    Text("Uses your existing Handover Supabase login to read exported OT cases.")
                }

                if let error = store.handoverSyncError {
                    Section {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(OperomeTheme.danger)
                    }
                }

                Section {
                    Button {
                        Task {
                            isSubmitting = true
                            let ok = await store.signInToHandover(email: email, password: password)
                            isSubmitting = false
                            if ok { dismiss() }
                        }
                    } label: {
                        HStack {
                            Spacer()
                            if isSubmitting {
                                ProgressView()
                            } else {
                                Text("Sign In & Sync")
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(isSubmitting || email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty)
                }
            }
            .navigationTitle("Connect Handover")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

private struct DuplicateCleanupSheet: View {
    let title: String
    let kind: String
    let names: [String]
    let onMerge: (_ canonical: String, _ duplicates: [String]) async -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var suggestions: [OperomeDuplicateMergeSuggestion] = []
    @State private var isScanning = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                if isScanning {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text("Scanning \(names.count) entries for duplicates…")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                } else if let errorMessage {
                    Text(errorMessage)
                        .font(.subheadline)
                        .foregroundStyle(OperomeTheme.danger)
                } else if suggestions.isEmpty {
                    EmptyStateView(
                        title: "No duplicates found",
                        message: "Your \(kind) list looks clean and consistent.",
                        systemImage: "checkmark.seal"
                    )
                } else {
                    ForEach(suggestions) { group in
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Keep: \(group.canonicalName)")
                                .font(.headline)
                            Text("Merge: \(group.duplicateNames.joined(separator: ", "))")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            if !group.reason.isEmpty {
                                Text(group.reason)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Button("Merge & Update Cases") {
                                Task {
                                    await onMerge(group.canonicalName, group.duplicateNames)
                                    suggestions.removeAll { $0.id == group.id }
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                            .tint(OperomeTheme.accent)
                            .padding(.top, 4)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                isScanning = true
                defer { isScanning = false }
                do {
                    suggestions = try await OperomeAIAnalyzer.shared.suggestDuplicateMerges(names: names, kind: kind)
                } catch {
                    errorMessage = error.localizedDescription
                }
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
