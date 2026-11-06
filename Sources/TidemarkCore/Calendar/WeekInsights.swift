import Foundation

/// A run of words in a sentence, bold or not (the Week pane's notes set some parts in bold).
public struct TextPart: Equatable, Sendable {
    public var text: String
    public var bold: Bool

    public init(_ text: String, bold: Bool = false) {
        self.text = text
        self.bold = bold
    }
}

/// How a week's time falls under the four skies.
public struct SkySplit: Equatable, Sendable {
    /// Seconds under each sky, parallel sessions counted once.
    public var seconds: [SkyBand: TimeInterval]
    /// Which days (0...6, ascending) had any time under each sky.
    public var days: [SkyBand: [Int]]

    public init(seconds: [SkyBand: TimeInterval] = [:], days: [SkyBand: [Int]] = [:]) {
        self.seconds = seconds
        self.days = days
    }

    public func seconds(_ band: SkyBand) -> TimeInterval { seconds[band] ?? 0 }
    public func days(_ band: SkyBand) -> [Int] { days[band] ?? [] }
    public var total: TimeInterval { SkyBand.allCases.reduce(0) { $0 + seconds($1) } }
}

/// What the Week pane says about a week beyond the raw numbers: the sky split, high tide, pace against a usual week,
/// and the sentences of its notes.
public enum WeekInsights {
    private static let short = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    private static let long = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    private static let months = ["January", "February", "March", "April", "May", "June", "July", "August", "September",
                                 "October", "November", "December"]

    // MARK: Skies

    /// The sky an hour of the day (0...23) falls under: dawn 5 to 8, day 8 to 17, sunset 17 to 20, night 20 to 5.
    public static func band(hour: Int) -> SkyBand {
        switch hour {
        case 5..<8: .dawn
        case 8..<17: .day
        case 17..<20: .sunset
        default: .night
        }
    }

    /// Seconds under each sky from the union of every item's spans (parallel sessions once), split at local 5, 8, 17 and 20 h,
    /// and which days each sky was worked under. A stretch counts for the day of the item it belongs to.
    public static func skySplit(_ items: [WeekItem], calendar: Calendar) -> SkySplit {
        var spans: [(span: DateInterval, day: Int)] = []
        for item in items { for span in item.spans where span.duration > 0 { spans.append((span, item.day)) } }
        spans.sort { ($0.span.start, $0.span.end) < ($1.span.start, $1.span.end) }
        var seconds: [SkyBand: TimeInterval] = [:]
        var days: [SkyBand: Set<Int>] = [:]
        var covered = Date.distantPast
        for (span, day) in spans {
            var t = max(span.start, covered)
            covered = max(covered, span.end)
            while t < span.end {
                let hour = calendar.dateInterval(of: .hour, for: t)
                let next = min(hour?.end ?? t.addingTimeInterval(3600), span.end)
                let band = band(hour: calendar.component(.hour, from: t))
                seconds[band, default: 0] += next.timeIntervalSince(t)
                days[band, default: []].insert(day)
                t = next > t ? next : span.end
            }
        }
        return SkySplit(seconds: seconds, days: days.mapValues { $0.sorted() })
    }

    // MARK: High tide and the stats

    /// The busiest day's index; nil when every day is empty; a tie goes to the earlier day.
    public static func highTide(_ perDay: [TimeInterval]) -> Int? {
        var best: Int?
        for (i, value) in perDay.enumerated() where value > 0 {
            if best == nil || value > perDay[best!] { best = i }
        }
        return best
    }

    /// "15 sessions · 127 commits · 4 projects · high tide Tue, 9h 05m"; commits and high tide are left out when there are none.
    public static func stats(_ week: WeekModel, calendar: Calendar) -> String {
        func count(_ n: Int, _ one: String, _ many: String) -> String { "\(n) \(n == 1 ? one : many)" }
        var parts = [count(week.sessions, "session", "sessions")]
        if week.commits > 0 { parts.append(count(week.commits, "commit", "commits")) }
        parts.append(count(week.projects.count, "project", "projects"))
        if let tide = highTide(week.perDay), week.days.indices.contains(tide) {
            let name = short[calendar.component(.weekday, from: week.days[tide]) - 1]
            parts.append("high tide \(name), \(HoursText.format(week.perDay[tide]))")
        }
        return parts.joined(separator: " · ")
    }

    // MARK: Pace

    /// How the week compares with a usual one; nil without a usual week. Today's weekday names the this-week line.
    public static func pace(_ week: WeekModel, usual: UsualWeek?, now: Date, calendar: Calendar) -> String? {
        guard let usual else { return nil }
        let u = HoursText.short(usual.seconds)
        let total = week.total
        let thisWeek = week.days.count > 7 && now >= week.days[0] && now < week.days[7]
        if thisWeek {
            if total >= usual.seconds {
                let today = calendar.component(.weekday, from: now) - 1
                let lastDay = week.days.count > 6 ? calendar.component(.weekday, from: week.days[6]) - 1 : -1
                if today == lastDay { return "Past a usual week (\(u))." }
                return "Already past a usual week (\(u)), and it’s only \(long[today])."
            }
            return "A usual week is \(u); \(HoursText.short(usual.seconds - total)) to go."
        }
        let gap = total - usual.seconds
        if abs(gap) <= usual.seconds * 0.1 { return "About a usual week (\(u))." }
        return gap > 0 ? "\(HoursText.short(gap)) more than a usual week (\(u))."
                       : "\(HoursText.short(-gap)) less than a usual week (\(u))."
    }

    // MARK: The two notes

    /// "tide-tables took more than half your week (59%)." with the project's name bold.
    public static func whereSentence(project: String, share: Double) -> [TextPart] {
        let pct = Int((share * 100).rounded())
        let rest: String
        if share >= 0.9995 {
            return [TextPart("All of it went to "), TextPart(project, bold: true), TextPart(".")]
        } else if share >= 0.75 {
            rest = " took most of your week (\(pct)%)."
        } else if share >= 0.5 {
            rest = " took more than half your week (\(pct)%)."
        } else if share >= 0.34 {
            rest = " took the biggest share (\(pct)%)."
        } else {
            return [TextPart("A mixed week: "), TextPart(project, bold: true), TextPart(" led with \(pct)%.")]
        }
        return [TextPart(project, bold: true), TextPart(rest)]
    }

    /// The Under-which-sky note: how the week spread over the day, then what ran into sunset, started at dawn or went into the night.
    public static func skySentence(_ split: SkySplit, dayNames: [String]) -> [TextPart] {
        func name(_ i: Int) -> String { dayNames.indices.contains(i) ? dayNames[i] : "" }
        let total = split.total
        guard total > 0 else { return [] }
        let share = { (b: SkyBand) in split.seconds(b) / total }
        if share(.day) >= 0.9995 { return [TextPart("All in daylight.")] }
        var first: String
        if share(.day) >= 0.6 {
            first = "Mostly daylight."
        } else {
            let top = SkyBand.allCases.max { share($0) < share($1) } ?? .day
            if share(top) <= 0.4 {
                first = "Spread across the day."
            } else {
                switch top {
                case .dawn: first = "Mostly at dawn."
                case .day: first = "Mostly daylight."
                case .sunset: first = "Mostly at sunset."
                case .night: first = "Mostly after dark."
                }
            }
        }
        var out = [TextPart(first)]
        var extras: [[TextPart]] = []
        let sunset = split.days(.sunset), dawn = split.days(.dawn), night = split.days(.night)
        if !sunset.isEmpty {
            extras.append([TextPart("worked "), TextPart("into sunset \(times(sunset))", bold: true), TextPart(listing(sunset, names: dayNames))])
        }
        if !dawn.isEmpty {
            extras.append([TextPart("started "), TextPart("at dawn", bold: true), TextPart(" \(times(dawn))" + listing(dawn, names: dayNames))])
        }
        if !night.isEmpty {
            let tail = night.count == 1 ? " on \(name(night[0]))" : " \(times(night))" + listing(night, names: dayNames)
            extras.append([TextPart("worked "), TextPart("into the night", bold: true), TextPart(tail)])
        }
        guard !extras.isEmpty else { return out }
        out.append(TextPart(" You "))
        for (i, extra) in extras.enumerated() {
            if i > 0 { out.append(TextPart(i == extras.count - 1 ? " and " : ", ")) }
            out += extra
        }
        out.append(TextPart("."))
        return merged(out)
    }

    /// "once", "twice", "on 3 days".
    private static func times(_ days: [Int]) -> String {
        switch days.count {
        case 1: "once"
        case 2: "twice"
        default: "on \(days.count) days"
        }
    }

    /// " (Mon and Tue)": the days in brackets when two or three had it; none for one day or for four and more.
    private static func listing(_ days: [Int], names all: [String]) -> String {
        guard days.count >= 2, days.count <= 3 else { return "" }
        let names = days.map { all.indices.contains($0) ? all[$0] : "" }
        let list = names.count == 2 ? names.joined(separator: " and ") : names.dropLast().joined(separator: ", ") + " and " + names[names.count - 1]
        return " (\(list))"
    }

    private static func merged(_ parts: [TextPart]) -> [TextPart] {
        var out: [TextPart] = []
        for part in parts {
            if let last = out.last, last.bold == part.bold { out[out.count - 1].text += part.text } else { out.append(part) }
        }
        return out
    }

    // MARK: Words

    /// "Mon" ... "Sun" for the week's seven days, in the order the week shows them.
    public static func dayNames(_ week: WeekModel, calendar: Calendar) -> [String] {
        (0..<7).map { week.days.indices.contains($0) ? short[calendar.component(.weekday, from: week.days[$0]) - 1] : "" }
    }

    /// "19 – 25 October", across months "28 September – 4 October" (the long form for wide panes).
    public static func longRange(_ week: WeekModel, calendar: Calendar) -> String {
        let first = week.days.first ?? week.start
        let last = week.days.count > 6 ? week.days[6] : first
        let (a, b) = (calendar.component(.day, from: first), calendar.component(.day, from: last))
        let (ma, mb) = (calendar.component(.month, from: first) - 1, calendar.component(.month, from: last) - 1)
        if ma == mb { return "\(a) – \(b) \(months[mb])" }
        return "\(a) \(months[ma]) – \(b) \(months[mb])"
    }

    /// VoiceOver for a day's tank: "Tuesday 20 October: 9 hours 5 minutes, the busiest day", or "nothing yet" for a day ahead.
    public static func tankVoiceOver(_ week: WeekModel, day: Int, now: Date, calendar: Calendar) -> String {
        guard week.days.indices.contains(day), week.perDay.indices.contains(day) else { return "" }
        let date = week.days[day]
        let name = long[calendar.component(.weekday, from: date) - 1]
        let heading = "\(name) \(calendar.component(.day, from: date)) \(months[calendar.component(.month, from: date) - 1])"
        if date > now && week.perDay[day] == 0 { return "\(heading): nothing yet" }
        if week.perDay[day] == 0 { return "\(heading): no sessions" }
        let busiest = highTide(week.perDay) == day ? ", the busiest day" : ""
        return "\(heading): \(HoursText.spoken(week.perDay[day]))\(busiest)"
    }
}
