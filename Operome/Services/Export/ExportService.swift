import Foundation
import PDFKit
import UIKit

enum ExportService {
    static func exportCSV(
        cases: [SurgicalCaseDTO],
        includeLearning: Bool,
        includeOutcomes: Bool
    ) async throws -> URL {
        try await Task.detached(priority: .userInitiated) {
            try exportCSVSync(cases: cases, includeLearning: includeLearning, includeOutcomes: includeOutcomes)
        }.value
    }

    static func exportExcelCompatible(
        cases: [SurgicalCaseDTO],
        includeLearning: Bool,
        includeOutcomes: Bool
    ) async throws -> URL {
        try await Task.detached(priority: .userInitiated) {
            try exportExcelCompatibleSync(cases: cases, includeLearning: includeLearning, includeOutcomes: includeOutcomes)
        }.value
    }

    static func exportPDF(
        cases: [SurgicalCaseDTO],
        residentName: String,
        includeLearning: Bool,
        includeOutcomes: Bool
    ) async throws -> URL {
        try await Task.detached(priority: .userInitiated) {
            try exportPDFSync(
                cases: cases,
                residentName: residentName,
                includeLearning: includeLearning,
                includeOutcomes: includeOutcomes
            )
        }.value
    }

    private static func exportCSVSync(cases: [SurgicalCaseDTO], includeLearning: Bool, includeOutcomes: Bool) throws -> URL {
        var headers = [
            "Date", "Hospital", "OT", "CaseNumber", "UHID", "Initials", "Age", "Sex",
            "Diagnosis", "Procedure", "Urgency", "Specialty", "Role", "Consultant",
            "DurationMinutes", "BloodLossML", "Approach", "Position", "Side", "SpinalLevel"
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
            var cols: [String] = [
                formatter.string(from: item.date),
                csv(item.hospital),
                csv(item.otNumber),
                csv(item.caseNumber),
                csv(item.uhid),
                csv(item.patientInitials),
                "\(item.age)",
                csv(item.sex.rawValue),
                csv(item.diagnosis),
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
                csv(item.spinalLevel)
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

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Operome_Logbook_\(Int(Date().timeIntervalSince1970)).csv")
        try rows.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    private static func exportExcelCompatibleSync(cases: [SurgicalCaseDTO], includeLearning: Bool, includeOutcomes: Bool) throws -> URL {
        // Excel opens CSV; we add a UTF-8 BOM for better compatibility.
        let csvURL = try exportCSVSync(cases: cases, includeLearning: includeLearning, includeOutcomes: includeOutcomes)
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
        includeOutcomes: Bool
    ) throws -> URL {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let data = renderer.pdfData { context in
            var y: CGFloat = 0
            func newPage() {
                context.beginPage()
                y = 40
                drawHeader(residentName: residentName, in: pageRect)
                y = 90
            }

            newPage()

            for (index, item) in cases.enumerated() {
                let blockHeight = estimatedHeight(for: item, includeLearning: includeLearning, includeOutcomes: includeOutcomes)
                if y + blockHeight > pageRect.height - 40 {
                    newPage()
                }
                y = drawCase(item, at: y, width: pageRect.width - 80, index: index + 1, includeLearning: includeLearning, includeOutcomes: includeOutcomes)
                y += 16
            }
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Operome_Logbook_\(Int(Date().timeIntervalSince1970)).pdf")
        try data.write(to: url)
        return url
    }

    private static func csv(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        if escaped.contains(",") || escaped.contains("\n") || escaped.contains("\"") {
            return "\"\(escaped)\""
        }
        return escaped
    }

    private static func drawHeader(residentName: String, in rect: CGRect) {
        let title = "Operome — Operative Logbook"
        let subtitle = "\(residentName.isEmpty ? "Neurosurgery Resident" : residentName)  ·  \(DateFormatting.medium.string(from: .now))"
        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 18, weight: .bold),
            .foregroundColor: UIColor.label
        ]
        let subAttrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 11, weight: .regular),
            .foregroundColor: UIColor.secondaryLabel
        ]
        (title as NSString).draw(at: CGPoint(x: 40, y: 36), withAttributes: titleAttrs)
        (subtitle as NSString).draw(at: CGPoint(x: 40, y: 60), withAttributes: subAttrs)
    }

    private static func estimatedHeight(for item: SurgicalCaseDTO, includeLearning: Bool, includeOutcomes: Bool) -> CGFloat {
        var h: CGFloat = 88
        if includeOutcomes { h += 18 }
        if includeLearning { h += 36 }
        if !item.diagnosis.isEmpty { h += 14 }
        return h
    }

    @discardableResult
    private static func drawCase(
        _ item: SurgicalCaseDTO,
        at y: CGFloat,
        width: CGFloat,
        index: Int,
        includeLearning: Bool,
        includeOutcomes: Bool
    ) -> CGFloat {
        var cursor = y
        let bold: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 12, weight: .semibold)]
        let regular: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 10)]
        let secondary: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 10),
            .foregroundColor: UIColor.secondaryLabel
        ]

        let title = "\(index). \(item.procedureName) — \(item.diagnosis)"
        (title as NSString).draw(in: CGRect(x: 40, y: cursor, width: width, height: 32), withAttributes: bold)
        cursor += 20

        let meta = "\(DateFormatting.medium.string(from: item.date))  ·  \(item.hospital)  ·  \(item.role.rawValue)  ·  \(item.consultantName)  ·  \(DateFormatting.duration(minutes: item.durationMinutes))"
        (meta as NSString).draw(in: CGRect(x: 40, y: cursor, width: width, height: 28), withAttributes: secondary)
        cursor += 18

        let ids = "Case \(item.caseNumber)  ·  UHID \(item.uhid)  ·  \(item.patientInitials)  ·  \(item.specialty.rawValue)  ·  \(item.urgency.rawValue)"
        (ids as NSString).draw(in: CGRect(x: 40, y: cursor, width: width, height: 28), withAttributes: regular)
        cursor += 16

        if includeOutcomes {
            let outcome = "Outcome: \(item.outcome.rawValue)"
            (outcome as NSString).draw(at: CGPoint(x: 40, y: cursor), withAttributes: regular)
            cursor += 14
        }

        if includeLearning, !item.whatILearned.isEmpty {
            let learn = "Learned: \(item.whatILearned)"
            (learn as NSString).draw(in: CGRect(x: 40, y: cursor, width: width, height: 36), withAttributes: secondary)
            cursor += 28
        }

        return cursor
    }
}

enum BackupService {
    static let currentSchemaVersion = 2
    private static let supportedSchemaVersions: ClosedRange<Int> = 1...2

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

        var errorDescription: String? {
            switch self {
            case .unsupportedSchema(let version):
                return "Backup schema version \(version) is not supported."
            case .duplicateCaseIDs:
                return "Backup contains duplicate case IDs."
            case .invalidPayload(let message):
                return message
            }
        }
    }

    static func createLocalBackup(
        cases: [SurgicalCaseDTO],
        consultants: [ConsultantDTO],
        procedures: [ProcedureDTO],
        preferences: ResidentPreferences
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
        let data = try encoder.encode(payload)
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("OperomeBackup_\(Int(Date().timeIntervalSince1970)).json")
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        return url
    }

    static func decodeBackup(from url: URL) async throws -> BackupPayload {
        try await Task.detached(priority: .userInitiated) {
            let data = try Data(contentsOf: url)
            return try decodeBackupData(data)
        }.value
    }

    static func previewBackup(from url: URL) async throws -> BackupPreview {
        let payload = try await decodeBackup(from: url)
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

    private static func decodeBackupData(_ data: Data) throws -> BackupPayload {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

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
