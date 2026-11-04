import Foundation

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
        /// The "7d ↺ Fri 4 AM" row under the numbers.
        public var weekRow: Bool
        /// The 5-hour reset line under the 5-hour %.
        public var fiveReset: Bool
        /// The compact form's "5h 34%" line.
        public var fiveLine: Bool
        /// The big week % type size.
        public var bigSize: Double
        /// Where the water band starts, from the card's top.
        public var bandTop: Double

        /// The water's depth in a card `room` points tall: what the text leaves, down to none.
        public func water(room: Double) -> Double { max(room - bandTop, 0) }

        /// How far down the text reaches: the name row (7 + 14), 2 pt, the numbers row, then (full) 1 pt and the
        /// 11 pt week row, or (compact) the same for its 5-hour line.
        public func contentHeight(compact: Bool) -> Double {
            let base = 7 + 14 + 2 + bigSize
            if compact { return base + (fiveLine ? 1 + 11 : 0) }
            return base + (weekRow ? 1 + 11 : 0)
        }
    }

    /// The full card needs about 72 pt. Shorter: the week row goes first, then the 5-hour reset (and the big
    /// number steps down a size); the water takes what is left. The compact form drops its 5-hour line last.
    public static func fit(room: Double, compact: Bool) -> Fit {
        if compact {
            if room >= 70 { return Fit(weekRow: false, fiveReset: false, fiveLine: true, bigSize: 24, bandTop: 62) }
            return Fit(weekRow: false, fiveReset: false, fiveLine: false, bigSize: 24, bandTop: 50)
        }
        if room >= 72 { return Fit(weekRow: true, fiveReset: true, fiveLine: true, bigSize: 24, bandTop: 62) }
        if room >= 58 { return Fit(weekRow: false, fiveReset: true, fiveLine: true, bigSize: 24, bandTop: 50) }
        return Fit(weekRow: false, fiveReset: false, fiveLine: true, bigSize: 20, bandTop: 46)
    }

    /// The water's surface from the card's top: the band's foot at 0% (no water), its top at 100%.
    public static func surface(bandTop: Double, height: Double, used: Double) -> Double {
        let level = min(max(used / 100, 0), 1)
        return bandTop + (1 - level) * (height - bandTop)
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

    /// A wave's height and how far it sits above the surface, kept under the band's top: its crest
    /// (the lift plus half the swing) never rises above `bandTop`, so the water never splashes into the text.
    public static func wave(amp: Double, lift: Double, multiplier: Double, surface: Double, bandTop: Double)
        -> (amp: Double, lift: Double) {
        let room = max(surface - bandTop, 0)
        let l = min(lift, room)
        return (min(amp * multiplier, 2 * (room - l)), l)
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
}
