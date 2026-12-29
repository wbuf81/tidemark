import Foundation

/// One run of words in a sentence, bold or plain (the pages bold a phrase inside a sentence).
public struct TextRun: Equatable, Sendable {
    public var text: String
    public var bold: Bool

    public init(_ text: String, bold: Bool = false) {
        self.text = text
        self.bold = bold
    }
}

/// A label under the tide chart's day line.
public struct TideDayMark: Equatable, Sendable {
    public var x: Double
    public var label: String
    public var isToday: Bool
}

/// The Usage page's tide chart as plain values: how much is *used* (the water, rising from the reset), the even-pace
/// diagonal, the forecast, the locked stretch and the clock's marks. x runs 0...1 through the window; y is the share used.
public struct TideSeries: Equatable, Sendable {
    public var start: Date
    public var reset: Date
    public var used: [ChartPoint]
    public var now: ChartPoint?
    public var forecastEnd: ChartPoint?
    public var lockedFrom: Double?
    public var showsEvenPace: Bool
    public var hours: [HourBar]
    public var marks: [TideDayMark]

    /// A week's chart (this week with its forecast, or last week without a now or a forecast): what's left, turned over.
    public static func make(chart: LeftChart, formatting: Formatting) -> TideSeries {
        func used(_ p: ChartPoint) -> ChartPoint { ChartPoint(x: p.x, y: 1 - p.y) }
        let span = chart.reset.timeIntervalSince(chart.start)
        let nowDate = chart.now.map { chart.start.addingTimeInterval($0.x * span) }
        return TideSeries(start: chart.start, reset: chart.reset, used: chart.left.map(used), now: chart.now.map(used),
                          forecastEnd: chart.forecastEnd.map(used), lockedFrom: chart.lockedFrom, showsEvenPace: true,
                          hours: chart.hours, marks: dayMarks(start: chart.start, reset: chart.reset, now: nowDate, formatting: formatting))
    }

    /// A limit's chart (a model limit's week, or a 5-hour window). Only a week of use-it-all has an even pace to compare with.
    public static func make(detail: LimitDetail, now: Date, formatting: Formatting) -> TideSeries {
        let end: ChartPoint? = detail.runsOut.map { ChartPoint(x: $0.x, y: 1) } ?? detail.yourPace.last
        let session = detail.id.kind == .session
        let marks: [TideDayMark] = session
            ? detail.ticks.map { TideDayMark(x: $0.x, label: formatting.hour($0.date), isToday: false) }
            : dayMarks(start: detail.windowStart, reset: detail.resetsAt, now: now, formatting: formatting)
        return TideSeries(start: detail.windowStart, reset: detail.resetsAt, used: detail.usedLine,
                          now: ChartPoint(x: detail.nowX, y: detail.used / 100), forecastEnd: end, lockedFrom: detail.lockedFromX,
                          showsEvenPace: detail.id.kind == .week, hours: [], marks: marks)
    }

    /// Labels closer than this (a share of the window: about 8 hours of a week) would overlap.
    static let crowded = 0.05

    /// The first day from the left edge, then each local midnight inside the window; the one `now` is in is today.
    static func dayMarks(start: Date, reset: Date, now: Date?, formatting f: Formatting) -> [TideDayMark] {
        let span = reset.timeIntervalSince(start)
        guard span > 0 else { return [] }
        func today(_ date: Date) -> Bool { now.map { f.calendar.isDate(date, inSameDayAs: $0) } ?? false }
        var marks = [TideDayMark(x: 0, label: f.weekday(start), isToday: today(start))]
        var day = f.calendar.startOfDay(for: start)
        while let next = f.calendar.date(byAdding: .day, value: 1, to: day), next < reset {
            day = next
            marks.append(TideDayMark(x: day.timeIntervalSince(start) / span, label: f.weekday(day), isToday: today(day)))
        }
        // A window starting late in its day (Thu 9 PM) has its first midnight a few hours in: the two labels would print on top of
        // each other, so the start's goes (the first midnight then names the first whole day).
        if marks.count > 1, marks[1].x < Self.crowded { marks.removeFirst() }
        return marks
    }

    /// The even-pace diagonal: 0% at the window's start to 100% at the reset.
    public var evenPace: (from: ChartPoint, to: ChartPoint)? {
        showsEvenPace ? (ChartPoint(x: 0, y: 0), ChartPoint(x: 1, y: 1)) : nil
    }
}

/// The chart's words: the now pill, where it fills (or what's spare), the lock, and the chart in a sentence for VoiceOver.
public struct TideLabels: Equatable, Sendable {
    public var now: String?
    public var end: String?
    public var endIsFull: Bool
    public var lockedHours: String?
    public var voiceOver: String

    public static func make(_ series: TideSeries, name: String, window: String, now: Date, formatting: Formatting,
                            thresholds: Thresholds = Thresholds()) -> TideLabels {
        let span = series.reset.timeIntervalSince(series.start)
        var labels = TideLabels(now: nil, end: nil, endIsFull: false, lockedHours: nil, voiceOver: "")
        var said: [String] = []
        if let at = series.now {
            labels.now = "Now · \(Formatting.percent(at.y * 100)) used"
            said.append("\(Formatting.percent(at.y * 100)) used now")
        } else if let last = series.used.last {
            said.append("\(Formatting.percent(last.y * 100)) used by the end")
        }
        if let from = series.lockedFrom {
            let out = series.start.addingTimeInterval(from * span)
            let hours = Int((max(series.reset.timeIntervalSince(out), 0) / 3600).rounded())
            labels.end = "Full " + formatting.dayTime(out, now: now)
            labels.endIsFull = true
            labels.lockedHours = "\(hours) h"
            let ahead = series.now != nil && out > now
            said.append("full \(formatting.spoken(out, now: now))" + (ahead ? " if the pace holds" : ""))
            said.append("locked \(hours) h until \(formatting.spoken(series.reset, now: now))")
        } else if let end = series.forecastEnd {
            let spare = (1 - end.y) * 100
            if spare >= thresholds.onPaceUnused {
                labels.end = "~\(Formatting.percent(spare)) spare"
                said.append("about \(Formatting.percent(spare)) spare at the reset")
            } else {
                labels.end = "Uses it all"
                said.append("on pace to use it all by the reset")
            }
        }
        labels.voiceOver = "\(name) \(window): " + said.joined(separator: ", ") + "."
        return labels
    }
}

/// What a plan says under its card, in one line: the first words bold.
public struct ShortVerdict: Equatable, Sendable {
    public enum Tone: Equatable, Sendable { case alert, plain, quiet }
    public var head: String
    public var tail: String
    public var tone: Tone
    public var text: String { head + tail }
}

extension PlanVerdict {
    public static func short(reading r: Reading, forecast: WeekForecast?, state: PlanState, readAt: Date?, stale: Bool, now: Date,
                             formatting: Formatting, thresholds t: Thresholds = Thresholds()) -> ShortVerdict {
        func time(_ date: Date) -> String { formatting.dayTime(date, now: now) }
        func verdict(_ head: String, _ tail: String, _ tone: ShortVerdict.Tone) -> ShortVerdict {
            ShortVerdict(head: head, tail: tail, tone: tone)
        }
        func verdict(_ head: String, _ tone: ShortVerdict.Tone) -> ShortVerdict { verdict(head, "", tone) }
        // An old reading whose week has reset since has no reset time either, but nobody knows whether the new one started.
        if stale { return verdict("As of \(time(readAt ?? r.time))", .quiet) }
        guard let reset = r.weekResetsAt else { return verdict("Not started", .quiet) }
        switch state {
        case .out:
            let (kind, back) = outUntil(r, thresholds: t)
            switch kind {
            case .weekFull: return verdict(back.map { "Out until \(time($0))" } ?? "Out", .alert)
            case .sessionFull: return verdict(back.map { "5 hours out until \(time($0))" } ?? "5 hours out", .alert)
            case .weekNearly: return verdict("Nearly out", ", \(max(Int(r.weekLeft.rounded()), 1))% left", .alert)
            case .sessionNearly: return verdict("5 hours nearly used", .alert)
            }
        case .runsOutEarly:
            guard let out = forecast?.runsOutAt, let early = forecast?.runsOutEarlyByHours else {
                return verdict("5 hours nearly used", .alert)
            }
            // An old reading's forecast can already be over.
            if out <= now { return verdict("Ran out about \(time(out))", .alert) }
            return verdict("Full \(time(out))", ", \(Int(early.rounded())) h early", .alert)
        case .fine:
            if forecast?.settling == true { return verdict("New week", ", \(Formatting.percent(r.weekLeft)) left", .plain) }
            let head = "Lasts to \(time(reset))"
            guard let unused = forecast?.unused else { return verdict(head, .plain) }
            return verdict(head, unused >= t.onPaceUnused ? ", \(Formatting.percent(unused)) spare" : ", no spare", .plain)
        }
    }
}

extension UsageCopy {
    /// What Claude Code is doing, on which plan: "Working on Harbor Labs" (the plan's name bold).
    public static func codeHeading(mood: CodeMood?, plan: String) -> [TextRun] {
        let lead: String
        switch mood {
        case .tool, .thinking: lead = "Working on "
        case .permission: lead = "Needs you in "
        case .done: lead = "Done in "
        case .idle: lead = "Idle on "
        case nil: lead = "On "
        }
        return [TextRun(lead), TextRun(plan, bold: true)]
    }

    /// The eyebrow of the tide card: "This week’s tide · Harbor Labs", "Fable limit · Harbor Labs", "5-hour window · Harbor Labs".
    public static func tideEyebrow(kind: LimitKind, org: String, lastWeek: Bool) -> String {
        switch kind {
        case .week: "\(lastWeek ? "Last" : "This") week’s tide · \(org)"
        case .model(let name): "\(name) limit · \(org)"
        case .session: "5-hour window · \(org)"
        }
    }

    /// The last label of the chart's foot: "resets Sun 9 AM", "reset Sun 9 AM" for last week, "ends 2:20 PM" for a 5-hour window.
    public static func tideResetLabel(kind: LimitKind, reset: Date, past: Bool, now: Date, formatting: Formatting) -> String {
        let word = kind == .session ? "ends" : (past ? "reset" : "resets")
        return "\(word) \(formatting.dayTime(reset, now: now))"
    }

    /// The sentence over the tide chart.
    public static func tideExplainer(kind: LimitKind, name: String, pace: PaceReading?, runsOutEarly: Bool, isOut: Bool,
                                     hasWeek: Bool) -> [TextRun] {
        func runs(_ end: String) -> [TextRun] {
            [TextRun("The water is what you’ve used. "), TextRun("The dashed diagonal is even pace", bold: true),
             TextRun(": stay under it and the week lasts. " + end)]
        }
        switch kind {
        case .model:
            return [TextRun("The water is what you’ve used of \(limitName(kind, org: name)). It is a cap to stay under, not something to use up.")]
        case .session:
            return [TextRun("The water is what you’ve used in this 5-hour window. When it is full you wait for the window to end.")]
        case .week:
            if !hasWeek { return [TextRun("The week starts when you next use \(name).")] }
            if isOut { return runs("\(name) used it all, so it is locked until the reset.") }
            switch pace?.level {
            case .fast: return runs(runsOutEarly ? "\(name) is well above it, so it fills early." : "\(name) is above it, but it still lasts.")
            case .even: return runs("\(name) is right on it, so it lasts about to the reset.")
            case .light: return runs("\(name) is under it, so the week lasts.")
            case nil: return runs("It is too early in the week to say how \(name) is pacing.")
            }
        }
    }
}

/// The Pace card.
public struct PaceCard: Equatable, Sendable {
    public var big: String?
    public var words: String
    public var detail: String
    public var weekGone: Double
    public var used: Double
    public var ease: [TextRun]
    public var warning: String?
    public var warningIsAlert: Bool

    public static func make(reading r: Reading, forecast: WeekForecast?, now: Date, formatting: Formatting,
                            thresholds t: Thresholds = Thresholds()) -> PaceCard? {
        guard let reset = r.weekResetsAt, reset > now else { return nil }
        let elapsed = min(max((Pace.window - reset.timeIntervalSince(now)) / Pace.window, 0), 1)
        let pace = PaceReading.make(reading: r, now: now)
        let words: String
        switch pace?.level {
        case .fast: words = "faster than even"
        case .light: words = "slower than even"
        case .even: words = "about even"
        case nil: words = "too early to tell"
        }
        var card = PaceCard(big: pace.map { String(format: "%.1f", $0.multiple) }, words: words,
                            detail: "\(Formatting.percent(r.week)) used in \(Formatting.percent(elapsed * 100)) of the week",
                            weekGone: elapsed, used: min(max(r.week / 100, 0), 1), ease: [], warning: nil, warningIsAlert: false)
        let resetText = formatting.dayTime(reset, now: now)
        if let f = forecast, let out = f.runsOutAt, let early = f.runsOutEarlyByHours, r.weekLeft >= t.redWeekLeft {
            card.ease = [TextRun("To last until \(resetText), ease off to "),
                         TextRun("about \(Formatting.percent(f.useItAllPerDay)) a day", bold: true), TextRun(".")]
            card.warning = "At your recent ~\(Formatting.percent(f.pacePerDay)) a day it fills \(formatting.dayTime(out, now: now)), \(Int(early.rounded())) h early."
            card.warningIsAlert = true
        } else {
            let today = Copy.today(r, forecast: forecast, now: now, formatting: formatting, t)
            card.ease = [TextRun(today.main)]
            card.warning = today.warning
            card.warningIsAlert = today.warningRunsOut
        }
        return card
    }
}

/// The Busiest hours card.
public struct BusiestCard: Equatable, Sendable {
    public var sentence: [TextRun]
    public var byClockHour: [Double]
    public var rows: [UsageCopy.BusiestRow]
    public var voiceOver: String

    /// A top span of three hours holding this much of the week (in percent of the limit) is "most of it".
    static let mostOfIt = 40.0

    public static func make(hours all: [HourUse], formatting f: Formatting) -> BusiestCard {
        let hours = all.filter { $0.used > 0 }
        var byClock = Array(repeating: 0.0, count: 24)
        for h in hours { byClock[f.calendar.component(.hour, from: h.start)] += h.used }
        let rows = UsageCopy.busiestRows(HourlyUse.busiest(hours, count: 3), formatting: f, calendar: f.calendar)
        guard !hours.isEmpty else {
            return BusiestCard(sentence: [TextRun("No busy hours yet this week.")], byClockHour: byClock, rows: rows,
                               voiceOver: "Use by hour of day this week: no busy hours yet.")
        }
        // The best three hours in a row on the clock.
        let used = Dictionary(hours.map { ($0.start, $0.used) }, uniquingKeysWith: +)
        func run(_ start: Date) -> Double {
            (0..<3).reduce(0.0) { $0 + (used[start.addingTimeInterval(Double($1) * 3600)] ?? 0) }
        }
        let best = hours.map(\.start).sorted().map { ($0, run($0)) }.reduce(nil as (Date, Double)?) { top, next in
            guard let top else { return next }
            return next.1 > top.1 + 1e-9 ? next : top
        }!
        func phrase(_ date: Date) -> String {
            let text = f.hour(date)
            return text == "12 PM" ? "noon" : text == "12 AM" ? "midnight" : text
        }
        let end = best.0.addingTimeInterval(3 * 3600)
        let sentence: [TextRun]
        let said: String
        if best.1 >= mostOfIt {
            let middle = best.0.addingTimeInterval(3600)
            let hour = f.calendar.component(.hour, from: middle)
            let part = hour >= 5 && hour < 12 ? "morning" : hour >= 12 && hour < 17 ? "afternoon" : hour >= 17 && hour < 21 ? "evening" : "night"
            // A night belongs to the day it began on.
            let day = hour < 5 ? middle.addingTimeInterval(-5 * 3600) : middle
            sentence = [TextRun("One \(weekdayName(day, f.calendar)) \(part) did most of it:", bold: true),
                        TextRun(" \(Formatting.percent(best.1)) of the week between \(phrase(best.0)) and \(phrase(end)).")]
            said = "busiest from \(phrase(best.0)) to \(phrase(end))"
        } else {
            let top = hours.max { $0.used != $1.used ? $0.used < $1.used : $0.start > $1.start }!
            sentence = [TextRun("Spread out:", bold: true), TextRun(" your busiest hour held \(Formatting.percent(top.used)) of the week.")]
            said = "busiest at \(phrase(top.start))"
        }
        return BusiestCard(sentence: sentence, byClockHour: byClock, rows: rows,
                           voiceOver: "Use by hour of day this week: \(said). " + sentence.map(\.text).joined())
    }

    private static func weekdayName(_ date: Date, _ calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "EEEE"
        return formatter.string(from: date)
    }
}
