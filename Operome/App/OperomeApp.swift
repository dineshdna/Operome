import SwiftUI
import SwiftData

@main
struct OperomeApp: App {
    @State private var bootstrap = AppBootstrap()

    init() {
        OperomeModelContainer.prepareStore()
    }

    var body: some Scene {
        WindowGroup {
            bootstrap.rootView
                .tint(OperomeTheme.accent)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .task {
                    await bootstrap.startIfNeeded()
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
    private var didStart = false

    @ViewBuilder
    var rootView: some View {
        if let container, let store {
            RootTabView()
                .environment(store)
                .modelContainer(container)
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

            Task {
                SeedData.seedIfNeeded(context: container.mainContext)
                await store.refresh()
            }
        } catch let error as StoreOpenError {
            storeRecoveryError = error
        } catch {
            errorMessage = error.localizedDescription
        }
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
