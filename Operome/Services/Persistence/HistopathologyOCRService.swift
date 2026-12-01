import Foundation
import UIKit
import Vision

enum HistopathologyOCRService {
    /// Extracts text from an in-memory image using Vision OCR, parses pathology with Foundation Models
    /// (with deterministic fallback), and discards the image immediately without persisting it to disk.
    static func extractPathology(fromImageData data: Data) async throws -> (extraction: OperomePathologyExtraction, recognizedText: String) {
        let recognizedText = try await recognizeText(from: data)
        let cleaned = recognizedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            throw OperomeAIError.unavailable("No readable text found in the histopathology photo.")
        }

        let availability = await OperomeAIAnalyzer.shared.availability()
        if availability.isAvailable {
            let extracted = try await OperomeAIAnalyzer.shared.extractPathology(from: cleaned)
            OperomeLogger.shared.info(.ai, "Extracted histopathology from photo via FoundationModels")
            return (extracted, cleaned)
        } else {
            let fallback = fallbackExtract(from: cleaned)
            OperomeLogger.shared.info(.ai, "Extracted histopathology from photo via OCR heuristic fallback")
            return (fallback, cleaned)
        }
    }

    private static func recognizeText(from data: Data) async throws -> String {
        guard let image = UIImage(data: data), let cgImage = image.cgImage else {
            throw OperomeAIError.unavailable("Could not decode the selected image.")
        }

        return try await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try handler.perform([request])

            let observations = request.results ?? []
            return observations
                .compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: "\n")
        }.value
    }

    private static func fallbackExtract(from text: String) -> OperomePathologyExtraction {
        let lower = text.lowercased()
        var grade: WHOGrade?
        if lower.contains("grade iv") || lower.contains("grade 4") || lower.contains("who 4") {
            grade = .grade4
        } else if lower.contains("grade iii") || lower.contains("grade 3") || lower.contains("who 3") {
            grade = .grade3
        } else if lower.contains("grade ii") || lower.contains("grade 2") || lower.contains("who 2") {
            grade = .grade2
        } else if lower.contains("grade i") || lower.contains("grade 1") || lower.contains("who 1") {
            grade = .grade1
        }

        let knownMarkers = ["IDH1", "IDH-1", "IDH-wildtype", "IDH mutant", "MGMT", "1p/19q", "ATRX", "TERT", "BRAF", "H3K27M", "Ki-67", "Ki67"]
        let foundMarkers = knownMarkers.filter { lower.contains($0.lowercased()) }

        let lines = text.split(separator: "\n").map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
        let diagnosisLine = lines.first(where: { line in
            let l = line.lowercased()
            return l.contains("glioblastoma") || l.contains("meningioma") || l.contains("astrocytoma")
                || l.contains("oligodendroglioma") || l.contains("schwannoma") || l.contains("adenoma")
                || l.contains("ependymoma") || l.contains("medulloblastoma") || l.contains("metastatic")
                || l.contains("diagnosis")
        }) ?? lines.first ?? ""

        return OperomePathologyExtraction(
            finalPathology: diagnosisLine,
            whoGrade: grade,
            molecularDiagnosis: foundMarkers.joined(separator: ", ")
        )
    }
}
