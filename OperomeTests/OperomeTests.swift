import Foundation
import Testing
@testable import Operome

@Suite("Operome Core Tests")
struct OperomeTests {
    @Test("AnalyticsEngine computes dashboard totals accurately")
    func analyticsDashboardCounts() {
        var c1 = SurgicalCaseDTO.blank(hospital: "Neuro Centre")
        c1.procedureName = "Craniotomy"
        c1.diagnosis = "Glioblastoma"
        c1.specialty = .neuroOncology
        c1.role = .independent
        c1.durationMinutes = 180

        var c2 = SurgicalCaseDTO.blank(hospital: "Neuro Centre")
        c2.procedureName = "ACDF"
        c2.diagnosis = "Cervical Myelopathy"
        c2.specialty = .spine
        c2.role = .scrubbed
        c2.durationMinutes = 120

        let metrics = AnalyticsEngine.dashboard(from: [c1, c2])
        #expect(metrics.totalCases == 2)
        #expect(metrics.independentCases == 1)
        #expect(metrics.scrubbedCases == 1)
        #expect(metrics.spineCases == 1)
        #expect(metrics.tumorCases == 1)
        #expect(metrics.totalOperativeHours == 5.0)
    }

    @Test("CaseSearchFilter matches ICD-10, equipment, and text queries")
    func searchFilterMatches() {
        var c1 = SurgicalCaseDTO.blank()
        c1.procedureName = "Aneurysm Clipping"
        c1.diagnosis = "ACom Aneurysm"
        c1.microscopeUsed = true
        c1.isStarred = true

        var query = CaseSearchQuery()
        query.starredOnly = true
        query.equipment = .microscope
        query.text = "ACom"

        #expect(CaseSearchFilter.matches(c1, query: query))

        query.equipment = .robot
        #expect(!CaseSearchFilter.matches(c1, query: query))
    }

    @Test("CaseMetrics detects pending pathology and 30-day follow-up")
    func pendingPathologyAndFollowUp() {
        var tumor = SurgicalCaseDTO.blank()
        tumor.specialty = .neuroOncology
        tumor.finalPathology = ""
        tumor.date = Calendar.current.date(byAdding: .day, value: -45, to: .now) ?? .now
        tumor.hasFollowUp = false

        #expect(CaseMetrics.isPendingPathology(tumor))
        #expect(CaseMetrics.isPendingFollowUp(tumor))

        tumor.finalPathology = "Glioblastoma, WHO Grade 4"
        tumor.hasFollowUp = true
        #expect(!CaseMetrics.isPendingPathology(tumor))
        #expect(!CaseMetrics.isPendingFollowUp(tumor))
    }

    @Test("CaseConflictResolver preserves non-empty fields across revisions")
    func conflictResolutionMerge() {
        var local = SurgicalCaseDTO.blank()
        local.procedureName = "Tumor Excision"
        local.revision = 2
        local.whatILearned = "Preserve Sylvian vein"

        var remote = local
        remote.revision = 3
        remote.finalPathology = "Meningioma WHO Grade I"
        remote.whatILearned = ""

        let merged = CaseConflictResolver.merge(local: local, remote: remote)
        #expect(merged.finalPathology == "Meningioma WHO Grade I")
        #expect(merged.whatILearned == "Preserve Sylvian vein")
        #expect(merged.revision == 4)
    }

    @Test("ICD-10 Neurosurgery Catalog searches by code and diagnosis")
    func icd10Search() {
        let gbm = ICD10NeurosurgeryCatalog.search("C71.9")
        #expect(!gbm.isEmpty)
        let hydro = ICD10NeurosurgeryCatalog.search("hydrocephalus")
        #expect(hydro.count >= 2)
    }

    @Test("BackupService encrypts and decrypts payload with passphrase")
    func encryptedBackupRoundTrip() async throws {
        var c1 = SurgicalCaseDTO.blank()
        c1.procedureName = "VP Shunt"
        c1.diagnosis = "Hydrocephalus"

        let url = try BackupService.createLocalBackup(
            cases: [c1],
            consultants: [],
            procedures: [],
            preferences: .init(),
            passphrase: "operome-test-passphrase"
        )
        defer { try? FileManager.default.removeItem(at: url) }

        let preview = try await BackupService.previewBackup(from: url, passphrase: "operome-test-passphrase")
        #expect(preview.caseCount == 1)
    }
}
