import Foundation

enum DateRangeFilter {
    static func startOfDay(_ date: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: date)
    }

    /// Exclusive upper bound for a calendar "To" date (start of the following day).
    static func endExclusive(after date: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: 1, to: startOfDay(date, calendar: calendar))!
    }

    /// Half-open range `[fromStart, toEndExclusive)`.
    static func contains(_ date: Date, from: Date?, to: Date?, calendar: Calendar = .current) -> Bool {
        if let from, date < startOfDay(from, calendar: calendar) { return false }
        if let to, date >= endExclusive(after: to, calendar: calendar) { return false }
        return true
    }
}
