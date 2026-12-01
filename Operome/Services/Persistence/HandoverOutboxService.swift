import Foundation
import Security

struct HandoverOutboxCase: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var patientId: UUID
    var patientInitials: String
    var uhid: String
    var age: Int
    var sexRaw: String
    var diagnosis: String
    var procedureName: String
    var surgeryDate: Date
    var otNumber: String
    var careUnit: String
    var drains: String
    var intraoperativeFindings: String
    var isOnOTList: Bool
}

struct HandoverSupabaseSession: Codable, Sendable {
    var accessToken: String
    var refreshToken: String
    var userEmail: String
    var expiresAt: Date
}

enum HandoverOutboxError: LocalizedError {
    case missingConfig
    case notSignedIn
    case invalidResponse
    case serverError(String)

    var errorDescription: String? {
        switch self {
        case .missingConfig:
            return "SupabaseConfig.plist is missing or invalid."
        case .notSignedIn:
            return "Sign in with your Handover account in More → Handover Sync."
        case .invalidResponse:
            return "Unexpected response from Handover Supabase."
        case .serverError(let message):
            return message
        }
    }
}

enum HandoverOutboxService {
    private static let importedIDsKey = "operome.handover.importedOutboxIDs"
    private static let dismissedIDsKey = "operome.handover.dismissedOutboxIDs"
    private static let keychainService = "com.operome.app.handover-supabase"
    private static let keychainAccount = "session"

    static var currentSession: HandoverSupabaseSession? {
        loadSession()
    }

    static func signIn(email: String, password: String) async throws -> HandoverSupabaseSession {
        guard let config = loadConfig(),
              let url = URL(string: "\(config.url)/auth/v1/token?grant_type=password") else {
            throw HandoverOutboxError.missingConfig
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(config.anonKey, forHTTPHeaderField: "apikey")
        request.httpBody = try JSONEncoder().encode([
            "email": email.trimmingCharacters(in: .whitespacesAndNewlines),
            "password": password
        ])

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw HandoverOutboxError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            throw HandoverOutboxError.serverError(extractErrorMessage(from: data) ?? "Sign in failed (\(http.statusCode)).")
        }

        let tokenResponse = try JSONDecoder().decode(AuthTokenResponse.self, from: data)
        let session = HandoverSupabaseSession(
            accessToken: tokenResponse.accessToken,
            refreshToken: tokenResponse.refreshToken,
            userEmail: tokenResponse.user?.email ?? email,
            expiresAt: Date().addingTimeInterval(TimeInterval(max(60, tokenResponse.expiresIn - 30)))
        )
        saveSession(session)
        return session
    }

    static func signOut() {
        deleteSession()
    }

    /// Read-only SELECT from `operome_outbox`. Never modifies or deletes Handover data.
    static func fetchPendingCases() async throws -> [HandoverOutboxCase] {
        guard let config = loadConfig() else { throw HandoverOutboxError.missingConfig }
        let session = try await validSession(config: config)

        guard var components = URLComponents(string: "\(config.url)/rest/v1/operome_outbox") else {
            throw HandoverOutboxError.missingConfig
        }
        components.queryItems = [
            URLQueryItem(name: "select", value: "id,payload,created_at,imported_at"),
            URLQueryItem(name: "imported_at", value: "is.null"),
            URLQueryItem(name: "order", value: "created_at.desc")
        ]
        guard let url = components.url else { throw HandoverOutboxError.missingConfig }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(config.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw HandoverOutboxError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            throw HandoverOutboxError.serverError(extractErrorMessage(from: data) ?? "Sync failed (\(http.statusCode)).")
        }

        let decoder = makeISO8601Decoder()
        let rows = try decoder.decode([OutboxRow].self, from: data)
        let handled = loadHandledIDs()

        return rows
            .map(\.payload)
            .filter { !handled.contains($0.id.uuidString) }
    }

    static func markImported(_ id: UUID) {
        addID(id, forKey: importedIDsKey)
        Task.detached {
            await markImportedInSupabase(id)
        }
    }

    static func markImportedInSupabase(_ id: UUID) async {
        guard let config = loadConfig(),
              let session = try? await validSession(config: config),
              var components = URLComponents(string: "\(config.url)/rest/v1/operome_outbox") else {
            return
        }
        components.queryItems = [URLQueryItem(name: "id", value: "eq.\(id.uuidString)")]
        guard let url = components.url else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(config.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        let body = ["imported_at": ISO8601DateFormatter().string(from: .now)]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        _ = try? await URLSession.shared.data(for: request)
        OperomeLogger.shared.info(.sync, "Marked Handover outbox case \(id.uuidString) as imported")
    }

    static func dismiss(_ id: UUID) {
        addID(id, forKey: dismissedIDsKey)
    }

    static func makeDraft(
        from item: HandoverOutboxCase,
        defaultHospital: String,
        procedures: [ProcedureDTO],
        caseNumberSuggestion: String
    ) -> SurgicalCaseDTO {
        var draft = SurgicalCaseDTO.blank(hospital: defaultHospital)
        draft.date = item.surgeryDate
        draft.otNumber = item.otNumber
        draft.caseNumber = caseNumberSuggestion
        draft.uhid = item.uhid
        draft.patientInitials = item.patientInitials
        draft.age = item.age
        draft.sex = PatientSex(rawValue: item.sexRaw) ?? .other
        draft.diagnosis = item.diagnosis
        draft.procedureName = item.procedureName
        draft.drains = item.drains
        draft.notes = item.intraoperativeFindings
        draft.outcome = mappedOutcome(from: item.careUnit)
        if let matched = procedures.first(where: {
            $0.name.caseInsensitiveCompare(item.procedureName) == .orderedSame
        }) {
            draft.specialty = matched.category
        }
        return draft
    }

    private static func mappedOutcome(from careUnit: String) -> OutcomeDestination {
        switch careUnit.lowercased() {
        case "icu": return .icu
        case "ward": return .ward
        default: return .unknown
        }
    }

    // MARK: - Auth Refresh & Config

    private static func validSession(config: SupabaseConfig) async throws -> HandoverSupabaseSession {
        guard let session = loadSession() else { throw HandoverOutboxError.notSignedIn }
        if session.expiresAt > Date() {
            return session
        }
        guard let url = URL(string: "\(config.url)/auth/v1/token?grant_type=refresh_token") else {
            throw HandoverOutboxError.missingConfig
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(config.anonKey, forHTTPHeaderField: "apikey")
        request.httpBody = try JSONEncoder().encode(["refresh_token": session.refreshToken])

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            deleteSession()
            throw HandoverOutboxError.notSignedIn
        }

        let tokenResponse = try JSONDecoder().decode(AuthTokenResponse.self, from: data)
        let refreshed = HandoverSupabaseSession(
            accessToken: tokenResponse.accessToken,
            refreshToken: tokenResponse.refreshToken,
            userEmail: tokenResponse.user?.email ?? session.userEmail,
            expiresAt: Date().addingTimeInterval(TimeInterval(max(60, tokenResponse.expiresIn - 30)))
        )
        saveSession(refreshed)
        return refreshed
    }

    private static func loadConfig() -> SupabaseConfig? {
        guard
            let url = Bundle.main.url(forResource: "SupabaseConfig", withExtension: "plist"),
            let data = try? Data(contentsOf: url),
            let dict = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
            let rawURL = dict["SUPABASE_URL"] as? String,
            let anonKey = dict["SUPABASE_ANON_KEY"] as? String,
            !rawURL.isEmpty,
            !rawURL.contains("YOUR_PROJECT_REF"),
            !anonKey.isEmpty,
            !anonKey.contains("YOUR_SUPABASE_ANON_KEY")
        else {
            return nil
        }
        let cleanURL = rawURL.hasSuffix("/") ? String(rawURL.dropLast()) : rawURL
        return SupabaseConfig(url: cleanURL, anonKey: anonKey)
    }

    private static func makeISO8601Decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let str = try container.decode(String.self)
            let f1 = ISO8601DateFormatter()
            f1.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let d = f1.date(from: str) { return d }
            let f2 = ISO8601DateFormatter()
            f2.formatOptions = [.withInternetDateTime]
            if let d = f2.date(from: str) { return d }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid ISO8601 date: \(str)")
        }
        return decoder
    }

    private static func extractErrorMessage(from data: Data) -> String? {
        guard let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return (dict["error_description"] as? String)
            ?? (dict["msg"] as? String)
            ?? (dict["message"] as? String)
    }

    // MARK: - Keychain & Handled IDs

    private static func saveSession(_ session: HandoverSupabaseSession) {
        guard let data = try? JSONEncoder().encode(session) else { return }
        deleteSession()
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecValueData as String: data
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    private static func loadSession() -> HandoverSupabaseSession? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data
        else {
            return nil
        }
        return try? JSONDecoder().decode(HandoverSupabaseSession.self, from: data)
    }

    private static func deleteSession() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
        SecItemDelete(query as CFDictionary)
    }

    private static func loadHandledIDs() -> Set<String> {
        let imported = UserDefaults.standard.stringArray(forKey: importedIDsKey) ?? []
        let dismissed = UserDefaults.standard.stringArray(forKey: dismissedIDsKey) ?? []
        return Set(imported).union(dismissed)
    }

    private static func addID(_ id: UUID, forKey key: String) {
        var current = Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
        current.insert(id.uuidString)
        UserDefaults.standard.set(Array(current), forKey: key)
    }
}

private struct SupabaseConfig {
    let url: String
    let anonKey: String
}

private struct AuthTokenResponse: Decodable {
    let accessToken: String
    let refreshToken: String
    let expiresIn: Int
    let user: AuthUser?

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case user
    }
}

private struct AuthUser: Decodable {
    let email: String?
}

private struct OutboxRow: Decodable {
    let id: UUID
    let payload: HandoverOutboxCase
}
