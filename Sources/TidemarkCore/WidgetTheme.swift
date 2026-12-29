import Foundation

/// What the cards are drawn as. Water is the default and the only one that follows the time of day; the others are
/// little scenes that are always dark, each with its own way of showing how full a limit is.
public enum WidgetTheme: String, CaseIterable, Sendable {
    case water
    /// Tokyo, 1999: an elevated train line is the level, the city lit below it and dark above.
    case tokyo
    /// A planet's horizon rises.
    case orbit
    /// A cloud of glowing gas gathers from the foot.
    case nebula
    /// A neon grid's horizon climbs.
    case drive
    /// Blocks pile up.
    case blocks

    public var label: String {
        switch self {
        case .water: "Water"
        case .tokyo: "Tokyo 99"
        case .orbit: "Low orbit"
        case .nebula: "Nebula"
        case .drive: "Night drive"
        case .blocks: "Falling blocks"
        }
    }

    /// Drawn as a scene rather than as water.
    public var isScene: Bool { self != .water }

    /// The menu's and Settings' name for which limit the level shows.
    public var levelTitle: String { isScene ? "Level shows" : "Water shows" }
}

/// How a card's words are set.
public enum CardLayout: String, CaseIterable, Sendable {
    /// One big number, chosen by Big number, with the other limit small beside it.
    case classic
    /// The week big, whether it will last, and the 5 hours as a slim bar.
    case weekFirst

    public var label: String { self == .classic ? "Classic" : "Week first" }

    /// The limits a card shows: week first is always about the week, whatever Big number and Water shows were left at.
    public func limits(big: WidgetLimit, shows: WidgetLimit) -> (big: WidgetLimit, shows: WidgetLimit) {
        self == .weekFirst ? (.week, .week) : (big, shows)
    }
}

/// The week-first card's pill: which of several plans to use now.
public enum CardTag: Equatable, Sendable {
    /// Move Claude Code to this plan. The same advice the notification gives, so the two never disagree.
    case switchTo
    /// Claude Code is on this plan and it is the right one.
    case using

    public var label: String { self == .switchTo ? "Switch" : "Using" }

    /// What VoiceOver says for it, with a leading space.
    public var words: String {
        self == .switchTo ? " Move Claude Code to this plan." : " Claude Code is on this plan, the right one now."
    }

    /// `advised` is the switch advice's target, `best` the plan the switch rules pick. Nothing to choose with one plan.
    public static func of(org: String, plans: Int, claudeCodeOrg: String?, advised: String?, best: String?) -> CardTag? {
        guard plans > 1 else { return nil }
        if let advised { return advised == org ? .switchTo : nil }
        return best == org && claudeCodeOrg == org ? .using : nil
    }
}

/// The week-first card's words, worked out from the readings.
public struct WeekFirstCard: Equatable, Sendable {
    public enum Tone: Equatable, Sendable { case plain, good, warn, bad }

    /// The 5 hours' bar: how full (0...1), what stands at its end, and whether it is nearly full.
    public struct FiveBar: Equatable, Sendable {
        public var fraction: Double
        public var text: String
        public var hot: Bool
    }

    /// "81" (a percent sign follows), or "Out".
    public var big: String
    public var isOut: Bool
    /// "9% spare", "34% over", "On pace", "Week gone"; nil on an old reading, which can't say.
    public var verdict: String?
    public var tone: Tone
    /// "↺ Fri 4am", or "Out Thu 10am" when it will not last; nil without either.
    public var when: String?
    /// The same with the day alone, for a narrow card: "↺ Fri", "Out Thu".
    public var whenDay: String?
    public var whenTone: Tone
    /// Nil while the week is out: the 5 hours don't matter then.
    public var five: FiveBar?
    /// "Back Sun 9am" while the week is out.
    public var back: String?

    /// `runsOut` is when the week runs out at the present pace, if before its reset. `hotFrom` is the 5-hour % the switch
    /// rules stop using a plan at.
    public static func make(week: Double, five: Double, weekReset: Date?, fiveReset: Date?, runsOut: Date?, hotFrom: Double,
                            old: Bool, now: Date, formatting: Formatting) -> WeekFirstCard {
        let whole = Int(week.rounded())
        if week >= 100 {
            let back = weekReset.map { "Back " + formatting.cardTime($0, now: now) }
            return WeekFirstCard(big: "Out", isOut: true, verdict: old ? nil : "Week gone", tone: .bad,
                                 when: weekReset.map { "↺ " + formatting.cardTime($0, now: now) },
                                 whenDay: weekReset.map { "↺ " + formatting.cardDay($0, now: now) }, whenTone: .plain, five: nil, back: back)
        }
        let early = old ? nil : runsOut
        var verdict: String?
        var tone = Tone.plain
        if !old {
            if let pace = PaceMarkLayout.evenPace(shows: .week, weekReset: weekReset, fiveReset: nil, now: now) {
                let gap = Int((pace - week).rounded())
                verdict = gap == 0 ? "On pace" : gap > 0 ? "\(gap)% spare" : "\(-gap)% over"
                tone = early != nil ? .warn : gap >= 0 ? .good : .plain
            } else {
                verdict = "Not started"
            }
        }
        let when = early.map { "Out " + formatting.cardTime($0, now: now) } ?? weekReset.map { "↺ " + formatting.cardTime($0, now: now) }
        let whenDay = early.map { "Out " + formatting.cardDay($0, now: now) } ?? weekReset.map { "↺ " + formatting.cardDay($0, now: now) }
        let hot = !old && five >= hotFrom
        let text = hot ? fiveReset.map { "↺ " + formatting.cardTime($0, now: now) } : nil
        return WeekFirstCard(big: "\(whole)", isOut: false, verdict: verdict, tone: tone, when: when, whenDay: whenDay, whenTone: early == nil ? .plain : .warn,
                             five: FiveBar(fraction: min(max(five / 100, 0), 1), text: text ?? "\(Int(five.rounded()))%", hot: hot), back: nil)
    }

    /// What a height keeps, in points at text size 1.
    public struct Fit: Equatable, Sendable {
        /// The 5 hours as their own row under the numbers; without room, a line on the right in place of the reset.
        public var fiveRow: Bool
        public var bigSize: Double
    }

    public static func fit(room: Double) -> Fit {
        room >= 66 ? Fit(fiveRow: true, bigSize: 25) : Fit(fiveRow: false, bigSize: room >= 48 ? 24 : 18)
    }
}

extension Formatting {
    /// `cardTime` with the day alone: "6:05pm" today, "Fri", "5 Jan".
    public func cardDay(_ date: Date, now: Date) -> String {
        cardTime(date, now: now).split(separator: " ").count == 2 && !cardTime(date, now: now).first!.isNumber ? weekday(date) : cardTime(date, now: now)
    }

    /// The card's short time: "6:05pm" today, "Fri 4am" within five days, "5 Jan" from six.
    public func cardTime(_ date: Date, now: Date) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return shortTime(date) }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date)).day ?? 0
        return abs(days) >= Self.datedFromDays ? monthDay(date) : "\(weekday(date)) \(shortTime(date))"
    }
}

/// A scene's clock and numbers. Scenes are drawn 82 units tall whatever the card's size, so only their width varies.
public enum SceneMotion {
    public static let height = 82.0
    /// Redraws a second: at rest, and while Claude Code works.
    public static let idleFPS = 10.0
    public static let workingFPS = 20.0
    /// How many times faster a scene runs while Claude Code works.
    public static let workingSpeed = 3.0
    /// The moment a still picture shows.
    public static let stillPhase = 23.0

    public static func frameInterval(working: Bool) -> Double { 1 / (working ? workingFPS : idleFPS) }

    /// How far a scene has run: `time` (seconds) at rest, plus what working added by `clock` (seconds of work). It starts
    /// again each day, so its noise stays precise. `idle` off leaves only the working part.
    public static func phase(time: Double?, clock: Double, idle: Bool) -> Double {
        let base = idle ? time.map { $0.truncatingRemainder(dividingBy: 86_400) } ?? stillPhase : stillPhase
        return base + clock * (idle ? workingSpeed - 1 : workingSpeed)
    }

    /// Repeatable noise in 0..<1 for a whole or fractional `n`.
    public static func noise(_ n: Double) -> Double {
        let x = sin(n * 127.1 + 311.7) * 43758.5453
        return x - x.rounded(.down)
    }

    /// The level's height from the scene's top, matching `WaterLayout.surface` on a card `cardHeight` tall.
    public static func level(cardHeight: Double, used: Double) -> Double {
        WaterLayout.surface(height: cardHeight, used: used) * height / max(cardHeight, 1)
    }
}
