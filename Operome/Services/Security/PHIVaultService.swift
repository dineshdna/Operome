import CryptoKit
import Foundation
import Security

struct PHIRecord: Codable, Sendable {
    var uhid: String
    var patientInitials: String
}

enum PHIVaultService {
    private static let enabledKey = "operome.security.phiVaultEnabled"
    private static let fileName = "OperomePHIVault.bin"
    private static let keychainService = "com.operome.app.phi-vault"
    private static let keychainAccount = "aes-key"
    static let redactedMarker = "[VAULT]"

    static var isEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: enabledKey) }
        set { UserDefaults.standard.set(newValue, forKey: enabledKey) }
    }

    static func store(uhid: String, initials: String, for caseID: UUID) {
        var vault = loadVault()
        if uhid.isEmpty && initials.isEmpty {
            vault.removeValue(forKey: caseID.uuidString)
        } else {
            vault[caseID.uuidString] = PHIRecord(uhid: uhid, patientInitials: initials)
        }
        saveVault(vault)
    }

    static func retrieve(for caseID: UUID) -> PHIRecord? {
        loadVault()[caseID.uuidString]
    }

    static func remove(for caseID: UUID) {
        var vault = loadVault()
        vault.removeValue(forKey: caseID.uuidString)
        saveVault(vault)
    }

    static func clearAll() {
        try? FileManager.default.removeItem(at: fileURL)
    }

    private static func loadVault() -> [String: PHIRecord] {
        guard let data = try? Data(contentsOf: fileURL),
              let key = loadOrCreateKey() else {
            return [:]
        }
        do {
            let box = try AES.GCM.SealedBox(combined: data)
            let decrypted = try AES.GCM.open(box, using: key)
            return (try? JSONDecoder().decode([String: PHIRecord].self, from: decrypted)) ?? [:]
        } catch {
            OperomeLogger.shared.error(.security, "Failed to open PHI vault: \(error.localizedDescription)")
            return [:]
        }
    }

    private static func saveVault(_ vault: [String: PHIRecord]) {
        guard let key = loadOrCreateKey(),
              let raw = try? JSONEncoder().encode(vault),
              let sealed = try? AES.GCM.seal(raw, using: key),
              let combined = sealed.combined else {
            return
        }
        try? combined.write(to: fileURL, options: [.atomic, .completeFileProtection])
    }

    private static func loadOrCreateKey() -> SymmetricKey? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        if SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
           let data = result as? Data {
            return SymmetricKey(data: data)
        }

        let newKey = SymmetricKey(size: .bits256)
        let keyData = newKey.withUnsafeBytes { Data($0) }
        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecValueData as String: keyData
        ]
        SecItemAdd(addQuery as CFDictionary, nil)
        return newKey
    }

    private static var fileURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(fileName)
    }
}
