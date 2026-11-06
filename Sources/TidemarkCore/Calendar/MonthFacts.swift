import Foundation

/// What the Month screen says about a month: the total, the sentence under it and the four facts. Counts run up to today
/// for the month in progress and over every day for a past one. Pure, so each sentence is pinned by tests.
public struct MonthFacts: Equatable, Sendable {
    public struct Fact: Equatable, Sendable {
        public var eyebrow: String
        public var value: String
        public var text: String
    }

    public enum When: Sendable { case past, current, future }

    public var when = When.current
    public var total: TimeInterval = 0
    /// Days with at least a minute of time.
    public var workedDays = 0
    public var averagePerWorkedDay: TimeInterval = 0
    /// "15 working days, about 5h 09m on a day you worked. Weekends off, every one."
    public var sentence = ""
    /// High tide, biggest week, longest run, slack water; empty when the month has no time.
    public var facts: [Fact] = []
    /// The longest day (the earlier one on a tie), for the tide's marker.
    public var highTideDay: Date?

    /// The words beside the big hours: "in October so far", "in September", "in November".
    public func sideTitle(month: Date, calendar: Calendar) -> String {
        let name = Self.formatter("LLLL", calendar).string(from: month)
        return "in " + name + (when == .current ? " so far" : "")
    }

    /// `usualWeek` gives the usual week before the week starting on a date (nil when there isn't one).
    public static func make(month: MonthModel, now: Date, calendar: Calendar, usualWeek: (Date) -> UsualWeek?) -> MonthFacts {
        var f = MonthFacts()
        let today = calendar.startOfDay(for: now)
        let all = month.weeks.flatMap { $0 }.filter(\.inMonth)
        guard let first = all.first?.date, let last = all.last?.date else { return f }
        f.when = last < today ? .past : (first > today ? .future : .current)

        let counted = all.filter { calendar.startOfDay(for: $0.date) <= today || f.when == .past }
        func worked(_ d: MonthDay) -> Bool { d.seconds >= 60 }
        let workedDays = counted.filter(worked)
        f.total = counted.reduce(0) { $0 + $1.seconds }
        f.workedDays = workedDays.count
        guard !workedDays.isEmpty else {
            f.sentence = f.when == .past ? "No sessions that month." : "Nothing yet."
            return f
        }
        f.averagePerWorkedDay = f.total / Double(workedDays.count)

        // Rest days leave out today: it isn't over, so a quiet morning isn't a rest.
        let before = counted.filter { calendar.startOfDay(for: $0.date) < today || f.when == .past }
        let restDays = before.filter { !worked($0) }
        let weekendDays = counted.filter { calendar.isDateInWeekend($0.date) && (calendar.startOfDay(for: $0.date) < today || worked($0)) }
        let weekendWorked = weekendDays.filter(worked).count
        let weekendRested = weekendDays.count - weekendWorked

        var sentence = "\(plural(workedDays.count, "working day")), about \(HoursText.short(f.averagePerWorkedDay)) on a day you worked."
        if weekendWorked > 0 {
            sentence += " You worked \(plural(weekendWorked, "weekend day"))."
        } else if weekendRested >= 2 {
            sentence += " Weekends off, every one."
        }
        f.sentence = sentence

        let that = f.when == .past ? "that month" : "this month"
        f.facts = [
            highTide(counted, that: that, f: &f, calendar: calendar),
            biggestWeek(month, counted: counted, calendar: calendar, usualWeek: usualWeek),
            longestRun(counted, calendar: calendar),
            slackWater(restDays: restDays.count, weekendRested: weekendRested, weekendWorked: weekendWorked),
        ]
        return f
    }

    // MARK: The four facts

    private static func highTide(_ counted: [MonthDay], that: String, f: inout MonthFacts, calendar: Calendar) -> Fact {
        var best = counted[0]
        for d in counted where d.seconds > best.seconds { best = d }
        f.highTideDay = best.date
        let titles = best.top.map(\.title)
        var text = "Your longest day \(that)"
        switch titles.count {
        case 0: text += "."
        case 1: text += ": \(titles[0])."
        default: text += ": \(titles[0]) and \(titles[1])."
        }
        return Fact(eyebrow: "High tide", value: "\(formatter("EEE d", calendar).string(from: best.date)) · \(HoursText.short(best.seconds))", text: text)
    }

    private static func biggestWeek(_ month: MonthModel, counted: [MonthDay], calendar: Calendar,
                                    usualWeek: (Date) -> UsualWeek?) -> Fact {
        let countedDates = Set(counted.map(\.date))
        var best: (days: [MonthDay], total: TimeInterval, start: Date)?
        for week in month.weeks {
            let days = week.filter { $0.inMonth && countedDates.contains($0.date) }
            let total = days.reduce(0) { $0 + $1.seconds }
            if total > (best?.total ?? 0) { best = (days, total, week[0].date) }
        }
        guard let best else { return Fact(eyebrow: "Biggest week", value: "", text: "") }
        // The grid's week can run past the month's ends: the range is clipped to the month, not to the days counted.
        let weekDays = month.weeks.first { $0[0].date == best.start }?.filter(\.inMonth) ?? best.days
        let a = weekDays.first?.date ?? best.start, b = weekDays.last?.date ?? a
        let day = formatter("d", calendar), dayMonth = formatter("d MMM", calendar)
        let range = a == b ? dayMonth.string(from: a) : "\(day.string(from: a)) – \(dayMonth.string(from: b))"
        var text: String
        if let usual = usualWeek(best.start), usual.seconds > 0 {
            let ratio = best.total / usual.seconds
            if ratio >= 1.9 { text = "About twice a usual week." }
            else if ratio >= 1.35 { text = "Half again a usual week." }
            else if ratio >= 1.1 { text = "A bit more than a usual week." }
            else if ratio >= 0.9 { text = "About a usual week." }
            else { text = "Less than a usual week." }
        } else {
            text = "Your busiest week this month."
        }
        let active = best.days.filter { $0.seconds >= 60 }.count
        text += " Time on \(plural(active, "day"))."
        return Fact(eyebrow: "Biggest week", value: "\(range) · \(HoursText.short(best.total))", text: text)
    }

    private static func longestRun(_ counted: [MonthDay], calendar: Calendar) -> Fact {
        var runs: [(start: Date, end: Date, length: Int)] = []
        var current: (start: Date, end: Date, length: Int)?
        for d in counted {
            if d.seconds >= 60 {
                if let c = current { current = (c.start, d.date, c.length + 1) } else { current = (d.date, d.date, 1) }
            } else if let c = current {
                runs.append(c)
                current = nil
            }
        }
        if let c = current { runs.append(c) }
        let longest = runs.map(\.length).max() ?? 0
        let ties = runs.filter { $0.length == longest }
        if longest <= 1 {
            return Fact(eyebrow: "Longest run", value: "1 day at a time", text: "No two days in a row yet.")
        }
        let day = formatter("d", calendar), dayMonth = formatter("d MMM", calendar)
        let ranges = ties.prefix(3).map { "\(day.string(from: $0.start)) – \(dayMonth.string(from: $0.end))" }
        var list = ranges[0]
        if ranges.count == 2 { list = "\(ranges[0]) and \(ranges[1])" }
        if ranges.count == 3 { list = "\(ranges[0]), \(ranges[1]) and \(ranges[2])" }
        let lead = ties.count == 1 ? "" : (ties.count == 2 ? "Twice: " : "\(ties.count) times: ")
        return Fact(eyebrow: "Longest run", value: "\(longest) days in a row", text: lead + list + ".")
    }

    private static func slackWater(restDays: Int, weekendRested: Int, weekendWorked: Int) -> Fact {
        if weekendWorked == 0, weekendRested >= 2 {
            return Fact(eyebrow: "Slack water", value: "Every weekend",
                        text: "The still water between tides. You rested all \(weekendRested) weekend days.")
        }
        if restDays > 0 {
            return Fact(eyebrow: "Slack water", value: plural(restDays, "rest day"),
                        text: "The still water between tides: \(plural(restDays, "day")) with no sessions.")
        }
        return Fact(eyebrow: "Slack water", value: "No rest days",
                    text: "Every day had a session. Slack water is the still moment between tides.")
    }

    // MARK: Words

    private static func plural(_ n: Int, _ word: String) -> String { "\(n) \(word)\(n == 1 ? "" : "s")" }

    private static func formatter(_ format: String, _ calendar: Calendar) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = calendar
        f.timeZone = calendar.timeZone
        f.dateFormat = format
        return f
    }
}
