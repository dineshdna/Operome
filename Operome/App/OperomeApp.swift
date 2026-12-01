import SwiftUI
import SwiftData

@main
struct OperomeApp: App {
    @State private var bootstrap = AppBootstrap()
    @State private var appLock = AppLockService.shared
    @Environment(\.scenePhase) private var scenePhase

    init() {
        OperomeModelContainer.prepareStore()
        BackgroundBackupScheduler.register { [bootstrap] in
            await MainActor.run {
                guard let store = bootstrap.store else { return }
                BackgroundBackupScheduler.writeRollingAutoBackup(
                    cases: store.cases,
                    consultants: store.consultants,
                    procedures: store.procedures,
                    preferences: store.preferences
                )
            }
        }
        BackgroundBackupScheduler.scheduleNextWeeklyBackup()
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                bootstrap.rootView
                    .tint(OperomeTheme.accent)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if appLock.isEnabled && (!appLock.isUnlocked || scenePhase != .active) {
                    appLockOverlay
                }
            }
            .task {
                await bootstrap.startIfNeeded()
                if appLock.isEnabled && !appLock.isUnlocked {
                    await appLock.unlock()
                }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .background {
                    appLock.lockIfNeeded()
                } else if phase == .active {
                    Task {
                        if appLock.isEnabled && !appLock.isUnlocked {
                            await appLock.unlock()
                        }
                        await bootstrap.store?.refreshHandoverOutbox()
                    }
                }
            }
            .onOpenURL { url in
                guard url.scheme?.lowercased() == "operome" else { return }
                switch url.host?.lowercased() {
                case "new-case":
                    OperomeIntentCoordinator.shared.pendingDraft = SurgicalCaseDTO.blank(
                        hospital: bootstrap.store?.preferences.defaultHospital ?? ""
                    )
                case "quick-emergency":
                    var draft = SurgicalCaseDTO.blank(
                        hospital: bootstrap.store?.preferences.defaultHospital ?? ""
                    )
                    draft.urgency = .emergency
                    draft.specialty = .trauma
                    OperomeIntentCoordinator.shared.pendingDraft = draft
                default:
                    break
                }
            }
        }
    }

    private var appLockOverlay: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(OperomeTheme.accent)
                Text("Operome Locked")
                    .font(.title3.weight(.bold))
                if let error = appLock.lastError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
                Button("Unlock with Face ID / Passcode") {
                    Task { await appLock.unlock() }
                }
                .buttonStyle(.borderedProminent)
                .tint(OperomeTheme.accent)
            }
        }
    }
}

@Observable
@MainActor
final class AppBootstrap {
    private(set) var container: ModelContainer?
    private(set) var store: AppStore?
    private(set) var errorMessage: String?
    private(set) var storeRecoveryError: StoreOpenError?
    private(set) var recoveryExportURL: URL?
    private(set) var recoveryStatusMessage: String?
    private(set) var needsOnboarding = false
    private var didStart = false

    private static let onboardingKey = "operome.onboarding.completed"

    @ViewBuilder
    var rootView: some View {
        if let container, let store {
            if needsOnboarding {
                OnboardingView { name, year, hospital, includeDemo in
                    await self.completeOnboarding(
                        name: name,
                        year: year,
                        hospital: hospital,
                        includeDemo: includeDemo,
                        container: container,
                        store: store
                    )
                }
            } else {
                RootTabView()
                    .environment(store)
                    .modelContainer(container)
            }
        } else if let storeRecoveryError {
            storeRecoveryView(storeRecoveryError)
        } else if let errorMessage {
            startupErrorView(errorMessage)
        } else {
            startupLoadingView
        }
    }

    func startIfNeeded() async {
        guard !didStart else { return }
        didStart = true

        do {
            let container = try OperomeModelContainer.make()
            let repository = SwiftDataCaseRepository(modelContext: container.mainContext)
            let store = AppStore(repository: repository)
            self.container = container
            self.store = store
            self.storeRecoveryError = nil

            let existingCount = (try? container.mainContext.fetchCount(FetchDescriptor<SurgicalCase>())) ?? 0
            let completed = UserDefaults.standard.bool(forKey: Self.onboardingKey) || existingCount > 0
            if existingCount > 0 {
                UserDefaults.standard.set(true, forKey: Self.onboardingKey)
            }
            self.needsOnboarding = !completed

            if completed {
                Task {
                    SeedData.seedIfNeeded(context: container.mainContext, includeDemoCases: true)
                    await store.refresh()
                }
            }
        } catch let error as StoreOpenError {
            storeRecoveryError = error
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func completeOnboarding(
        name: String,
        year: String,
        hospital: String,
        includeDemo: Bool,
        container: ModelContainer,
        store: AppStore
    ) async {
        SeedData.seedIfNeeded(context: container.mainContext, includeDemoCases: includeDemo)
        await store.refresh()
        var prefs = store.preferences
        if !name.isEmpty { prefs.residentName = name }
        if !year.isEmpty { prefs.residencyYear = year }
        if !hospital.isEmpty { prefs.defaultHospital = hospital }
        await store.savePreferences(prefs)
        UserDefaults.standard.set(true, forKey: Self.onboardingKey)
        needsOnboarding = false
    }

    func exportStoreForRecovery() {
        do {
            recoveryExportURL = try OperomeModelContainer.exportStoreFilesForRecovery()
            recoveryStatusMessage = "Store files copied. Share this folder before resetting the database."
        } catch {
            recoveryStatusMessage = error.localizedDescription
        }
    }

    func resetStoreAndRetry() async {
        do {
            try OperomeModelContainer.resetStoreFiles()
            recoveryExportURL = nil
            recoveryStatusMessage = nil
            storeRecoveryError = nil
            errorMessage = nil
            container = nil
            store = nil
            didStart = false
            await startIfNeeded()
        } catch {
            recoveryStatusMessage = error.localizedDescription
        }
    }

    private var startupLoadingView: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.93, green: 0.96, blue: 0.98), Color(red: 0.96, green: 0.97, blue: 0.99)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 44))
                    .foregroundStyle(OperomeTheme.accent)
                ProgressView("Loading Operome…")
                    .font(.subheadline.weight(.medium))
            }
        }
    }

    private func startupErrorView(_ message: String) -> some View {
        ContentUnavailableView {
            Label("Unable to Start", systemImage: "exclamationmark.triangle")
        } description: {
            Text(message)
        } actions: {
            Button("Try Again") {
                self.errorMessage = nil
                self.didStart = false
                Task { await self.startIfNeeded() }
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func storeRecoveryView(_ error: StoreOpenError) -> some View {
        NavigationStack {
            List {
                Section {
                    Text(error.localizedDescription)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Database Recovery")
                }

                Section("Before Resetting") {
                    Button("Export Raw Store Files") {
                        self.exportStoreForRecovery()
                    }
                    if let recoveryExportURL {
                        ShareLink(item: recoveryExportURL) {
                            Label("Share Exported Store Files", systemImage: "square.and.arrow.up")
                        }
                    }
                    if let recoveryStatusMessage {
                        Text(recoveryStatusMessage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Button("Reset Database", role: .destructive) {
                        Task { await self.resetStoreAndRetry() }
                    }
                    Text("Reset deletes all local Operome data. Export the raw store files first if you may need external recovery.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Recovery Required")
        }
    }
}
