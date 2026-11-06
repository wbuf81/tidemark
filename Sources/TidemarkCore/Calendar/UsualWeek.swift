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
    public func usualWeek(before day: Date, count: Int = 7, weekStart: WeekStart, now: Date) -> UsualWeek? {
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
