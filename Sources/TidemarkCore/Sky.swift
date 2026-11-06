import Foundation

/// The four skies the water cards take on, by the Mac's local hour.
public enum SkyBand: String, CaseIterable, Sendable { case dawn, day, sunset, night }

public enum SkyTime {
    /// Dawn 5 to 8, day 8 to 17, sunset 17 to 20, night 20 to 5. An hour outside 0...23 wraps round the day.
    public static func band(hour: Int) -> SkyBand {
        let h = ((hour % 24) + 24) % 24
        switch h {
        case 5..<8: return .dawn
        case 8..<17: return .day
        case 17..<20: return .sunset
        default: return .night
        }
    }

    /// The band at `date` on `calendar`'s clock (its time zone).
    public static func band(at date: Date, calendar: Calendar) -> SkyBand {
        band(hour: calendar.component(.hour, from: date))
    }

    /// How many stars twinkle in the sky.
    public static func starCount(_ band: SkyBand) -> Int {
        switch band {
        case .night: 11
        case .sunset: 3
        case .dawn, .day: 0
        }
    }

    /// Dawn and day are the light faces (dark ink); sunset and night the dark ones.
    public static func isLight(_ band: SkyBand) -> Bool { band == .dawn || band == .day }
}

/// A small deterministic random source seeded by text, so a plan's stars and glitter stay put between redraws.
public struct SeededRandom {
    var state: UInt64

    public init(_ text: String) {
        state = text.utf8.reduce(0xCBF2_9CE4_8422_2325) { ($0 ^ UInt64($1)) &* 0x100_0000_01B3 }
    }

    public mutating func next() -> Double {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return Double((z ^ (z >> 31)) >> 11) / Double(1 << 53)
    }
}

public struct SkyStar: Equatable, Sendable {
    public var x: Double, y: Double, radius: Double
    /// Seconds for one twinkle, and where in it the star starts (0..<1).
    public var period: Double, phase: Double
}

public struct GlitterDash: Equatable, Sendable {
    /// Centre x, top y, width (1 pt tall), seconds per flicker and its start (0..<1).
    public var x: Double, y: Double, width: Double, period: Double, phase: Double
}

/// The sky's motion: every timing and curve in one place, as functions of time (seconds), so the app only draws.
public enum SkyMotion {
    // MARK: Timings (tune here)
    /// Idle redraws at most this often; working water redraws faster.
    public static let idleFPS = 8.0
    public static let workingFPS = 15.0
    /// Idle waves drift one period in this long (the front one, and the back one the other way).
    public static let idleFrontPeriod = 13.0
    public static let idleBackPeriod = 21.0
    /// The waves' height swings between these times its resting height, taking `swayHalf` each way.
    public static let swayLow = 0.85, swayHigh = 1.3, swayHalf = 6.0
    /// The sun's or moon's halo: scale and opacity, `haloHalf` seconds each way.
    public static let haloScale = (low: 0.92, high: 1.08), haloOpacity = (low: 0.7, high: 1.0), haloHalf = 6.0
    public static let twinkleOpacity = (low: 0.25, high: 1.0)
    public static let flickerOpacity = (low: 0.1, high: 0.7)
    /// The glint along the crest: one run per `glintPeriod`, spending `glintRun` of it travelling.
    public static let glintPeriod = 9.0, glintRun = 0.7, glintStart = -12.0
    /// A full plan's top edge and the red glow rising from under it, `Half` seconds each way.
    public static let brimOpacity = (low: 0.25, high: 0.95), brimHalf = 3.2
    public static let glowOpacity = (low: 0.55, high: 1.0), glowHalf = 4.5
    /// The one settled moment a still picture shows (renders and Reduce Motion): the glint mid-run, the sway above rest.
    public static let stillTime = 0.35 * glintPeriod

    /// The tide's crest glint: one run along the crest every `crestGlintPeriod`, first after `crestGlintDelay`.
    public static let crestGlintPeriod = 7.0, crestGlintDelay = 1.6
    /// A bubble's rise: how long one takes, from 2.2 s to 4.4 s by its `phase` seed (0..<1).
    public static let bubbleSeconds = (low: 2.2, high: 4.4)

    public struct Halo: Equatable, Sendable { public var scale: Double, opacity: Double }
    public struct Glint: Equatable, Sendable { public var x: Double, opacity: Double }
    public struct Bubble: Equatable, Sendable { public var rise: Double, opacity: Double }

    // MARK: Curves
    private static func fraction(_ x: Double) -> Double { x - x.rounded(.down) }
    /// Slow at both ends, like a CSS ease-in-out: 0 to 1 as `p` goes 0 to 1.
    private static func ease(_ p: Double) -> Double { 0.5 - 0.5 * cos(Double.pi * min(max(p, 0), 1)) }
    /// A value going `from` to `to` and back, `half` seconds each way, easing at each end; starts at `from`.
    private static func alternate(_ t: Double, half: Double, from: Double, to: Double) -> Double {
        from + (to - from) * (0.5 - 0.5 * cos(2 * Double.pi * t / (2 * half)))
    }
    /// A value going `from` to `to` and back once per `period`, `phase` of the way through at time 0.
    private static func cycle(_ t: Double, period: Double, phase: Double, from: Double, to: Double) -> Double {
        from + (to - from) * (0.5 - 0.5 * cos(2 * Double.pi * (t / period + phase)))
    }

    public static func frameInterval(working: Bool) -> Double { 1 / (working ? workingFPS : idleFPS) }

    public static func frontPhase(time: Double) -> Double { time / idleFrontPeriod }
    public static func backPhase(time: Double) -> Double { time / idleBackPeriod }

    /// How tall the waves stand (times their resting height) when idle.
    public static func sway(time: Double) -> Double { alternate(time, half: swayHalf, from: swayLow, to: swayHigh) }

    public static func halo(time: Double) -> Halo {
        Halo(scale: alternate(time, half: haloHalf, from: haloScale.low, to: haloScale.high),
             opacity: alternate(time, half: haloHalf, from: haloOpacity.low, to: haloOpacity.high))
    }

    public static func twinkle(time: Double, period: Double, phase: Double) -> Double {
        cycle(time, period: period, phase: phase, from: twinkleOpacity.low, to: twinkleOpacity.high)
    }

    public static func flicker(time: Double, period: Double, phase: Double) -> Double {
        cycle(time, period: period, phase: phase, from: flickerOpacity.low, to: flickerOpacity.high)
    }

    /// The glint's x (from `glintStart` to `travel`) and opacity `time` seconds in: it fades in over the first 15% of a
    /// run, holds, fades out from 55% to 70% as it reaches the end, then waits for the next.
    public static func glint(time: Double, travel: Double) -> Glint {
        let p = fraction(time / glintPeriod)
        let x = glintStart + (travel - glintStart) * ease(p / glintRun)
        let opacity: Double
        if p < 0.15 { opacity = 0.9 * ease(p / 0.15) }
        else if p < 0.55 { opacity = 0.9 }
        else if p < glintRun { opacity = 0.9 * (1 - ease((p - 0.55) / (glintRun - 0.55))) }
        else { opacity = 0 }
        return Glint(x: x, opacity: opacity)
    }

    /// The waves' height multiplier: the idle `sway` at rest, the working `chop` at full `rate` (0 still, 1 full).
    public static func waveHeight(sway: Double, chop: Double, rate: Double) -> Double {
        let r = min(max(rate, 0), 1)
        return sway * (1 - r) + chop * r
    }

    /// The glint along a crest `time` seconds in: `x` is how far along it (0 the left end, 1 the right) and `opacity` its
    /// brightness. It slides over the first 85% of the period (easing in and out), is bright from 8% to 70%, and waits.
    public static func crestGlint(time: Double) -> Glint {
        guard time >= crestGlintDelay else { return Glint(x: 0, opacity: 0) }
        let p = fraction((time - crestGlintDelay) / crestGlintPeriod)
        let opacity: Double
        if p < 0.08 { opacity = 0.9 * ease(p / 0.08) }
        else if p < 0.70 { opacity = 0.9 }
        else if p < 0.85 { opacity = 0.9 * (1 - ease((p - 0.70) / 0.15)) }
        else { opacity = 0 }
        return Glint(x: ease(p / 0.85), opacity: opacity)
    }

    /// A bubble `time` seconds in, repeating every `period` and `phase` (0..<1) of the way through at time 0: `rise` is how
    /// far up it has come (0 the foot, 1 the top, speeding up), `opacity` fades in to .75 by 15%, .5 at 85%, then out.
    public static func bubble(time: Double, period: Double, phase: Double) -> Bubble {
        let p = fraction(time / max(period, 0.001) + phase)
        let opacity: Double
        if p < 0.15 { opacity = 0.75 * p / 0.15 }
        else if p < 0.85 { opacity = 0.75 - 0.25 * (p - 0.15) / 0.70 }
        else { opacity = 0.5 * (1 - (p - 0.85) / 0.15) }
        return Bubble(rise: p * p, opacity: opacity)
    }

    public static func brim(time: Double) -> Double { alternate(time, half: brimHalf, from: brimOpacity.low, to: brimOpacity.high) }
    public static func redGlow(time: Double) -> Double { alternate(time, half: glowHalf, from: glowOpacity.low, to: glowOpacity.high) }

    // MARK: Layout
    /// `count` stars in the top of a card `width` wide, the same ones every time for a plan.
    public static func stars(plan: String, count: Int, width: Double) -> [SkyStar] {
        var rnd = SeededRandom(plan + "stars")
        return (0..<max(count, 0)).map { _ in
            let x = 6 + rnd.next() * (width - 34)
            let y = 3 + rnd.next() * 30
            let period = 2.5 + rnd.next() * 3
            let radius = 0.45 + rnd.next() * 0.6
            return SkyStar(x: x, y: y, radius: radius, period: period, phase: rnd.next())
        }
    }

    /// Where the sun's or moon's path on the water begins: 3 pt under the words.
    public static func glitterTop(wordsBottom: Double) -> Double { wordsBottom + 3 }

    /// Short dashes every 3.1 pt from `top` (or 3 pt under the water's `surface`, if lower) to the foot: wider the deeper
    /// they are, jittered round `orbX`.
    public static func glitter(plan: String, orbX: Double, top: Double, surface: Double, height: Double) -> [GlitterDash] {
        var rnd = SeededRandom(plan + "glitter")
        var dashes: [GlitterDash] = []
        var y = max(surface + 3, top)
        while y < height - 1 {
            let depth = (y - surface) / max(1, height - surface)
            let width = (2 + depth * 9) * (0.5 + rnd.next() * 0.8)
            let period = 1.2 + rnd.next() * 1.6
            let x = orbX + (rnd.next() - 0.5) * 7
            let jitter = (rnd.next() - 0.5) * 1.2
            dashes.append(GlitterDash(x: x, y: y + jitter, width: width, period: period, phase: rnd.next()))
            y += 3.1
        }
        return dashes
    }
}
