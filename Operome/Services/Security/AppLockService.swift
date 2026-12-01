import Foundation
import LocalAuthentication
import Observation

@Observable
@MainActor
final class AppLockService {
    static let shared = AppLockService()

    private static let enabledKey = "operome.security.appLockEnabled"

    var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: Self.enabledKey)
            if !isEnabled {
                isUnlocked = true
            }
        }
    }

    var isUnlocked: Bool
    var lastError: String?

    private init() {
        let enabled = UserDefaults.standard.bool(forKey: Self.enabledKey)
        self.isEnabled = enabled
        self.isUnlocked = !enabled
    }

    func lockIfNeeded() {
        if isEnabled {
            isUnlocked = false
            lastError = nil
        }
    }

    func unlock() async {
        guard isEnabled else {
            isUnlocked = true
            return
        }

        let context = LAContext()
        var error: NSError?
        let reason = "Unlock Operome to view your surgical logbook."

        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            lastError = error?.localizedDescription ?? "Device authentication is unavailable."
            return
        }

        do {
            let success = try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
            if success {
                isUnlocked = true
                lastError = nil
            }
        } catch {
            lastError = error.localizedDescription
        }
    }
}
