import Foundation
import CryptoKit
import PDFKit
import UIKit

enum ExportService {
    static func exportCSV(
        cases: [SurgicalCaseDTO],
        includeLearning: Bool,
        includeOutcomes: Bool,
        redactPatientIDs: Bool = false,
        preset: ExportViewModel.AccreditationPreset = .standard
    ) async throws -> URL {
        try await Task.detached(priority: .userInitiated) {
            try exportCSVSync(
                cases: cases,
                includeLearning: includeLearning,
                includeOutcomes: includeOutcomes,
                redactPatientIDs: redactPatientIDs,
                preset: preset
            )
        }.value
    }

    static func exportExcelCompatible(
        cases: [SurgicalCaseDTO],
        includeLearning: Bool,
        includeOutcomes: Bool,
        redactPatientIDs: Bool = false,
        preset: ExportViewModel.AccreditationPreset = .standard
    ) async throws -> URL {
        try await Task.detached(priority: .userInitiated) {
            try exportExcelCompatibleSync(
                cases: cases,
                includeLearning: includeLearning,
                includeOutcomes: includeOutcomes,
                redactPatientIDs: redactPatientIDs,
                preset: preset
            )
        }.value
    }

    static func exportPDF(
        cases: [SurgicalCaseDTO],
        residentName: String,
        includeLearning: Bool,
        includeOutcomes: Bool,
        redactPatientIDs: Bool = false,
        preset: ExportViewModel.AccreditationPreset = .standard
    ) async throws -> URL {
        try await Task.detached(priority: .userInitiated) {
            try exportPDFSync(
                cases: cases,
                residentName: residentName,
                includeLearning: includeLearning,
                includeOutcomes: includeOutcomes,
                redactPatientIDs: redactPatientIDs,
                preset: preset
            )
        }.value
    }

    static func exportPortfolioPDF(
        cases: [SurgicalCaseDTO],
        metrics: DashboardMetrics,
        consultants: [NamedCount],
        residentName: String
    ) async throws -> URL {
        try await Task.detached(priority: .userInitiated) {
            try exportPortfolioPDFSync(
                cases: cases,
                metrics: metrics,
                consultants: consultants,
                residentName: residentName
            )
        }.value
    }

    private static func exportCSVSync(
        cases: [SurgicalCaseDTO],
        includeLearning: Bool,
        includeOutcomes: Bool,
        redactPatientIDs: Bool,
        preset: ExportViewModel.AccreditationPreset
    ) throws -> URL {
        var headers = [
            "Date", "Hospital", "OT", "CaseNumber", "UHID", "Initials", "Age", "Sex",
            "Diagnosis", "ICD10", "Procedure", "Urgency", "Specialty", "Role", "Consultant",
            "DurationMinutes", "BloodLossML", "Approach", "Position", "Side", "SpinalLevel", "Grading"
        ]
        if includeOutcomes {
            headers += ["Outcome", "Complications", "CSFLeak", "SSI", "NeuroDeficit", "Death", "ReturnToOT"]
        }
        if includeLearning {
            headers += ["WhatILearned", "TechnicalPearls", "MistakesToAvoid"]
        }

        var rows: [String] = [headers.joined(separator: ",")]
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate, .withDashSeparatorInDate]

        for item in cases {
            let uhidValue = redactPatientIDs ? "[REDACTED]" : item.uhid
            let initialsValue = redactPatientIDs ? "[REDACTED]" : item.patientInitials
            var cols: [String] = [
                formatter.string(from: item.date),
                csv(item.hospital),
                csv(item.otNumber),
                csv(item.caseNumber),
                csv(uhidValue),
                csv(initialsValue),
                "\(item.age)",
                csv(item.sex.rawValue),
                csv(item.diagnosis),
                csv(item.icd10Code),
                csv(item.procedureName),
                csv(item.urgency.rawValue),
                csv(item.specialty.rawValue),
                csv(item.role.rawValue),
                csv(item.consultantName),
                "\(item.durationMinutes)",
                "\(item.bloodLossML)",
                csv(item.approach),
                csv(item.position),
                csv(item.side.rawValue),
                csv(item.spinalLevel),
                csv(item.gradingSummary)
            ]
            if includeOutcomes {
                cols += [
                    csv(item.outcome.rawValue),
                    csv(item.resolvedComplications.map(\.rawValue).joined(separator: "; ")),
                    item.hadCSFLeak ? "Yes" : "No",
                    item.hadSSI ? "Yes" : "No",
                    item.hadNeuroDeficit ? "Yes" : "No",
                    item.death ? "Yes" : "No",
                    item.returnToOT ? "Yes" : "No"
                ]
            }
            if includeLearning {
                cols += [csv(item.whatILearned), csv(item.technicalPearls), csv(item.mistakesToAvoid)]
            }
            rows.append(cols.joined(separator: ","))
        }

        let prefix = preset == .standard ? "Operome_Logbook" : "Operome_\(preset.rawValue.replacingOccurrences(of: " ", with: "_").replacingOccurrences(of: "/", with: "_"))"
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(prefix)_\(Int(Date().timeIntervalSince1970)).csv")
        try rows.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    private static func exportExcelCompatibleSync(
        cases: [SurgicalCaseDTO],
        includeLearning: Bool,
        includeOutcomes: Bool,
        redactPatientIDs: Bool,
        preset: ExportViewModel.AccreditationPreset
    ) throws -> URL {
        // Excel opens CSV; we add a UTF-8 BOM for better compatibility.
        let csvURL = try exportCSVSync(
            cases: cases,
            includeLearning: includeLearning,
            includeOutcomes: includeOutcomes,
            redactPatientIDs: redactPatientIDs,
            preset: preset
        )
        var data = Data([0xEF, 0xBB, 0xBF])
        data.append(try Data(contentsOf: csvURL))
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Operome_Logbook_\(Int(Date().timeIntervalSince1970)).xlsx.csv")
        try data.write(to: url)
        return url
    }

    private static func exportPDFSync(
        cases: [SurgicalCaseDTO],
        residentName: String,
        includeLearning: Bool,
        includeOutcomes: Bool,
        redactPatientIDs: Bool,
        preset: ExportViewModel.AccreditationPreset
    ) throws -> URL {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)
        let contentWidth = pageRect.width - 80
        let bottomLimit = pageRect.height - 52
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let headerTitle = preset == .standard ? "Operome — Operative Logbook" : "Operome — \(preset.rawValue)"

        let data = renderer.pdfData { context in
            var pageNumber = 0
            var y: CGFloat = 0

            func newPage() {
                pageNumber += 1
                context.beginPage()
                drawHeader(title: headerTitle, residentName: residentName, in: pageRect)
                drawFooter(pageNumber: pageNumber, in: pageRect)
                y = 86
            }

            newPage()

            for (index, item) in cases.enumerated() {
                let block = buildCaseAttributedLines(
                    item,
                    index: index + 1,
                    width: contentWidth,
                    includeLearning: includeLearning,
                    includeOutcomes: includeOutcomes,
                    redactPatientIDs: redactPatientIDs
                )
                let neededHeight = block.reduce(0) { $0 + $1.height + $1.spacingAfter } + 14

                if y + neededHeight > bottomLimit {
                    newPage()
                }

                for line in block {
                    line.text.draw(
                        with: CGRect(x: 40, y: y, width: contentWidth, height: line.height),
                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                        context: nil
                    )
                    y += line.height + line.spacingAfter
                }

                // Subtle separator
                let path = UIBezierPath()
                path.move(to: CGPoint(x: 40, y: y + 4))
                path.addLine(to: CGPoint(x: pageRect.width - 40, y: y + 4))
                UIColor.separator.setStroke()
                path.lineWidth = 0.5
                path.stroke()
                y += 14
            }
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Operome_Logbook_\(Int(Date().timeIntervalSince1970)).pdf")
        try data.write(to: url)
        return url
    }

    private static func exportPortfolioPDFSync(
        cases: [SurgicalCaseDTO],
        metrics: DashboardMetrics,
        consultants: [NamedCount],
        residentName: String
    ) throws -> URL {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)
        let contentWidth = pageRect.width - 80
        let bottomLimit = pageRect.height - 52
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        let procedureCounts = Dictionary(grouping: cases, by: \.procedureName)
            .map { NamedCount(name: $0.key, count: $0.value.count) }
            .filter { !$0.name.isEmpty }
            .sorted { $0.count > $1.count }

        let data = renderer.pdfData { context in
            var pageNumber = 0
            var y: CGFloat = 0

            func newPage() {
                pageNumber += 1
                context.beginPage()
                drawHeader(title: "Operome — Surgical Portfolio", residentName: residentName, in: pageRect)
                drawFooter(pageNumber: pageNumber, in: pageRect)
                y = 86
            }

            func drawText(_ text: String, font: UIFont, color: UIColor = .label, spacing: CGFloat = 6) {
                let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
                let attr = NSAttributedString(string: text, attributes: attrs)
                let height = ceil(attr.boundingRect(
                    with: CGSize(width: contentWidth, height: .greatestFiniteMagnitude),
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    context: nil
                ).height)
                if y + height > bottomLimit { newPage() }
                attr.draw(with: CGRect(x: 40, y: y, width: contentWidth, height: height), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
                y += height + spacing
            }

            newPage()

            drawText("ACGME-Style Role Summary", font: .systemFont(ofSize: 14, weight: .bold), spacing: 8)
            drawText("Total Cases: \(metrics.totalCases)   ·   Operative Hours: \(DateFormatting.hours(metrics.totalOperativeHours))", font: .systemFont(ofSize: 11))
            drawText("Observer / Scrubbed: \(metrics.scrubbedCases)   ·   Assistant: \(metrics.assistedCases)   ·   Primary / Independent: \(metrics.independentCases)", font: .systemFont(ofSize: 11), color: .secondaryLabel, spacing: 16)

            drawText("Top Procedures", font: .systemFont(ofSize: 14, weight: .bold), spacing: 8)
            for item in procedureCounts.prefix(25) {
                drawText("• \(item.name) — \(item.count)", font: .systemFont(ofSize: 10.5), spacing: 4)
            }

            y += 12
            drawText("Consultant Verification", font: .systemFont(ofSize: 14, weight: .bold), spacing: 10)
            for consultant in consultants.prefix(8) {
                if y + 54 > bottomLimit { newPage() }
                drawText("\(consultant.name) (\(consultant.count) cases)", font: .systemFont(ofSize: 11, weight: .semibold), spacing: 18)
                let line = UIBezierPath()
                line.move(to: CGPoint(x: 40, y: y))
                line.addLine(to: CGPoint(x: 280, y: y))
                UIColor.secondaryLabel.setStroke()
                line.lineWidth = 0.75
                line.stroke()
                y += 4
                drawText("Signature & Date", font: .systemFont(ofSize: 9), color: .secondaryLabel, spacing: 12)
            }
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Operome_Portfolio_\(Int(Date().timeIntervalSince1970)).pdf")
        try data.write(to: url)
        return url
    }

    private static func csv(_ value: String) -> String {
        // Neutralize spreadsheet formula injection (=, +, -, @, tab, CR)
        var safe = value
        if let first = safe.first, ["=", "+", "-", "@", "\t", "\r"].contains(first) {
            safe = "'" + safe
        }
        let escaped = safe.replacingOccurrences(of: "\"", with: "\"\"")
        if escaped.contains(",") || escaped.contains("\n") || escaped.contains("\"") {
            return "\"\(escaped)\""
        }
        return escaped
    }

    private static func drawHeader(title: String, residentName: String, in rect: CGRect) {
        let subtitle = "\(residentName.isEmpty ? "Neurosurgery Resident" : residentName)  ·  \(DateFormatting.medium.string(from: .now))"
        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 18, weight: .bold),
            .foregroundColor: UIColor.label
        ]
        let subAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 11, weight: .regular),
            .foregroundColor: UIColor.secondaryLabel
        ]
        (title as NSString).draw(at: CGPoint(x: 40, y: 34), withAttributes: titleAttrs)
        (subtitle as NSString).draw(at: CGPoint(x: 40, y: 58), withAttributes: subAttrs)
    }

    private static func drawFooter(pageNumber: Int, in rect: CGRect) {
        let footer = "Page \(pageNumber)"
        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 9, weight: .regular),
            .foregroundColor: UIColor.secondaryLabel
        ]
        (footer as NSString).draw(at: CGPoint(x: rect.width - 80, y: rect.height - 32), withAttributes: attrs)
    }

    private struct MeasuredLine {
        let text: NSAttributedString
        let height: CGFloat
        let spacingAfter: CGFloat
    }

    private static func buildCaseAttributedLines(
        _ item: SurgicalCaseDTO,
        index: Int,
        width: CGFloat,
        includeLearning: Bool,
        includeOutcomes: Bool,
        redactPatientIDs: Bool
    ) -> [MeasuredLine] {
        var lines: [MeasuredLine] = []

        func append(_ string: String, font: UIFont, color: UIColor = .label, spacing: CGFloat = 3) {
            let attr = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color])
            let rect = attr.boundingRect(
                with: CGSize(width: width, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                context: nil
            )
            lines.append(MeasuredLine(text: attr, height: ceil(rect.height), spacingAfter: spacing))
        }

        append("\(index). \(item.procedureName) — \(item.diagnosis)", font: .systemFont(ofSize: 11.5, weight: .semibold), spacing: 3)

        let meta = "\(DateFormatting.medium.string(from: item.date))  ·  \(item.hospital)  ·  \(item.role.rawValue)  ·  \(item.consultantName)  ·  \(DateFormatting.duration(minutes: item.durationMinutes))"
        append(meta, font: .systemFont(ofSize: 9.5), color: .secondaryLabel, spacing: 3)

        let idText = redactPatientIDs
            ? "Case \(item.caseNumber)  ·  \(item.specialty.rawValue)  ·  \(item.urgency.rawValue)"
            : "Case \(item.caseNumber)  ·  UHID \(item.uhid)  ·  \(item.patientInitials)  ·  \(item.specialty.rawValue)  ·  \(item.urgency.rawValue)"
        append(idText, font: .systemFont(ofSize: 9.5), spacing: 3)

        if includeOutcomes {
            let comps = item.resolvedComplications.map(\.rawValue).joined(separator: ", ")
            let outcomeText = comps.isEmpty ? "Outcome: \(item.outcome.rawValue)" : "Outcome: \(item.outcome.rawValue)  ·  Complications: \(comps)"
            append(outcomeText, font: .systemFont(ofSize: 9.5), spacing: 3)
        }

        if includeLearning, !item.whatILearned.isEmpty {
            append("Learned: \(item.whatILearned)", font: .systemFont(ofSize: 9.5), color: .secondaryLabel, spacing: 3)
        }
        if includeLearning, !item.technicalPearls.isEmpty {
            append("Pearls: \(item.technicalPearls)", font: .systemFont(ofSize: 9.5), color: .secondaryLabel, spacing: 3)
        }

        return lines
    }
}

enum BackupService {
    static let currentSchemaVersion = 2
    private static let supportedSchemaVersions: ClosedRange<Int> = 1...2
    private static let lastBackupDateKey = "operome.backup.lastDate"

    static var lastBackupDate: Date? {
        UserDefaults.standard.object(forKey: lastBackupDateKey) as? Date
    }

    static func recordBackupDate(_ date: Date = .now) {
        UserDefaults.standard.set(date, forKey: lastBackupDateKey)
    }

    struct BackupPayload: Codable, Sendable {
        var schemaVersion: Int
        var exportedAt: Date
        var cases: [SurgicalCaseDTO]
        var consultants: [ConsultantDTO]
        var procedures: [ProcedureDTO]
        var preferences: ResidentPreferences?
    }

    private struct LegacyBackupPayload: Codable {
        var exportedAt: Date
        var cases: [SurgicalCaseDTO]
        var consultants: [ConsultantDTO]
        var procedures: [ProcedureDTO]
    }

    enum BackupError: LocalizedError {
        case unsupportedSchema(Int)
        case duplicateCaseIDs
        case invalidPayload(String)
        case passphraseRequired
        case decryptionFailed

        var errorDescription: String? {
            switch self {
            case .unsupportedSchema(let version):
                return "Backup schema version \(version) is not supported."
            case .duplicateCaseIDs:
                return "Backup contains duplicate case IDs."
            case .invalidPayload(let message):
                return message
            case .passphraseRequired:
                return "This backup is encrypted. Enter the backup passphrase to restore."
            case .decryptionFailed:
                return "Could not decrypt backup. Check your passphrase and try again."
            }
        }
    }

    private struct EncryptedBackupEnvelope: Codable {
        var format: String
        var version: Int
        var sealedBase64: String
    }

    static func createLocalBackup(
        cases: [SurgicalCaseDTO],
        consultants: [ConsultantDTO],
        procedures: [ProcedureDTO],
        preferences: ResidentPreferences,
        passphrase: String? = nil
    ) throws -> URL {
        let payload = BackupPayload(
            schemaVersion: currentSchemaVersion,
            exportedAt: .now,
            cases: cases,
            consultants: consultants,
            procedures: procedures,
            preferences: preferences
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let rawData = try encoder.encode(payload)

        let trimmedPass = passphrase?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let outputData: Data
        let filename: String
        if !trimmedPass.isEmpty {
            let key = deriveKey(from: trimmedPass)
            let sealed = try AES.GCM.seal(rawData, using: key)
            guard let combined = sealed.combined else { throw BackupError.invalidPayload("Encryption failed.") }
            let envelope = EncryptedBackupEnvelope(
                format: "operome-encrypted-backup",
                version: 1,
                sealedBase64: combined.base64EncodedString()
            )
            outputData = try encoder.encode(envelope)
            filename = "OperomeEncryptedBackup_\(Int(Date().timeIntervalSince1970)).json"
        } else {
            outputData = rawData
            filename = "OperomeBackup_\(Int(Date().timeIntervalSince1970)).json"
        }

        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(filename)
        try outputData.write(to: url, options: [.atomic, .completeFileProtection])
        recordBackupDate()
        return url
    }

    static func decodeBackup(from url: URL, passphrase: String? = nil) async throws -> BackupPayload {
        try await Task.detached(priority: .userInitiated) {
            let data = try Data(contentsOf: url)
            return try decodeBackupData(data, passphrase: passphrase)
        }.value
    }

    static func previewBackup(from url: URL, passphrase: String? = nil) async throws -> BackupPreview {
        let payload = try await decodeBackup(from: url, passphrase: passphrase)
        try validate(payload)
        return BackupPreview(
            schemaVersion: payload.schemaVersion,
            exportedAt: payload.exportedAt,
            caseCount: payload.cases.count,
            consultantCount: payload.consultants.count,
            procedureCount: payload.procedures.count,
            includesPreferences: payload.preferences != nil,
            validationMessage: nil
        )
    }

    private static func deriveKey(from passphrase: String) -> SymmetricKey {
        let digest = SHA256.hash(data: Data(passphrase.utf8))
        return SymmetricKey(data: digest)
    }

    static func validate(_ payload: BackupPayload) throws {
        guard supportedSchemaVersions.contains(payload.schemaVersion) else {
            throw BackupError.unsupportedSchema(payload.schemaVersion)
        }
        let ids = payload.cases.map(\.id)
        guard Set(ids).count == ids.count else {
            throw BackupError.duplicateCaseIDs
        }
        guard !payload.cases.isEmpty || !payload.consultants.isEmpty || !payload.procedures.isEmpty else {
            throw BackupError.invalidPayload("Backup does not contain any restorable records.")
        }
    }

    private static func decodeBackupData(_ data: Data, passphrase: String?) throws -> BackupPayload {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        if let envelope = try? decoder.decode(EncryptedBackupEnvelope.self, from: data),
           envelope.format == "operome-encrypted-backup" {
            let trimmedPass = passphrase?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !trimmedPass.isEmpty else { throw BackupError.passphraseRequired }
            guard let combined = Data(base64Encoded: envelope.sealedBase64) else {
                throw BackupError.decryptionFailed
            }
            do {
                let box = try AES.GCM.SealedBox(combined: combined)
                let decrypted = try AES.GCM.open(box, using: deriveKey(from: trimmedPass))
                return try decodeBackupData(decrypted, passphrase: nil)
            } catch {
                throw BackupError.decryptionFailed
            }
        }

        if let payload = try? decoder.decode(BackupPayload.self, from: data) {
            return payload
        }

        let legacy = try decoder.decode(LegacyBackupPayload.self, from: data)
        return BackupPayload(
            schemaVersion: 1,
            exportedAt: legacy.exportedAt,
            cases: legacy.cases,
            consultants: legacy.consultants,
            procedures: legacy.procedures,
            preferences: nil
        )
    }
}
