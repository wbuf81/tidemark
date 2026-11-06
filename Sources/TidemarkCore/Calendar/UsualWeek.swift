import Foundation

/// What a usual week looks like: the mean of the recent full weeks that had any time.
public struct UsualWeek: Equatable, Sendable {
    /// The mean total of the weeks that had time, parallel sessions counted once.
    public var seconds: TimeInterval
    /// How many weeks that mean is over.
    public var weeks: Int

    public init(seconds: TimeInterval, weeks: Int) {
        self.seconds = seconds
        self.weeks = weeks
    }
}

extension CalendarStoring {
    /// The usual week before the one holding `day`: the mean total of the `count` full weeks just before it, over the weeks
    /// that had any time; nil when fewer than 2 of them did (too little to call anything usual).
    ///
    /// The slow way: builds each week in full. Kept as the reference the fast paths are tested against, and for stores that have
    /// no faster way.
    func slowUsualWeek(before day: Date, count: Int = 7, weekStart: WeekStart, now: Date) -> UsualWeek? {
        let first = week(containing: day, weekStart: weekStart, now: now).days[0]
        var totals: [TimeInterval] = []
        var start = first
        for _ in 0..<max(count, 0) {
            // Twelve hours before a week's first midnight is always inside the week before it.
            let model = week(containing: start.addingTimeInterval(-12 * 3600), weekStart: weekStart, now: now)
            start = model.days[0]
            if model.total > 0 { totals.append(model.total) }
        }
        guard totals.count >= 2 else { return nil }
        return UsualWeek(seconds: totals.reduce(0, +) / Double(totals.count), weeks: totals.count)
    }
}

/// The totals of whole weeks, kept by the computer that worked them out.
final class TotalsCache: @unchecked Sendable {
    private let lock = NSLock()
    private var byStart: [Date: TimeInterval] = [:]
    private(set) var computed = 0

    func total(start: Date, make: () -> TimeInterval) -> TimeInterval {
        lock.lock()
        if let hit = byStart[start] { lock.unlock(); return hit }
        lock.unlock()
        let value = make()
        lock.lock()
        byStart[start] = value
        computed += 1
        lock.unlock()
        return value
    }
}

extension WeekComputer {
    /// The week's total with parallel sessions counted once, without building the week's items, brief or reports: the union of
    /// every session's spans inside the week.
    func weekTotal(days: [Date]) -> TimeInterval {
        totals.total(start: days[0]) {
            let window = DateInterval(start: days[0], end: days[7])
            var spans: [DateInterval] = []
            for e in entries where e.last >= window.start && e.first < window.end {
                spans += Spans.clip(e.spans, to: window)
            }
            return Spans.union(spans)
        }
    }

    /// Same answer as `slowUsualWeek`: the mean total of the `count` full weeks before the one holding `day`, over the weeks that
    /// had time; nil under two of them.
    func usualWeek(before day: Date, count: Int, weekStart: WeekStart) -> UsualWeek? {
        var start = WeekDays.midnights(containing: day, weekStart: weekStart, calendar: calendar)[0]
        var totals: [TimeInterval] = []
        for _ in 0..<max(count, 0) {
            // Twelve hours before a week's first midnight is always inside the week before it.
            let days = WeekDays.midnights(containing: start.addingTimeInterval(-12 * 3600), weekStart: weekStart, calendar: calendar)
            start = days[0]
            let total = weekTotal(days: days)
            if total > 0 { totals.append(total) }
        }
        guard totals.count >= 2 else { return nil }
        return UsualWeek(seconds: totals.reduce(0, +) / Double(totals.count), weeks: totals.count)
    }
}
