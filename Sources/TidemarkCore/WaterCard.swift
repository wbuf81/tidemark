import Foundation

/// One of a plan's two limits, for the widget's "Big number" and "Water shows" choices.
public enum WidgetLimit: String, CaseIterable, Sendable {
    case fiveHours, week

    public var other: WidgetLimit { self == .fiveHours ? .week : .fiveHours }
    public var label: String { self == .fiveHours ? "5 hours" : "Week" }
}

/// How the widget's water cards share the width and the height, in points at text size 1.
public enum WaterLayout {
    /// The clear desktop between two cards.
    public static let gap = 8.0
    /// A card narrower than this is the compact form.
    public static let compactBelow = 100.0

    /// What each of `count` cards gets of `total` points once the gaps are taken out.
    public static func cardWidth(total: Double, count: Int) -> Double {
        let n = Double(max(count, 1))
        return (total - gap * (n - 1)) / n
    }

    public static func isCompact(cardWidth: Double) -> Bool { cardWidth < compactBelow }

    /// Under 73 pt the name row (11 + 9 pt padding, the 8 pt shape and its 5 pt gap) leaves less than 40 pt for the
    /// name, too little for a few letters and "…": the card shows the name's first letter alone.
    public static func nameInitialOnly(cardWidth: Double) -> Bool { cardWidth < 73 }

    /// What a height keeps. Every card in a row uses the same one.
    public struct Fit: Equatable, Sendable {
        /// The row under the numbers: the big number's own reset ("5h ↺ 4:20pm").
        public var bottomRow: Bool
        /// The reset line under the right block's percent ("↺ Fri 4 AM").
        public var rightReset: Bool
        /// The compact form's line for the other limit ("7d 58%").
        public var otherLine: Bool
        /// The big number's type size.
        public var bigSize: Double

        /// How far down the text reaches: the name row (7 + 14), 2 pt, the numbers row, then (full) 1 pt and the
        /// 11 pt bottom row, or (compact) the same for its other-limit line.
        public func contentHeight(compact: Bool) -> Double {
            let base = 7 + 14 + 2 + bigSize
            if compact { return base + (otherLine ? 1 + 11 : 0) }
            return base + (bottomRow ? 1 + 11 : 0)
        }
    }

    /// The full card needs about 72 pt. Shorter: the bottom row goes first, then the right block's reset (and the
    /// big number steps down a size). The compact form drops its other-limit line.
    public static func fit(room: Double, compact: Bool) -> Fit {
        if compact { return Fit(bottomRow: false, rightReset: false, otherLine: room >= 70, bigSize: 24) }
        if room >= 72 { return Fit(bottomRow: true, rightReset: true, otherLine: true, bigSize: 24) }
        if room >= 58 { return Fit(bottomRow: false, rightReset: true, otherLine: true, bigSize: 24) }
        return Fit(bottomRow: false, rightReset: false, otherLine: true, bigSize: 20)
    }

    /// The details card's header: the full card at the 5 hours' 40 pt number, nothing dropped (it is 132 pt tall).
    public static let headerFit = Fit(bottomRow: true, rightReset: true, otherLine: true, bigSize: 40)

    /// How far the front wave's crest and trough sit past the surface at full, so 100% reaches the top edge at
    /// every point of the wave (the card's rounded shape clips what rises above it).
    public static let fullBleed = 4.0

    /// The water's surface from the card's top: the foot at 0% (no water), past the top edge at 100%.
    public static func surface(height: Double, used: Double) -> Double {
        let level = min(max(used / 100, 0), 1)
        return (1 - level) * height - level * fullBleed
    }

    /// The % the water stands at: the week, or the 5 hours (full while the week is out).
    public static func waterLevel(shows: WidgetLimit, five: Double, week: Double) -> Double {
        switch shows {
        case .week: week
        case .fiveHours: week >= 100 ? 100 : five
        }
    }

    /// The label before a limit's percent.
    public static func label(_ limit: WidgetLimit) -> String { limit == .fiveHours ? "5h" : "7d" }

    /// Three digits ("100%") leave the right block no room for a time with its day; the side strip's cards are narrow
    /// enough that the week's reset is always the day alone.
    public static func dayOnly(bigPercent: Int, strip: Bool = false) -> Bool { strip || bigPercent >= 100 }

    /// A strip card's height: the full card's 82 pt, or the compact card's 74.
    public static func stripCardHeight(compact: Bool) -> Double { compact ? 74 : 82 }

    /// The big number reads "Out" when it is the 5 hours and the week is out (nothing to count down).
    public static func bigReadsOut(big: WidgetLimit, weekOut: Bool) -> Bool { big == .fiveHours && weekOut }

    /// "↺ Fri 4 AM", or "↺ Fri" with `dayOnly`; nil when the week has not started (no reset known).
    public static func weekReset(reset: Date?, now: Date, formatting: Formatting, dayOnly: Bool) -> String? {
        reset.map { "↺ " + (dayOnly ? formatting.day($0, now: now) : formatting.dayTime($0, now: now)) }
    }

    /// The row under the numbers: the big limit's own reset, "5h ↺ 4:20pm" or "7d ↺ Fri 4 AM". `fiveNote` is the
    /// 5-hour glance note. Nil while the week is out (the right block says it) or without a week reset.
    public static func bottomRow(big: WidgetLimit, weekOut: Bool, fiveNote: String, weekReset: Date?, now: Date,
                                 formatting: Formatting) -> String? {
        guard !weekOut else { return nil }
        switch big {
        case .fiveHours: return "5h " + fiveNote
        case .week: return weekResetLine(reset: weekReset, now: now, formatting: formatting)
        }
    }

    /// The right block's second line: the other limit's reset. The week's drops to its day with `dayOnly`.
    public static func rightReset(big: WidgetLimit, fiveNote: String, weekReset: Date?, now: Date,
                                  formatting: Formatting, dayOnly: Bool) -> String? {
        switch big {
        case .fiveHours: self.weekReset(reset: weekReset, now: now, formatting: formatting, dayOnly: dayOnly)
        case .week: fiveNote
        }
    }

    /// Light rays in the water: about one per 64 pt of card where the water is under 40 pt deep, else one per 46.
    public static func rayCount(width: Double, depth: Double) -> Int {
        max(2, Int(width / (depth < 40 ? 64 : 46)))
    }

    /// "7d ↺ Fri 4 AM"; nil when the week has not started (no reset known).
    public static func weekResetLine(reset: Date?, now: Date, formatting: Formatting) -> String? {
        reset.map { "7d ↺ \(formatting.dayTime($0, now: now))" }
    }
}

/// The water's motion: every timing in one place, and the maths of each motion as a function of time.
public enum WaterMotion {
    // MARK: Timings (tune here)
    /// The big number counts old to new over this long, easing out.
    public static let countDuration = 1.2
    /// The level's spring: how long one swing takes, and how damped it is (below 1 overshoots).
    public static let springResponse = 1.4
    public static let springDamping = 0.6
    /// The waves swell to this many times their height on a new reading and settle over `sloshDuration`.
    public static let sloshPeak = 2.6
    public static let sloshDuration = 2.0
    /// The one-off burst of bubbles on a new reading: how many, how long each takes to rise, and the spread of starts.
    public static let burstCount = 4
    public static let burstRise = 1.0
    public static let burstSpread = 0.3
    /// Drift, ray breathing and bubbles ease in or out over this long when Claude Code starts or stops on the plan.
    public static let easeDuration = 0.5
    /// Choppy water while Claude Code works: both waves' height swings between `chopLow` and `chopHigh` times its
    /// resting height and back, easing at each end, once per `chopCycle` (1.1 s each way). The front wave drifts one
    /// period per `workingFrontPeriod`, the back one per `workingBackPeriod`. The notch's tiny glass bobs by
    /// `notchBobRange` pt either way on the same cycle.
    public static let chopLow = 0.9
    public static let chopHigh = 2.4
    public static let chopCycle = 2.2
    public static let workingFrontPeriod = 2.2
    public static let workingBackPeriod = 3.4
    public static let notchBobRange = 1.0
    /// How long a one-off motion keeps the clock running: the longest of the above, with a little over.
    public static let eventDuration = 2.3


    /// A new reading moves the water only when the whole percent changed (or there was no earlier reading).
    public static func changed(from old: Double?, to new: Double) -> Bool {
        guard let old else { return true }
        return Int(old.rounded()) != Int(new.rounded())
    }

    /// The number shown `elapsed` seconds into a count: every whole value from `from` to `to`, fast then slowing.
    public static func count(from: Int, to: Int, elapsed: Double) -> Int {
        guard from != to else { return to }
        let p = min(max(elapsed / countDuration, 0), 1)
        let eased = 1 - pow(1 - p, 3)
        return from + Int((Double(to - from) * eased).rounded())
    }

    /// A damped spring from 0 to 1 (it overshoots a little before it settles).
    public static func spring(_ t: Double) -> Double {
        guard t > 0 else { return 0 }
        let z = springDamping, w = 2 * Double.pi / springResponse
        let wd = w * (1 - z * z).squareRoot()
        return 1 - exp(-z * w * t) * (cos(wd * t) + z / (1 - z * z).squareRoot() * sin(wd * t))
    }

    /// The waves' height multiplier `t` seconds after a new reading: `sloshPeak` at once, a damped wobble to 1.
    public static func slosh(_ t: Double) -> Double {
        guard t < sloshDuration else { return 1 }
        return 1 + (sloshPeak - 1) * exp(-3 * max(t, 0)) * cos(2 * Double.pi * 0.8 * max(t, 0))
    }

    /// How fast the drift runs (0 still, 1 full) `elapsed` seconds after Claude Code started or stopped on the plan.
    public static func rate(startRate: Double, active: Bool, elapsed: Double) -> Double {
        active ? min(startRate + elapsed / easeDuration, 1) : max(startRate - elapsed / easeDuration, 0)
    }

    /// The drift's own clock, in seconds of full-speed drift: it runs at `rate`, so the waves speed up or coast
    /// to a stop without jumping.
    public static func driftClock(base: Double, startRate i0: Double, active: Bool, elapsed s: Double) -> Double {
        let e = easeDuration
        let d = active ? (1 - i0) * e : i0 * e
        if active {
            return s < d ? base + i0 * s + s * s / (2 * e) : base + i0 * d + d * d / (2 * e) + (s - d)
        }
        let t = min(s, d)
        return base + i0 * t - t * t / (2 * e)
    }

    /// The waves' height multiplier `clock` seconds into the drift while Claude Code works: `chopLow` at 0, up to
    /// `chopHigh` half a cycle later, back again; ease-in-out (a cosine) so it lingers at each end.
    public static func chop(clock: Double) -> Double {
        let u = clock / chopCycle
        let phase = u - u.rounded(.down)
        let swing = 0.5 - 0.5 * cos(2 * Double.pi * phase)
        return chopLow + (chopHigh - chopLow) * swing
    }

    /// The chop as the waves use it: 1 (today's height) while the drift is still, the full `chop` at full `rate`,
    /// gliding between while the drift eases in or out.
    public static func amplitudeFactor(clock: Double, rate: Double) -> Double {
        1 + (chop(clock: clock) - 1) * min(max(rate, 0), 1)
    }

    /// How far round its period each wave has drifted (periods; the fraction is the offset) at drift `clock`.
    /// The clock runs at `rate`, so starting and stopping glide without a jump.
    public static func frontPhase(clock: Double) -> Double { clock / workingFrontPeriod }
    public static func backPhase(clock: Double) -> Double { clock / workingBackPeriod }

    /// One still picture of the working motion: the drift clock and its speed (0 still, 1 full) at `elapsed`
    /// seconds after Claude Code started on the plan, with it stopping `stopAfter` seconds in (nil: never).
    /// Renders use it to draw a card mid-motion without a running clock.
    public struct WorkingFrame: Equatable, Sendable {
        public var clock: Double
        public var rate: Double
        /// Seconds into working, for the notch glass's bob.
        public var time: Double
    }

    public static func workingFrame(elapsed: Double, stopAfter: Double? = nil) -> WorkingFrame {
        guard elapsed > 0 else { return WorkingFrame(clock: 0, rate: 0, time: 0) }
        let runFor = min(elapsed, stopAfter ?? elapsed)
        let clock = driftClock(base: 0, startRate: 0, active: true, elapsed: runFor)
        let rate = self.rate(startRate: 0, active: true, elapsed: runFor)
        guard let stop = stopAfter, elapsed > stop else { return WorkingFrame(clock: clock, rate: rate, time: elapsed) }
        let after = elapsed - stop
        return WorkingFrame(clock: driftClock(base: clock, startRate: rate, active: false, elapsed: after),
                            rate: self.rate(startRate: rate, active: false, elapsed: after), time: elapsed)
    }

    /// How far the notch glass's surface sits from its level `time` seconds into working (negative is up).
    public static func notchBob(time: Double) -> Double {
        notchBobRange * sin(2 * Double.pi * time / chopCycle)
    }
}
