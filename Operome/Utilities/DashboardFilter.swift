import Foundation

enum DashboardFilter: Hashable, Identifiable {
    case all
    case thisMonth
    case thisYear
    case cranial
    case spine
    case pediatric
    case vascular
    case trauma
    case functional
    case tumor
    case scrubbed
    case assisted
    case independent
    case observer
    case consultant(String)
    case specialty(Specialty)
    case role(SurgicalRole)
    case month(Date)
    case year(Int)
    case pendingPathology
    case pendingFollowUp
    case starred
    case complications
    case outcome(OutcomeDestination)

    var id: String {
        switch self {
        case .all: return "all"
        case .thisMonth: return "this-month"
        case .thisYear: return "this-year"
        case .cranial: return "cranial"
        case .spine: return "spine"
        case .pediatric: return "pediatric"
        case .vascular: return "vascular"
        case .trauma: return "trauma"
        case .functional: return "functional"
        case .tumor: return "tumor"
        case .scrubbed: return "scrubbed"
        case .assisted: return "assisted"
        case .independent: return "independent"
        case .observer: return "observer"
        case .consultant(let name): return "consultant-\(name)"
        case .specialty(let specialty): return "specialty-\(specialty.rawValue)"
        case .role(let role): return "role-\(role.rawValue)"
        case .month(let date): return "month-\(date.timeIntervalSince1970)"
        case .year(let year): return "year-\(year)"
        case .pendingPathology: return "pending-pathology"
        case .pendingFollowUp: return "pending-followup"
        case .starred: return "starred"
        case .complications: return "complications"
        case .outcome(let outcome): return "outcome-\(outcome.rawValue)"
        }
    }

    var title: String {
        switch self {
        case .all: return "All Cases"
        case .thisMonth: return "This Month"
        case .thisYear: return "This Year"
        case .cranial: return "Cranial"
        case .spine: return "Spine"
        case .pediatric: return "Pediatric"
        case .vascular: return "Vascular"
        case .trauma: return "Trauma"
        case .functional: return "Functional"
        case .tumor: return "Tumor"
        case .scrubbed: return "Scrubbed"
        case .assisted: return "Assisted"
        case .independent: return "Independent / Primary"
        case .observer: return "Observer"
        case .consultant(let name): return name
        case .specialty(let specialty): return specialty.rawValue
        case .role(let role): return role.rawValue
        case .month(let date):
            return DateFormatting.monthYear.string(from: date)
        case .year(let year): return "\(year)"
        case .pendingPathology: return "Pending Pathology"
        case .pendingFollowUp: return "Due for Follow-Up"
        case .starred: return "Starred Cases"
        case .complications: return "Complications"
        case .outcome(let outcome): return outcome.rawValue
        }
    }

    var subtitle: String? {
        switch self {
        case .all: return "Complete operative log"
        case .thisMonth, .thisYear, .month, .year: return "Filtered by date"
        case .cranial, .spine, .pediatric, .vascular, .trauma, .functional, .tumor, .specialty:
            return "Filtered by specialty"
        case .scrubbed, .assisted, .independent, .observer, .role:
            return "Filtered by surgical role"
        case .consultant: return "Filtered by consultant"
        case .pendingPathology: return "Tumor or biopsy cases without final pathology"
        case .pendingFollowUp: return "Cases 30+ days old without follow-up recorded"
        case .starred: return "Memorable and starred cases"
        case .complications: return "Cases with recorded complications"
        case .outcome: return "Filtered by post-op destination"
        }
    }

    func apply(to cases: [SurgicalCaseDTO], now: Date = .now) -> [SurgicalCaseDTO] {
        cases
            .filter { matches($0, now: now) }
            .sorted { $0.date > $1.date }
    }

    func matches(_ item: SurgicalCaseDTO, now: Date = .now) -> Bool {
        let calendar = Calendar.current

        switch self {
        case .all:
            return true
        case .thisMonth:
            guard let interval = calendar.dateInterval(of: .month, for: now) else { return false }
            return interval.contains(item.date)
        case .thisYear:
            guard let interval = calendar.dateInterval(of: .year, for: now) else { return false }
            return interval.contains(item.date)
        case .cranial:
            return [.cranial, .skullBase, .endoscopic].contains(item.specialty)
        case .spine:
            return item.specialty == .spine
        case .pediatric:
            return CaseMetrics.isPediatric(item)
        case .vascular:
            return item.specialty == .vascular
        case .trauma:
            return item.specialty == .trauma
        case .functional:
            return item.specialty == .functional
        case .tumor:
            return CaseMetrics.isTumor(item)
        case .scrubbed:
            return CaseMetrics.isScrubbed(item)
        case .assisted:
            return CaseMetrics.isAssisted(item)
        case .independent:
            return CaseMetrics.isIndependent(item)
        case .observer:
            return CaseMetrics.isObserver(item)
        case .consultant(let name):
            return item.consultantName.caseInsensitiveCompare(name) == .orderedSame
        case .specialty(let specialty):
            return item.specialty == specialty
        case .role(let role):
            return item.role == role
        case .month(let date):
            guard let interval = calendar.dateInterval(of: .month, for: date) else { return false }
            return interval.contains(item.date)
        case .year(let year):
            return calendar.component(.year, from: item.date) == year
        case .pendingPathology:
            return CaseMetrics.isPendingPathology(item)
        case .pendingFollowUp:
            return CaseMetrics.isPendingFollowUp(item, now: now)
        case .starred:
            return item.isStarred
        case .complications:
            return item.hasComplicationFlag
        case .outcome(let outcome):
            return item.outcome == outcome
        }
    }

    static func specialty(named name: String) -> DashboardFilter? {
        Specialty(rawValue: name).map { .specialty($0) }
    }

    static func role(named name: String) -> DashboardFilter? {
        SurgicalRole(rawValue: name).map { .role($0) }
    }
}
