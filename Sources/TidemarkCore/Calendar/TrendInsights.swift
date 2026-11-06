import Foundation

/// What Trends says about a `TrendModel`: the usual week, the biggest and quiet weeks, which row is rising, steady or the biggest
/// share, a word for each row, the when-you-work sentence, hover lines and VoiceOver summaries. Plain numbers in, words out, so
/// the pane only draws.
public struct TrendInsights: Sendable {
    public let model: TrendModel
    public let now: Date
    public let calendar: Calendar

    public init(model: TrendModel, now: Date, calendar: Calendar = .current) {
        self.model = model
        self.now = now
        self.calendar = calendar
    }

    // MARK: Weeks

    /// The weeks that are over: all of them, or all but a partial last one.
    public var fullWeekCount: Int { max(model.weeks.count - (model.lastIsPartial ? 1 : 0), 0) }

    private var fullTotals: [TimeInterval] {
        Array(model.totals.prefix(fullWeekCount))
    }

    /// The mean of the full weeks that had time; nil under two of them (too little to call anything usual).
    public var usualWeek: TimeInterval? {
        let withTime = fullTotals.filter { $0 > 0 }
        guard withTime.count >= 2 else { return nil }
        return withTime.reduce(0, +) / Double(withTime.count)
    }

    /// How many full weeks the usual week is over.
    public var usualWeekCount: Int { fullTotals.filter { $0 > 0 }.count }

    /// The whole period's time, parallel sessions counted once.
    public var periodTotal: TimeInterval { model.totals.reduce(0, +) }

    public var isEmpty: Bool { periodTotal <= 0 }

    /// The partial last week's total so far, when there is one.
    public var partialTotal: TimeInterval? {
        model.lastIsPartial ? model.totals.last : nil
    }

    /// "8 weeks", "13 weeks".
    public var periodWords: String { "\(model.weeks.count) weeks" }

    /// The big number: the usual week, or the period's total when there is no usual week.
    public var bigSeconds: TimeInterval { usualWeek ?? periodTotal }

    /// The bold words beside the big number.
    public var bigLabel: String {
        if isEmpty { return "" }
        return usualWeek == nil ? "in these \(model.weeks.count) weeks" : "a usual week"
    }

    /// "Your average over the last 7 full weeks." or the not-enough sentence; "No sessions in these 8 weeks." when empty.
    public var averageSentence: String {
        if isEmpty { return "No sessions in these \(model.weeks.count) weeks." }
        guard usualWeek != nil else { return "Not enough full weeks yet for a usual week." }
        return "Your average over the last \(usualWeekCount) full weeks."
    }

    /// "This week is at **19h 20m** by Wednesday, already past it." as three runs (the middle one is set bold); nil without a
    /// partial week or a usual week to compare with.
    public var partialSentence: (before: String, hours: String, after: String)? {
        guard let partial = partialTotal, let usual = usualWeek, !isEmpty else { return nil }
        let day = Self.format(now, "EEEE", calendar)
        return ("This week is at ", HoursText.short(partial), " by \(day)" + (partial >= usual ? ", already past it." : "."))
    }

    /// The index of the biggest full week (the first when tied); nil with fewer than two full weeks that had time.
    public var biggestWeek: Int? {
        let t = fullTotals
        guard t.filter({ $0 > 0 }).count >= 2, let top = t.max(), top > 0 else { return nil }
        return t.firstIndex(of: top)
    }

    /// The quietest full week that had time, when there are three full weeks and it is under three quarters of the usual week.
    public var quietWeek: Int? {
        guard fullWeekCount >= 3, let usual = usualWeek else { return nil }
        let quiet = fullTotals.enumerated().filter { $0.element > 0 }.min { $0.element < $1.element }
        guard let quiet, quiet.element < usual * 0.75, quiet.offset != biggestWeek else { return nil }
        return quiet.offset
    }

    public func biggestWeekPill() -> String? { biggestWeek.map { "Biggest week · \(HoursText.short(model.totals[$0]))" } }
    public func quietWeekPill() -> String? { quietWeek.map { "Quiet week · \(HoursText.short(model.totals[$0]))" } }
    public func partialPill() -> String? { partialTotal.map { "So far · \(HoursText.short($0))" } }
    public func usualPill() -> String? { usualWeek.map { "usual week · \(HoursText.short($0))" } }

    /// "31 Aug" for a week.
    public func weekLabel(_ index: Int) -> String {
        guard model.weeks.indices.contains(index) else { return "" }
        if model.lastIsPartial && index == model.weeks.count - 1 { return "This week" }
        return Self.format(model.weeks[index], "d MMM", calendar)
    }

    // MARK: The chart

    /// A layer of water: a row, or the rows past the sixth merged as "Other" (colour 6, grey).
    public struct Layer: Equatable, Sendable {
        public var name: String
        public var colorIndex: Int
        public var seconds: [TimeInterval]
    }

    /// The layers in stacking order, biggest at the bottom; rows past the sixth merged into one "Other".
    public var layers: [Layer] {
        var layers = model.rows.prefix(6).map { Layer(name: $0.name, colorIndex: $0.colorIndex, seconds: $0.seconds) }
        let rest = model.rows.dropFirst(6)
        if !rest.isEmpty {
            var sum = [TimeInterval](repeating: 0, count: model.weeks.count)
            for row in rest { for (i, s) in row.seconds.enumerated() where i < sum.count { sum[i] += s } }
            layers.append(Layer(name: "Other", colorIndex: 6, seconds: sum))
        }
        return layers
    }

    /// The top of the stack in each week, in seconds.
    public var stackTops: [TimeInterval] {
        (0..<model.weeks.count).map { i in layers.reduce(0) { $0 + ($1.seconds.indices.contains(i) ? $1.seconds[i] : 0) } }
    }

    /// The chart's top in hours: the larger of the biggest week and the usual week, with 18% of air above.
    public var chartScaleHours: Double {
        let top = max(stackTops.max() ?? 0, model.totals.max() ?? 0, usualWeek ?? 0) / 3600
        return max(top * 1.18, 1)
    }

    /// The gridlines' hours: every 5 h while the chart is up to 25 h tall, else every 10 h.
    public var gridHours: [Int] {
        let scale = chartScaleHours
        let step = scale <= 25 ? 5 : 10
        return Array(stride(from: step, through: Int(scale), by: step))
    }

    // MARK: Hover

    /// What hovering a week shows: its title and total, then a line per row with time.
    public struct WeekHover: Equatable, Sendable {
        public var title: String
        public var lines: [(name: String, colorIndex: Int, hours: String)]

        public static func == (a: WeekHover, b: WeekHover) -> Bool {
            a.title == b.title && a.lines.count == b.lines.count
                && zip(a.lines, b.lines).allSatisfy { $0.name == $1.name && $0.colorIndex == $1.colorIndex && $0.hours == $1.hours }
        }
    }

    public func hover(week index: Int) -> WeekHover? {
        guard model.weeks.indices.contains(index), model.totals.indices.contains(index) else { return nil }
        let partial = model.lastIsPartial && index == model.weeks.count - 1
        let when = partial ? "This week so far" : "Week of \(Self.format(model.weeks[index], "d MMM", calendar))"
        let lines = layers.compactMap { l -> (name: String, colorIndex: Int, hours: String)? in
            guard l.seconds.indices.contains(index), l.seconds[index] > 0 else { return nil }
            return (l.name, l.colorIndex, HoursText.short(l.seconds[index]))
        }
        return WeekHover(title: "\(when): \(HoursText.short(model.totals[index]))", lines: lines)
    }

    /// "9 AM: 22h over 8 weeks".
    public func hover(hour: Int) -> String {
        let seconds = model.byHour.indices.contains(hour) ? model.byHour[hour] : 0
        return "\(Self.clock(hour)): \(HoursText.short(seconds)) over \(periodWords)"
    }

    // MARK: Rows: recent against earlier

    /// How a row's last three full weeks compare with the full weeks before them.
    public struct Pace: Equatable, Sendable {
        public var recent: TimeInterval
        public var earlier: TimeInterval
        /// The first of the three recent weeks.
        public var sinceWeek: Int
        /// Weeks with time among the three.
        public var recentWeeksWithTime: Int
    }

    public func pace(_ row: TrendRow) -> Pace? {
        let full = fullWeekCount
        guard full >= 4 else { return nil }
        let values = Array(row.seconds.prefix(full))
        let recentValues = values.suffix(3), earlierValues = values.dropLast(3)
        return Pace(recent: recentValues.reduce(0, +) / 3, earlier: earlierValues.reduce(0, +) / Double(earlierValues.count),
                    sinceWeek: full - 3, recentWeeksWithTime: recentValues.filter { $0 > 0 }.count)
    }

    private func isRising(_ row: TrendRow) -> Bool {
        guard let p = pace(row), p.recentWeeksWithTime >= 2 else { return false }
        return p.earlier > 0 && p.recent >= 1.5 * p.earlier && p.recent >= 3600
    }

    private func spread(_ row: TrendRow) -> Double? {
        let values = Array(row.seconds.prefix(fullWeekCount))
        guard values.count >= 3, values.allSatisfy({ $0 >= 1800 }) else { return nil }
        let mean = values.reduce(0, +) / Double(values.count)
        let variance = values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(values.count)
        let spread = variance.squareRoot() / mean
        return spread <= 0.3 ? spread : nil
    }

    private func isSteady(_ row: TrendRow) -> Bool { spread(row) != nil }

    // MARK: The insight cards

    public enum InsightKind: String, Sendable { case rising, steady, share }

    public struct Insight: Equatable, Sendable {
        public var kind: InsightKind
        public var eyebrow: String
        public var row: TrendRow
        public var sentence: String
    }

    public var rising: Insight? {
        let best = model.rows.compactMap { row -> (TrendRow, Pace)? in
            guard isRising(row), let p = pace(row) else { return nil }
            return (row, p)
        }.max { $0.1.recent / $0.1.earlier < $1.1.recent / $1.1.earlier }
        guard let (row, p) = best else { return nil }
        let until = Self.format(model.weeks[p.sinceWeek], "d MMM", calendar)
        let text = "About \(Self.about(p.earlier, to: 300)) a week until \(until), about \(Self.about(p.recent, to: 300)) a week since. Your fastest grower."
        return Insight(kind: .rising, eyebrow: "Rising", row: row, sentence: text)
    }

    public var steady: Insight? {
        let best = model.rows.compactMap { row -> (TrendRow, Double)? in spread(row).map { (row, $0) } }.min { $0.1 < $1.1 }
        guard let (row, _) = best else { return nil }
        // The median, so one busy week doesn't pull "about" off the number it really is.
        let values = row.seconds.prefix(fullWeekCount).sorted()
        let middle = values.count % 2 == 1 ? values[values.count / 2] : (values[values.count / 2 - 1] + values[values.count / 2]) / 2
        return Insight(kind: .steady, eyebrow: "Steady", row: row,
                       sentence: "About \(Self.about(middle, to: 900)) every single week. The tide you can set a clock by.")
    }

    /// The top row's share of all the hours.
    public var share: Insight? {
        guard model.rows.count >= 2, let row = model.rows.first, periodTotal > 0 else { return nil }
        let pct = Int((row.total / periodTotal * 100).rounded())
        var text = "\(pct)% of all your hours: \(Self.wholeHours(row.total)) of \(Self.wholeHours(periodTotal))."
        let others = model.rows.count - 1
        if others >= 1, row.total > periodTotal - row.total {
            let n = others == 1 ? "one" : (others < 10 ? Self.numberWord(others) : String(others))
            text += " More than the other \(n)\(others == 1 ? "" : " together")."
        }
        return Insight(kind: .share, eyebrow: "Biggest share", row: row, sentence: text)
    }

    /// The cards that apply, in order.
    public var insights: [Insight] { [rising, steady, share].compactMap { $0 } }

    // MARK: Row words

    public enum RowWord: Equatable, Sendable {
        case mainTide, new(since: String), rising, busier, quieter, goneQuiet, steady

        public var text: String {
            switch self {
            case .mainTide: "Main tide"
            case .new(let since): "New · since \(since)"
            case .rising: "Rising"
            case .busier: "Busier lately"
            case .quieter: "Quieter lately"
            case .goneQuiet: "Gone quiet"
            case .steady: "Steady"
            }
        }
    }

    /// The first word that fits a row: main tide, new, rising, busier, quieter, gone quiet, steady; nil for none.
    public func word(for row: TrendRow) -> RowWord? {
        if row == model.rows.first { return .mainTide }
        let n = model.weeks.count
        if n >= 4, let first = row.seconds.firstIndex(where: { $0 > 0 }), first >= n / 2, model.totals.prefix(first).reduce(0, +) > 0 {
            return .new(since: Self.format(model.weeks[first], "d MMM", calendar))
        }
        if isRising(row) { return .rising }
        if let p = pace(row) {
            if p.earlier > 0, p.recent >= 1.2 * p.earlier { return .busier }
            if p.earlier > 0, p.recent > 0, p.recent <= 0.7 * p.earlier { return .quieter }
            let lastTwo = row.seconds.prefix(fullWeekCount).suffix(2)
            if lastTwo.allSatisfy({ $0 == 0 }), p.earlier > 0 || row.seconds.prefix(fullWeekCount).dropLast(2).contains(where: { $0 > 0 }) {
                return .goneQuiet
            }
        }
        if isSteady(row) { return .steady }
        return nil
    }

    /// A row's share of the period's hours, as a whole percent.
    public func sharePercent(_ row: TrendRow) -> Int {
        periodTotal > 0 ? Int((row.total / periodTotal * 100).rounded()) : 0
    }

    // MARK: When you work

    /// The sentence over the clock strip: the headline in bold ("A morning person.") and the rest.
    public struct WorkSentence: Equatable, Sendable {
        public var headline: String
        public var detail: String
    }

    /// The five whole hours with the most time (they may wrap past midnight): the first hour and its share of all the time.
    public var busiestWindow: (start: Int, share: Double)? {
        let hours = model.byHour
        let total = hours.reduce(0, +)
        guard hours.count == 24, total > 0 else { return nil }
        var best = (start: 0, seconds: -1.0)
        for start in 0..<24 {
            let sum = (0..<5).reduce(0.0) { $0 + hours[(start + $1) % 24] }
            if sum > best.seconds { best = (start, sum) }
        }
        return (best.start, best.seconds / total)
    }

    public var workSentence: WorkSentence? {
        guard let window = busiestWindow else { return nil }
        let hours = model.byHour, total = hours.reduce(0, +)
        if window.share < 0.4 { return WorkSentence(headline: "Spread across the day.", detail: "") }
        let middle = (window.start + 2) % 24
        let headline: String
        switch middle {
        case 5..<12: headline = "A morning person."
        case 12..<17: headline = "An afternoon person."
        case 17..<20: headline = "An evening person."
        default: headline = "A night owl."
        }
        func pct(_ seconds: Double) -> Int { Int((seconds / total * 100).rounded()) }
        let sunset = pct((17..<20).reduce(0.0) { $0 + hours[$1] })
        let night = pct(((20..<24).map { hours[$0] } + (0..<5).map { hours[$0] }).reduce(0, +))
        var detail = "\(pct(window.share * total))% of your hours land between \(Self.phrase(window.start)) and \(Self.phrase((window.start + 5) % 24))"
        let nightClause = night < 2 ? "and you almost never work at night." : "and \(night)% at night."
        detail += sunset >= 3 ? "; \(sunset)% run on into sunset, \(nightClause)" : ", \(nightClause)"
        return WorkSentence(headline: headline, detail: detail)
    }

    // MARK: VoiceOver

    /// "Hours per week for 8 weeks: biggest week 12 Oct, 27 hours; usual week 18 hours 30 minutes".
    public var chartSummary: String {
        var text = "Hours per week for \(periodWords)"
        if isEmpty { return text + ": no sessions" }
        var parts: [String] = []
        if let big = biggestWeek {
            parts.append("biggest week \(Self.format(model.weeks[big], "d MMM", calendar)), \(HoursText.spoken(model.totals[big]).replacingOccurrences(of: " 0 minutes", with: ""))")
        }
        if let usual = usualWeek { parts.append("usual week \(HoursText.spoken(usual))") }
        if let partial = partialTotal { parts.append("this week so far \(HoursText.spoken(partial))") }
        if !parts.isEmpty { text += ": " + parts.joined(separator: "; ") }
        return text
    }

    /// The hour-of-day strip in words.
    public var stripSummary: String {
        guard let window = busiestWindow, let sentence = workSentence else { return "Hours by hour of day: no sessions" }
        let busy = "busiest from \(Self.phrase(window.start)) to \(Self.phrase((window.start + 5) % 24))"
        return "Hours by hour of day over \(periodWords): \(busy). \(sentence.headline) \(sentence.detail)".trimmingCharacters(in: .whitespaces)
    }

    // MARK: One row opened

    /// "About 10h 25m in a usual week; its biggest week was 12 Oct (11h 30m)." (the usual week is over the weeks the row had time).
    public func detailSentence(_ row: TrendRow) -> String {
        let withTime = row.seconds.filter { $0 > 0 }
        guard !withTime.isEmpty else { return "No time in these \(model.weeks.count) weeks." }
        let usual = withTime.reduce(0, +) / Double(withTime.count)
        var text = "About \(Self.about(usual, to: 300)) in a usual week"
        let full = Array(row.seconds.prefix(fullWeekCount))
        let pool = full.contains(where: { $0 > 0 }) ? full : row.seconds
        if let top = pool.max(), top > 0, let i = pool.firstIndex(of: top) {
            text += "; its biggest week was \(Self.format(model.weeks[i], "d MMM", calendar)) (\(HoursText.short(top)))"
        }
        return text + "."
    }

    /// "Projects · 8 weeks", "Tags · this quarter".
    public static func tableTitle(_ grouping: TrendGrouping, weeks: Int) -> String {
        (grouping == .project ? "Projects" : "Tags") + " · " + (weeks > 8 ? "this quarter" : "\(weeks) weeks")
    }

    /// "Click a project for its own tide and the weeks that made it."
    public static func tableFooter(_ grouping: TrendGrouping) -> String {
        "Click a \(grouping == .project ? "project" : "tag") for its own tide and the weeks that made it."
    }

    /// "over 8 weeks".
    public var overWords: String { "over \(periodWords)" }

    // MARK: Words

    /// "12 AM" style hour for hover: 0 is "12 AM", 12 is "12 PM".
    static func clock(_ hour: Int) -> String { "\(hour % 12 == 0 ? 12 : hour % 12) \(hour % 24 < 12 ? "AM" : "PM")" }

    /// An hour inside a sentence: "9 AM", "noon", "midnight".
    static func phrase(_ hour: Int) -> String {
        switch hour % 24 {
        case 0: "midnight"
        case 12: "noon"
        default: clock(hour % 24)
        }
    }

    /// Hours to the nearest `step` seconds, as "2h", "3h 40m" (time to the nearest 5 minutes when `step` is 300).
    static func about(_ seconds: TimeInterval, to step: TimeInterval) -> String {
        HoursText.short((seconds / step).rounded() * step)
    }

    static func wholeHours(_ seconds: TimeInterval) -> String { "\(Int((seconds / 3600).rounded()))h" }

    static func numberWord(_ n: Int) -> String {
        ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"][n]
    }

    public static func format(_ date: Date, _ pattern: String, _ calendar: Calendar) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = calendar
        f.timeZone = calendar.timeZone
        f.dateFormat = pattern
        return f.string(from: date)
    }
}
