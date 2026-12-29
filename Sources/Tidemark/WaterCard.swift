import AppKit
import SwiftUI
import TidemarkCore

private func hx(_ value: UInt32, _ alpha: Double = 1) -> Color {
    Color(.sRGB, red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255,
          blue: Double(value & 0xFF) / 255, opacity: alpha)
}

/// The water card's colours (the round 12 mockup's `W12PAL` and card face), light and dark.
struct WaterPalette {
    let faceTop, faceBottom, border, highlight, fg, dim, redInk: Color
    let top, mid, bottom, back, glow, crest: Color
    let backOpacity: Double
    let amber, red: Color
    let stateGlow: Double
    /// The sky's middle colour (the face then runs top, mid at 55%, bottom), and the band this palette is for.
    var faceMid: Color? = nil
    var band: SkyBand? = nil
    var isLight = false

    var faceGradient: Gradient {
        guard let faceMid else { return Gradient(colors: [faceTop, faceBottom]) }
        return Gradient(stops: [.init(color: faceTop, location: 0), .init(color: faceMid, location: 0.55), .init(color: faceBottom, location: 1)])
    }

    static let dark = WaterPalette(
        faceTop: hx(0x181E2C), faceBottom: hx(0x0D121B), border: .white.opacity(0.11), highlight: .white.opacity(0.07),
        fg: hx(0xF3F6FB), dim: hx(0xE2E8F4, 0.62), redInk: hx(0xFF8E7E),
        top: hx(0x7FCCFF), mid: hx(0x3C8FF3), bottom: hx(0x2140BE), back: hx(0xA3D0FF), glow: hx(0x77A2FF), crest: hx(0xEAF7FF),
        backOpacity: 0.30, amber: hx(0xF5A524), red: hx(0xF2584A), stateGlow: 0.20)
    static let light = WaterPalette(
        faceTop: hx(0xFFFFFF), faceBottom: hx(0xF0F4F8), border: hx(0x0F172A, 0.08), highlight: .white,
        fg: hx(0x0B1220), dim: hx(0x566172), redInk: hx(0xB83A2E),
        // Deeper than the mockup's #A9DEFF top: white words sit on this water, and the pale top left them at about 1.6:1.
        top: hx(0x5AA8F5), mid: hx(0x3A86EE), bottom: hx(0x2A5FD8), back: hx(0xBFE1FF), glow: hx(0xA4C6FF), crest: .white,
        backOpacity: 0.55, amber: hx(0xF0A020), red: hx(0xE5483A), stateGlow: 0.13, isLight: true)

    static func `for`(_ scheme: ColorScheme) -> WaterPalette { scheme == .dark ? .dark : .light }

    // The round 20 mockup's `W20` (the sky, the ink) and `W12PAL` (the water) for each band.
    private static let lightEdge = (border: hx(0x0F172A, 0.08), highlight: Color.white)
    private static let darkEdge = (border: Color.white.opacity(0.11), highlight: Color.white.opacity(0.07))

    static let dawn = WaterPalette(
        faceTop: hx(0xF2C3C3), faceBottom: hx(0xFFE8CF), border: lightEdge.border, highlight: lightEdge.highlight,
        fg: hx(0x2B1F2C), dim: hx(0x3E2C3C, 0.72), redInk: hx(0xB83A2E),
        top: hx(0x7FA6E6), mid: hx(0x5585D8), bottom: hx(0x3459BC), back: hx(0xFFD7C4), glow: hx(0xFFC2A8), crest: hx(0xFFF2E8),
        backOpacity: 0.5, amber: hx(0xF0A020), red: hx(0xE5483A), stateGlow: 0.15, faceMid: hx(0xFADBCB), band: .dawn)
    static let day = WaterPalette(
        faceTop: hx(0x98C8FF), faceBottom: hx(0xE3F1FF), border: lightEdge.border, highlight: lightEdge.highlight,
        fg: hx(0x0B1220), dim: hx(0x43506A), redInk: hx(0xB83A2E),
        top: hx(0x5AA8F5), mid: hx(0x3A86EE), bottom: hx(0x2A5FD8), back: hx(0xBFE1FF), glow: hx(0xA4C6FF), crest: .white,
        backOpacity: 0.55, amber: hx(0xF0A020), red: hx(0xE5483A), stateGlow: 0.13, faceMid: hx(0xC9E5FF), band: .day)
    static let sunset = WaterPalette(
        faceTop: hx(0x352B6A), faceBottom: hx(0xEE8A5C), border: darkEdge.border, highlight: darkEdge.highlight,
        fg: hx(0xFFF4EC), dim: hx(0xFFEADE, 0.8), redInk: hx(0xFF8E7E),
        top: hx(0xC2717F), mid: hx(0x7550A6), bottom: hx(0x2B3590), back: hx(0xFFB088), glow: hx(0xFF946A), crest: hx(0xFFE1CC),
        backOpacity: 0.42, amber: hx(0xF5A524), red: hx(0xF2584A), stateGlow: 0.2, faceMid: hx(0x9C4C7C), band: .sunset)
    static let night = WaterPalette(
        faceTop: hx(0x04060F), faceBottom: hx(0x18214B), border: darkEdge.border, highlight: darkEdge.highlight,
        fg: hx(0xEEF2FF), dim: hx(0xDCE2FF, 0.68), redInk: hx(0xFF8E7E),
        top: hx(0x3D61B6), mid: hx(0x21408C), bottom: hx(0x0C1B52), back: hx(0x7E9FE6), glow: hx(0x5C7FE0), crest: hx(0xD3DEFF),
        backOpacity: 0.3, amber: hx(0xF5A524), red: hx(0xF2584A), stateGlow: 0.2, faceMid: hx(0x0C1330), band: .night)

    static func sky(_ band: SkyBand) -> WaterPalette {
        switch band {
        case .dawn: dawn
        case .day: day
        case .sunset: sunset
        case .night: night
        }
    }

    /// The palette a card draws in: the sky's when it follows the time, else the theme's (the notch's always dark).
    static func card(sky: SkyBand?, scheme: ColorScheme, dark: Bool = false, theme: WidgetTheme = .water) -> WaterPalette {
        if theme.isScene { return .scene(theme) }
        return sky.map { WaterPalette.sky($0) } ?? .for(dark ? .dark : scheme)
    }
}

/// The sun or moon: where it sits (points from the card's right edge, and down), its size, its colour and its halo's.
struct SkyOrb {
    let fromRight: Double, y: Double, radius: Double
    let color: Color, glow: Color

    static func of(_ band: SkyBand) -> SkyOrb {
        switch band {
        case .dawn: SkyOrb(fromRight: 17, y: 17, radius: 6, color: hx(0xFFD49E), glow: hx(0xFFB48A))
        case .day: SkyOrb(fromRight: 15, y: 11, radius: 5, color: hx(0xFFF8DC), glow: hx(0xFFFFFF))
        case .sunset: SkyOrb(fromRight: 18, y: 19, radius: 7, color: hx(0xFFB36E), glow: hx(0xFF8650))
        case .night: SkyOrb(fromRight: 15, y: 12, radius: 5, color: hx(0xF3EFDF), glow: hx(0xC9D6FF))
        }
    }
}

/// Where a render says the clock is, for the pictures only: nil (the app) reads the Mac's clock.
private struct RenderSkyBandKey: EnvironmentKey {
    static let defaultValue: SkyBand? = nil
}

extension EnvironmentValues {
    var renderSkyBand: SkyBand? {
        get { self[RenderSkyBandKey.self] }
        set { self[RenderSkyBandKey.self] = newValue }
    }
}

enum SkyBands {
    /// The band a card draws, or nil when the sky is off: the render's, else `now` on the Mac's own clock.
    static func current(on: Bool, now: Date, render: SkyBand?) -> SkyBand? {
        on ? (render ?? SkyTime.band(at: now, calendar: .current)) : nil
    }
}

/// The sun or moon with its halo, and the stars, drawn in a card's own points (the context already scaled).
enum SkyDrawing {
    static func draw(_ ctx: inout GraphicsContext, band: SkyBand, plan: String, width w: CGFloat, time: Double) {
        let orb = SkyOrb.of(band)
        for star in SkyMotion.stars(plan: plan, count: SkyTime.starCount(band), width: Double(w)) {
            let r = CGFloat(star.radius)
            let rect = CGRect(x: CGFloat(star.x) - r, y: CGFloat(star.y) - r, width: r * 2, height: r * 2)
            ctx.fill(Path(ellipseIn: rect), with: .color(.white.opacity(SkyMotion.twinkle(time: time, period: star.period, phase: star.phase))))
        }
        let x = w - CGFloat(orb.fromRight), y = CGFloat(orb.y), r = CGFloat(orb.radius)
        let halo = SkyMotion.halo(time: time)
        var h = ctx
        h.translateBy(x: x, y: y)
        h.scaleBy(x: CGFloat(halo.scale), y: CGFloat(halo.scale))
        h.opacity = halo.opacity
        let reach = r * 3.2
        h.fill(Path(ellipseIn: CGRect(x: -reach, y: -reach, width: reach * 2, height: reach * 2)),
               with: .radialGradient(Gradient(colors: [orb.glow.opacity(0.75), orb.glow.opacity(0)]), center: .zero, startRadius: 0, endRadius: reach))
        ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(orb.color))
        if band == .night {   // a crescent: the moon with the sky's colour over one side
            let c = r - 0.3
            ctx.fill(Path(ellipseIn: CGRect(x: x + 2.2 - c, y: y - 1.4 - c, width: c * 2, height: c * 2)), with: .color(hx(0x060918)))
        }
    }
}

/// The sky for a card that has no water of its own (the limits-off cards): its sun or moon and stars, still or gently
/// moving.
struct SkyLayerView: View {
    let band: SkyBand
    let plan: String
    let k: CGFloat
    /// The card's window is on screen and gentle motion is on.
    let moves: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.renderStyle) private var renderStyle
    @Environment(\.skyMotion) private var skyMotion

    var body: some View {
        if moves, !reduceMotion, renderStyle == .live {
            if skyMotion.ambient {
                AmbientTimeline { time in sky(time: time) }
            } else {
                TimelineView(.animation(minimumInterval: SkyMotion.frameInterval(working: false))) { context in
                    sky(time: context.date.timeIntervalSinceReferenceDate)
                }
            }
        } else {
            sky(time: SkyMotion.stillTime)
        }
    }

    private func sky(time: Double) -> some View {
        Canvas { ctx, size in
            var c = ctx
            c.scaleBy(x: k, y: k)
            SkyDrawing.draw(&c, band: band, plan: plan, width: size.width / k, time: time)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16 * k, style: .continuous))
        .accessibilityHidden(true)
    }
}

/// The card's face: a rounded tile with its border and a 1 pt highlight along the top. Corner radius 16 at size 1
/// (22 for the details card's own face).
struct WaterFace: View {
    let k: CGFloat
    var radius: CGFloat = 16
    /// Draw in the dark face whatever the theme is (the notch is always black).
    var dark = false
    /// The sky's band when the card follows the time of day: its face replaces the plain one.
    var sky: SkyBand? = nil
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = WaterPalette.card(sky: sky, scheme: scheme, dark: dark)
        let shape = RoundedRectangle(cornerRadius: radius * k, style: .continuous)
        shape.fill(LinearGradient(gradient: p.faceGradient, startPoint: .top, endPoint: .bottom))
            .overlay(shape.strokeBorder(LinearGradient(colors: [p.highlight, .clear], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.2)),
                                        lineWidth: 1).padding(1))
            .overlay(shape.strokeBorder(p.border, lineWidth: 1))
    }
}

// MARK: Motion state

/// Everything one card's water needs to know about a change in time. A plain value: the drawing closure
/// reads a copy, never the driver.
struct WaterState: Equatable {
    /// The water's % (0...100: the week's or the 5 hours') it is heading for or sits at, and the one it left.
    var toLevel = 0.0
    var fromLevel = 0.0
    var eventStart: Date?
    /// The big number's %, the one it left, and when its count began (a new reading of the big limit).
    var toBig = 0.0
    var fromBig = 0.0
    var countStart: Date?
    /// The drift's own clock: its value, its speed (0...1) and whether it is running up, when it last flipped.
    var driftBase = 0.0
    var driftRate = 0.0
    var driftActive = false
    var driftFlip = Date.distantPast
    /// The timeline runs until here (a one-off motion or an ease out), and for as long as the drift is active.
    var busyUntil = Date.distantPast

    private func elapsed(_ now: Date?) -> Double { now.flatMap { n in eventStart.map { n.timeIntervalSince($0) } } ?? .infinity }

    func level(at now: Date?) -> Double {
        let e = elapsed(now)
        guard e < WaterMotion.eventDuration else { return toLevel }
        return fromLevel + (toLevel - fromLevel) * WaterMotion.spring(e)
    }

    /// The number the big count shows now while it counts, else nil (the card shows the reading itself).
    func counting(at now: Date?) -> Int? {
        guard let now, let start = countStart else { return nil }
        let e = now.timeIntervalSince(start)
        guard e < WaterMotion.countDuration else { return nil }
        return WaterMotion.count(from: Int(fromBig.rounded()), to: Int(toBig.rounded()), elapsed: e)
    }

    func slosh(at now: Date?) -> Double {
        let e = elapsed(now)
        return e.isFinite ? WaterMotion.slosh(e) : 1
    }

    /// Seconds since the new reading while a burst of bubbles may still be rising, else nil.
    func burst(at now: Date?) -> Double? {
        let e = elapsed(now)
        return e < WaterMotion.burstSpread + WaterMotion.burstRise ? e : nil
    }

    private func since(_ now: Date?) -> Double { now.map { max($0.timeIntervalSince(driftFlip), 0) } ?? 1_000 }

    func clock(at now: Date?) -> Double {
        WaterMotion.driftClock(base: driftBase, startRate: driftRate, active: driftActive, elapsed: since(now))
    }

    func rate(at now: Date?) -> Double {
        WaterMotion.rate(startRate: driftRate, active: driftActive, elapsed: since(now))
    }

    func running(at now: Date) -> Bool { driftActive || now < busyUntil }
}

/// The last whole % each plan's water showed, and when its card left the screen, so a rebuilt card doesn't
/// fill again but a widget turned back on does.
@MainActor private enum WaterMemory {
    static var level: [String: Double] = [:]
    static var big: [String: Double] = [:]
    static var hidden: [String: Date] = [:]

    static func start(_ id: String, now: Date = Date(), in table: [String: Double]? = nil) -> Double? {
        if let at = hidden[id], now.timeIntervalSince(at) > 2 { return nil }
        return (table ?? level)[id]
    }
}

@MainActor final class WaterDriver: ObservableObject {
    @Published private(set) var state = WaterState()
    private var started = false
    private var generation = 0

    /// What the card shows now: the water's % and the big number's %, whether the plan is being worked on, and
    /// whether the card may move at all (not an image render, not Reduce Motion, not an old reading).
    struct Inputs: Equatable {
        var hasReading: Bool
        var used: Double
        var big: Double
        var wants: Bool
        var animates: Bool
    }

    func update(_ i: Inputs, plan: String, now: Date = Date()) {
        var s = state
        if !started {
            started = true
            // A card built again keeps the level it had; a first appearance starts from empty.
            if let last = WaterMemory.start(plan, now: now) { s.toLevel = last; s.fromLevel = last }
            if let last = WaterMemory.start(plan, now: now, in: WaterMemory.big) { s.toBig = last; s.fromBig = last }
        }
        WaterMemory.hidden[plan] = nil
        // The drift's flips, easing in or out.
        let want = i.wants && i.animates
        if want != s.driftActive {
            s.driftBase = s.clock(at: now)
            s.driftRate = s.rate(at: now)
            s.driftActive = want
            s.driftFlip = now
            if !want { s.busyUntil = max(s.busyUntil, now.addingTimeInterval(WaterMotion.easeDuration + 0.1)) }
        }
        if i.hasReading {
            let new = i.used.rounded()
            if !i.animates {
                s.toLevel = new; s.fromLevel = new; s.eventStart = nil
            } else if WaterMotion.changed(from: s.toLevel, to: new) {
                s.fromLevel = s.level(at: now)
                s.toLevel = new
                s.eventStart = now
                s.busyUntil = max(s.busyUntil, now.addingTimeInterval(WaterMotion.eventDuration))
            }
            WaterMemory.level[plan] = new
            let newBig = i.big.rounded()
            if !i.animates {
                s.toBig = newBig; s.fromBig = newBig; s.countStart = nil
            } else if WaterMotion.changed(from: s.toBig, to: newBig) {
                s.fromBig = s.counting(at: now).map(Double.init) ?? s.toBig
                s.toBig = newBig
                s.countStart = now
                s.busyUntil = max(s.busyUntil, now.addingTimeInterval(WaterMotion.countDuration + 0.1))
            }
            WaterMemory.big[plan] = newBig
        }
        guard s != state else { return }
        state = s
        // Nothing else redraws the card when the clock should stop: ask for one more pass after it ends.
        generation += 1
        let mine = generation
        let wait = max(s.busyUntil.timeIntervalSinceNow, 0) + 0.05
        DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.generation == mine else { return }
                self.objectWillChange.send()
            }
        }
    }

    func leave(plan: String) { WaterMemory.hidden[plan] = Date() }
}

extension Notification.Name {
    /// Asks every motion gate to look at its window again (the widget or the notch was shown or hidden).
    static let tideWavesRecheck = Notification.Name("TidemarkTideWavesRecheck")
}

/// Whether the windows holding the cards are on screen: the drift stops when they are hidden or covered, the
/// screens sleep or the session is switched away (the same `WaveGate` the menu bar batteries answer to).
@MainActor final class MotionGate: ObservableObject {
    @Published private(set) var runs = true
    var gate = WaveGate() { didSet { update() } }
    /// Each reader's own view of the window. SwiftUI can build a new reader before it removes the old one (the bar
    /// switching from "Loading usage…" to the cards); the old one leaving must not hide the window from the new one.
    private var readers = WindowReaders()

    func see(_ reader: Int, visible: Bool) { readers.set(reader, visible: visible); update() }
    func forget(_ reader: Int) { readers.remove(reader); update() }

    private func update() {
        let new = readers.anyVisible && gate.screensAwake && gate.sessionActive
        if new != runs { runs = new }
    }
}

struct MotionGateReader: NSViewRepresentable {
    let gate: MotionGate

    func makeNSView(context: Context) -> NSView { GateView(gate) }
    func updateNSView(_ view: NSView, context: Context) {}
    static func dismantleNSView(_ view: NSView, coordinator: ()) { MainActor.assumeIsolated { (view as? GateView)?.shutDown() } }

    @MainActor private final class GateView: NSView {
        let gate: MotionGate
        private var centre: [NSObjectProtocol] = []
        private var workspace: [NSObjectProtocol] = []

        init(_ gate: MotionGate) { self.gate = gate; super.init(frame: .zero) }
        required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        private var reader: Int { ObjectIdentifier(self).hashValue }

        private func refresh() {
            gate.see(reader, visible: window.map { $0.isVisible && $0.occlusionState.contains(.visible) } ?? false)
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            shutDown()
            guard let window else { return }
            // The window may be ordered in just after the view joins it: look again shortly after.
            for delay in [0.1, 1.0] {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                    MainActor.assumeIsolated { if let self, self.window != nil { self.refresh() } }
                }
            }
            let center = NotificationCenter.default
            let recheck: (Notification) -> Void = { [weak self] _ in MainActor.assumeIsolated { self?.refresh() } }
            for name in [NSWindow.didChangeOcclusionStateNotification, NSWindow.willCloseNotification,
                         NSWindow.didMiniaturizeNotification, NSWindow.didDeminiaturizeNotification] {
                centre.append(center.addObserver(forName: name, object: window, queue: .main, using: recheck))
            }
            centre.append(center.addObserver(forName: .tideWavesRecheck, object: nil, queue: .main, using: recheck))
            let shared = NSWorkspace.shared.notificationCenter
            func watch(_ name: Notification.Name, _ change: @escaping (inout WaveGate) -> Void) {
                workspace.append(shared.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                    MainActor.assumeIsolated { if let self { change(&self.gate.gate) } }
                })
            }
            watch(NSWorkspace.screensDidSleepNotification) { $0.screensAwake = false }
            watch(NSWorkspace.screensDidWakeNotification) { $0.screensAwake = true }
            watch(NSWorkspace.sessionDidResignActiveNotification) { $0.sessionActive = false }
            watch(NSWorkspace.sessionDidBecomeActiveNotification) { $0.sessionActive = true }
            refresh()
        }

        func shutDown() {
            gate.forget(reader)   // only this reader's view goes; another reader may still see the window
            for token in centre { NotificationCenter.default.removeObserver(token) }
            for token in workspace { NSWorkspace.shared.notificationCenter.removeObserver(token) }
            centre = []; workspace = []
        }
    }
}

// MARK: Drawing

/// What the canvas draws, as plain values.
struct WaterSpec {
    var plan: String
    var width: CGFloat
    var height: CGFloat
    /// The % the water stands at right now (0...100, between values while it moves).
    var level: Double
    var old: Bool
    var palette: WaterPalette
    /// Amber or red glow from the top-right corner, or none.
    var glow: Color?
    var sloshMultiplier: Double
    var clock: Double
    /// 0...1: how much the drift, the breathing and the bubbles are going.
    var intensity: Double
    /// Bubbles rise (Claude Code is using the plan), or sit still at fixed places (renders, Reduce Motion).
    var bubbles: Bool
    var burst: Double?
    /// The sky behind the water (nil: the plain card), and the moment in seconds the sky's motion is at.
    var band: SkyBand? = nil
    var time = SkyMotion.stillTime
    /// The waves drift and sway on their own, by `time`.
    var idleWaves = false
    /// How far down the card's words reach (the sun's or moon's path on the water starts under them).
    var wordsBottom = 59.0
}

enum WaterDrawing {
    static func wavePath(from x0: CGFloat, y: CGFloat, to end: CGFloat, period: CGFloat, amp: CGFloat) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: x0, y: y))
        var x = x0
        while x < end {
            path.addQuadCurve(to: CGPoint(x: x + period / 2, y: y), control: CGPoint(x: x + period / 4, y: y - amp))
            path.addQuadCurve(to: CGPoint(x: x + period, y: y), control: CGPoint(x: x + period * 3 / 4, y: y + amp))
            x += period
        }
        return path
    }

    static func closed(_ wave: Path, from x0: CGFloat, deep: CGFloat) -> Path {
        var path = wave
        path.addLine(to: CGPoint(x: wave.currentPoint?.x ?? x0, y: deep))
        path.addLine(to: CGPoint(x: x0, y: deep))
        path.closeSubpath()
        return path
    }

    private static func fraction(_ x: Double) -> Double { x - x.rounded(.down) }

    private static func surface(_ s: WaterSpec) -> CGFloat {
        CGFloat(WaterLayout.surface(height: Double(s.height), used: s.level))
    }
    /// The waves' height: the idle sway at rest, the chop while Claude Code works, gliding between as it starts and stops
    /// (1 when the water is still).
    private static func chop(_ s: WaterSpec) -> Double {
        let sway = s.idleWaves ? SkyMotion.sway(time: s.time) : 1
        return SkyMotion.waveHeight(sway: sway, chop: WaterMotion.chop(clock: s.clock), rate: s.intensity)
    }
    private static func frontAmplitude(_ s: WaterSpec) -> CGFloat { CGFloat(2.3 * s.sloshMultiplier * chop(s)) }
    /// Both waves drift at their idle pace, and Claude Code working adds its own on top, so starting or stopping never jumps.
    private static func frontPeriods(_ s: WaterSpec) -> Double {
        WaterMotion.frontPhase(clock: s.clock) + (s.idleWaves ? SkyMotion.frontPhase(time: s.time) : 0)
    }
    private static func backPeriods(_ s: WaterSpec) -> Double {
        WaterMotion.backPhase(clock: s.clock) + (s.idleWaves ? SkyMotion.backPhase(time: s.time) : 0)
    }
    private static func frontStart(_ s: WaterSpec) -> CGFloat { -56 - CGFloat(fraction(frontPeriods(s))) * 56 }

    /// The front wave's region in the spec's own points: below the line (the water) or above it (the air). The
    /// canvas and the text masks both come from here, so the split follows the drawn wave exactly.
    static func frontRegion(_ s: WaterSpec, water: Bool) -> Path {
        let x0 = frontStart(s)
        let line = wavePath(from: x0, y: surface(s), to: s.width + 80, period: 56, amp: frontAmplitude(s))
        return closed(line, from: x0, deep: water ? s.height + 30 : -30)
    }

    /// Whether the water brims: a full plan (or one that is out) gets a shimmering top edge and a red glow, not a glint.
    private static func brims(_ s: WaterSpec) -> Bool { s.band != nil && !s.old && s.level >= 99.5 }

    /// Inside the water: the sun's or moon's path as short flickering dashes in the open water under the words, and
    /// when the plan is full the red glow rising from the floor.
    private static func skyOnWater(_ water: inout GraphicsContext, _ s: WaterSpec, band: SkyBand, surface ys: CGFloat, depth: CGFloat) {
        let orb = SkyOrb.of(band)
        let orbX = Double(s.width) - orb.fromRight
        let top = SkyMotion.glitterTop(wordsBottom: s.wordsBottom)
        for d in SkyMotion.glitter(plan: s.plan, orbX: orbX, top: top, surface: Double(ys), height: Double(s.height)) {
            let rect = CGRect(x: d.x - d.width / 2, y: d.y, width: d.width, height: 1)
            water.fill(Path(roundedRect: rect, cornerRadius: 0.5),
                       with: .color(orb.color.opacity(SkyMotion.flicker(time: s.time, period: d.period, phase: d.phase))))
        }
        if brims(s) {
            var glow = water
            glow.opacity = SkyMotion.redGlow(time: s.time)
            glow.translateBy(x: s.width / 2, y: s.height + 8)
            glow.scaleBy(x: s.width * 0.75, y: 34)
            glow.fill(Path(ellipseIn: CGRect(x: -1, y: -1, width: 2, height: 2)),
                      with: .radialGradient(Gradient(colors: [hx(0xFF4A3A, 0.55), hx(0xFF4A3A, 0)]), center: .zero, startRadius: 0, endRadius: 1))
        }
    }

    /// The front wave's height at `x`, for what rides along its crest.
    private static func crest(_ s: WaterSpec, at x: CGFloat) -> CGFloat {
        surface(s) - frontAmplitude(s) / 2 * CGFloat(sin(2 * Double.pi * Double(x - frontStart(s)) / 56))
    }

    /// On top of the water: a full plan's top edge shimmering, else a small glint running along the crest.
    private static func skyOnTop(_ ctx: inout GraphicsContext, _ s: WaterSpec) {
        if brims(s) {
            var c = ctx
            c.opacity = SkyMotion.brim(time: s.time)
            c.fill(Path(CGRect(x: 0, y: 0.6, width: s.width, height: 1.6)), with: .color(.white))
        } else if !s.old {
            let g = SkyMotion.glint(time: s.time, travel: Double(s.width) + 14)
            let x = CGFloat(g.x)
            var c = ctx
            c.opacity = g.opacity
            c.fill(Path(ellipseIn: CGRect(x: x - 7, y: crest(s, at: x) - 0.4 - 1.3, width: 14, height: 2.6)), with: .color(.white))
        }
    }

    static func draw(_ context: inout GraphicsContext, size: CGSize, spec s: WaterSpec) {
        let w = s.width, h = s.height, p = s.palette
        let k = size.width / w
        var ctx = context
        ctx.scaleBy(x: k, y: k)
        // The sun or moon and the stars, under the water.
        if let band = s.band { SkyDrawing.draw(&ctx, band: band, plan: s.plan, width: w, time: s.time) }
        // The state glow, from the top-right corner (an ellipse as wide and tall as the card).
        if let glow = s.glow {
            var g = ctx
            g.translateBy(x: w, y: 0)
            g.scaleBy(x: w, y: h)
            g.fill(Path(CGRect(x: -1, y: 0, width: 1, height: 1)),
                   with: .radialGradient(Gradient(colors: [glow.opacity(p.stateGlow), glow.opacity(0)]),
                                         center: .zero, startRadius: 0, endRadius: 1))
        }
        guard s.level > 0 else { return }
        // An old reading's water is faint, so the card's ordinary text still reads on it.
        if s.old { ctx.opacity = 0.35 }
        let ys = surface(s)
        let depth = h - ys
        let deep = h + 30
        let end = w + 80
        // Both waves swell together; whatever rises above the card's top edge is clipped by its shape.
        let frontAmp = frontAmplitude(s)
        let back = (amp: CGFloat(2.0 * s.sloshMultiplier * chop(s)), lift: CGFloat(3.4))
        let fx0 = frontStart(s)
        let bx0 = -72 + CGFloat(fraction(backPeriods(s))) * 72
        let backLine = wavePath(from: bx0, y: ys - back.lift, to: end, period: 72, amp: back.amp)
        ctx.fill(closed(backLine, from: bx0, deep: deep), with: .color(p.back.opacity(p.backOpacity)))
        let frontLine = wavePath(from: fx0, y: ys, to: end, period: 56, amp: frontAmp)
        let body = closed(frontLine, from: fx0, deep: deep)
        ctx.fill(body, with: .linearGradient(
            Gradient(stops: [.init(color: p.top, location: 0), .init(color: p.mid, location: 0.42), .init(color: p.bottom, location: 1)]),
            startPoint: CGPoint(x: 0, y: ys - 3), endPoint: CGPoint(x: 0, y: h)))
        ctx.stroke(frontLine, with: .color(p.crest.opacity(0.16)), lineWidth: 3.6)
        ctx.stroke(frontLine, with: .color(p.crest.opacity(0.9)), lineWidth: 1.1)

        var water = ctx
        water.clip(to: body)
        var rnd = SeededRandom(s.plan)
        // Light rays, breathing between 45% and 100% while the water moves (a steady 72% at rest).
        let n = WaterLayout.rayCount(width: Double(w), depth: Double(depth))
        let slant = depth * 0.3
        water.drawLayer { layer in
            layer.addFilter(.blur(radius: 2.2))
            for i in 0..<n {
                let x = w * (CGFloat(i) + 0.25 + CGFloat(rnd.next()) * 0.5) / CGFloat(n)
                let rw = 12 + CGFloat(rnd.next()) * 14
                let phase = rnd.next()
                let breath = 0.45 + 0.55 * (0.5 - 0.5 * cos(2 * Double.pi * (s.clock / 11 + phase)))
                let op = 0.72 + (breath - 0.72) * s.intensity
                var ray = Path()
                ray.move(to: CGPoint(x: x, y: ys + 2))
                ray.addLine(to: CGPoint(x: x + rw, y: ys + 2))
                ray.addLine(to: CGPoint(x: x + rw + slant + 5, y: deep))
                ray.addLine(to: CGPoint(x: x + slant - 3, y: deep))
                ray.closeSubpath()
                layer.fill(ray, with: .linearGradient(
                    Gradient(stops: [.init(color: .white.opacity(0.24 * op), location: 0), .init(color: .white.opacity(0), location: 0.6)]),
                    startPoint: CGPoint(x: 0, y: ys + 2), endPoint: CGPoint(x: 0, y: deep)))
            }
        }
        // The glow on the floor.
        var floor = water
        floor.translateBy(x: w * 0.5, y: h + 4)
        floor.scaleBy(x: w * 0.55, y: max(10, depth * 0.8))
        floor.fill(Path(ellipseIn: CGRect(x: -1, y: -1, width: 2, height: 2)),
                   with: .radialGradient(Gradient(colors: [p.glow.opacity(0.55), p.glow.opacity(0)]), center: .zero, startRadius: 0, endRadius: 1))
        if let band = s.band { skyOnWater(&water, s, band: band, surface: ys, depth: depth) }
        // Bubbles: the plan's own while Claude Code uses it, and a short burst on a new reading.
        func bubble(_ x: CGFloat, _ y0: CGFloat, _ r: CGFloat, progress t: Double, strength: Double) {
            let y = y0 + (ys + 3 - y0) * CGFloat(t)
            let fade = t < 0.12 ? t / 0.12 * 0.9 : t < 0.82 ? 0.9 - (t - 0.12) / 0.7 * 0.15 : 0.75 * (1 - t) / 0.18
            let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
            var b = water
            b.opacity = max(fade, 0) * strength
            b.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.12)))
            b.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(0.75)), lineWidth: 0.8)
        }
        if s.bubbles && depth > 4 {
            var r = SeededRandom(s.plan + "bubbles")
            for _ in 0..<min(6, max(4, Int(w / 40))) {
                let x = 8 + CGFloat(r.next()) * (w - 16)
                let y0 = h - 2 - CGFloat(r.next()) * depth * 0.25
                let radius = 0.9 + CGFloat(r.next()) * 1.5
                let d = 2.6 + r.next() * 2.6
                let off = r.next() * d
                if s.intensity > 0 {
                    bubble(x, y0, radius, progress: fraction((s.clock + off) / d), strength: s.intensity)
                } else {
                    bubble(x, y0, radius, progress: fraction(off / d) * 0.6 + 0.2, strength: 1)
                }
            }
        }
        if let t = s.burst, depth > 4 {
            var r = SeededRandom(s.plan + "burst")
            for _ in 0..<WaterMotion.burstCount {
                let x = 8 + CGFloat(r.next()) * (w - 16)
                let radius = 1.0 + CGFloat(r.next()) * 1.4
                let delay = r.next() * WaterMotion.burstSpread
                let progress = (t - delay) / WaterMotion.burstRise
                if progress > 0, progress < 1 { bubble(x, h - 2, radius, progress: progress, strength: 1) }
            }
        }
        if s.band != nil { skyOnTop(&ctx, s) }
    }
}

/// The front wave as a shape: the water below its line, or the air above it. Used as the mask for the card's two
/// copies of its words.
struct WaterWave: Shape {
    let spec: WaterSpec
    let water: Bool

    func path(in rect: CGRect) -> Path {
        let k = rect.width / spec.width
        return WaterDrawing.frontRegion(spec, water: water).applying(CGAffineTransform(scaleX: k, y: k))
    }
}

// MARK: The card

/// The colours of one copy of the card's words.
struct WaterInk: Equatable {
    let fg, dim, red: Color
    /// The copy over the water: white, with a soft blue shadow.
    let wet: Bool
    /// The week-first card's verdict colours. On water they are the ordinary ink: no green or amber reads on every sky.
    var good: Color, warn: Color
    /// Words on a filled pill, and what stands behind an outlined one and an empty bar.
    var onFg: Color, tagBack: Color, track: Color
    /// The plan's name.
    var name: Color
    /// Words on a scene, with a dark halo.
    var scene = false

    static func dry(_ p: WaterPalette) -> WaterInk {
        let light = p.band.map(SkyTime.isLight) ?? p.isLight
        return WaterInk(fg: p.fg, dim: p.dim, red: p.redInk, wet: false, good: p.fg, warn: p.fg, onFg: light ? .white : hx(0x0B1220),
                        tagBack: .clear, track: p.fg.opacity(0.18), name: p.dim)
    }
    static let white = WaterInk(fg: .white, dim: .white.opacity(0.88), red: .white, wet: true, good: .white, warn: .white, onFg: hx(0x0B1220),
                                tagBack: .clear, track: .white.opacity(0.25), name: .white.opacity(0.88))
    static let onScene = WaterInk(fg: .white, dim: .white.opacity(0.88), red: hx(0xFFABA2), wet: false, good: hx(0x8DF0B0), warn: hx(0xFFC861),
                                  onFg: hx(0x0B0912), tagBack: hx(0x05030C, 0.7), track: hx(0x05030C, 0.8), name: .white, scene: true)
}

/// What the week-first card says beyond the readings: when the week runs out at this pace (if before its reset), which plan
/// to use, and the 5-hour % the switch rules stop using a plan at.
struct WeekFirstExtras {
    var runsOut: Date?
    var tag: CardTag?
    var hotFrom = Thresholds().eligibleSessionBelow
}

/// Everything one water card reads, as plain values: the widget's bar, strip and open notch make it from the model,
/// the details card from its own reading, so one card draws them all.
struct WaterCardData {
    var id: String
    var name: String
    /// Nil when the plan has never been read.
    var glance: Glance?
    var state: PlanState?
    var old: Bool
    /// Claude Code is working on this plan right now (before the setting that turns the bubbles off).
    var working: Bool
    /// The week's reset, and the 5 hours' note ("↺ 4:20pm").
    var weekReset: Date?
    /// The 5 hours' reset, for the pace mark when the water shows the 5 hours.
    var fiveReset: Date?
    var fiveNote: String
    var now: Date
    var formatting: Formatting
    /// Why the plan could not be read, for a card without a reading.
    var problem: RefreshProblem?
    /// The card as one sentence, for VoiceOver and the tooltip.
    var label: String
    var extras = WeekFirstExtras()

    /// The water's % (whole, as the card draws it): the week's or the 5 hours' by the setting.
    private func waterLevel(_ choices: WaterChoices) -> Double {
        func whole(_ limit: GlanceLimit?) -> Double { Double(Int((limit?.used ?? 0).rounded())) }
        return WaterLayout.waterLevel(shows: choices.shows, five: whole(glance?.session), week: whole(glance?.week))
    }

    /// Where the even pace stands now (0...100) when this card draws a mark, else nil: no mark with the setting off,
    /// without a reset, on an old reading, or while the water brims.
    func paceNow(_ choices: WaterChoices) -> Double? {
        guard glance != nil else { return nil }
        let pace = PaceMarkLayout.evenPace(shows: choices.shows, weekReset: weekReset, fiveReset: fiveReset, now: now)
        return PaceMarkLayout.visible(style: choices.pace, level: waterLevel(choices), old: old, evenPace: pace) ? pace : nil
    }

    /// The week-first card's words for this reading.
    func weekFirst(_ glance: Glance) -> WeekFirstCard {
        WeekFirstCard.make(week: glance.week.used ?? 0, five: glance.session.used ?? 0, weekReset: weekReset, fiveReset: fiveReset,
                           runsOut: extras.runsOut, hotFrom: extras.hotFrom, old: old, now: now, formatting: formatting)
    }

    /// The pill's sentence for the card's label, on the cards that draw it.
    func tagWords(_ choices: WaterChoices) -> String {
        choices.layout == .weekFirst && glance != nil && !old ? extras.tag?.words ?? "" : ""
    }

    /// The pace mark's sentence for the card's label (with its leading space), or nothing without a mark.
    func paceWords(_ choices: WaterChoices) -> String {
        paceNow(choices).map { " " + PaceMarkLayout.words(evenPace: $0) } ?? ""
    }
}

/// The two choices from the right-click menu and the bubbles switch, as the cards read them.
struct WaterChoices: Equatable {
    var big: WidgetLimit
    var shows: WidgetLimit
    var bubbles: Bool
    /// How the water marks the even pace (Edges, Dotted line, Ghost tide or Off).
    var pace = PaceMark.edges
    /// The sky follows the time of day, and idle water moves gently (Settings → Widget).
    var sky = true
    var idle = true
    var theme = WidgetTheme.water
    var layout = CardLayout.classic
}

extension AppModel {
    /// The settings as the cards use them: a week-first card is about the week whatever Big number and Water shows say.
    var waterChoices: WaterChoices {
        let limits = settings.cardLayout.limits(big: settings.bigNumber, shows: settings.waterShows)
        return WaterChoices(big: limits.big, shows: limits.shows, bubbles: settings.bubblesWhileWorking,
                     pace: settings.paceMark, sky: settings.skyFollowsTime, idle: settings.idleMotion,
                     theme: settings.widgetTheme, layout: settings.cardLayout)
    }

    /// What the week-first card adds for `org`: the same forecast and switch advice as the notifications.
    func weekFirstExtras(for org: Org) -> WeekFirstExtras {
        let best = SwitchAdvisor.bestPlan(statuses, now: now, settings.thresholds)
        return WeekFirstExtras(runsOut: forecast(for: org)?.runsOutAt,
                               tag: CardTag.of(org: org.id, plans: orgs.count, claudeCodeOrg: claudeCodeOrg, advised: advice?.target.id, best: best),
                               hotFrom: settings.thresholds.eligibleSessionBelow)
    }

    /// The sky the cards are under now (nil with the sky off). A render may say where the clock is.
    func skyBand(render: SkyBand?) -> SkyBand? { SkyBands.current(on: settings.skyFollowsTime, now: now, render: render) }

    func waterData(for org: Org) -> WaterCardData {
        let glance = glance(for: org)
        let reading = latest[org.id]?.adjusted(to: now)
        var data = WaterCardData(
            id: org.id, name: org.name, glance: glance, state: state(for: org), old: isOld(org),
            working: glance != nil && inUse(for: org),
            weekReset: reading?.weekResetsAt, fiveReset: reading?.sessionResetsAt, fiveNote: glance.map { glanceNote($0.session) } ?? "",
            now: now, formatting: formatting, problem: orgProblems[org.id],
            label: summary(for: org) + (codeMood(for: org).map { " Claude Code: \($0.word)." } ?? ""))
        data.extras = weekFirstExtras(for: org)
        data.label += data.paceWords(waterChoices) + data.tagWords(waterChoices)
        return data
    }
}

/// How one card is set: the bar's, the strip's (the week's reset is the day alone) or the details card's header
/// (no face or corners of its own, bigger type). Sizes are points at text size 1.
struct WaterCardStyle {
    var radius = 16.0
    var face = true
    var nameSize = 11.0, nameWeight = Font.Weight.medium, nameRow = 14.0, nameGap = 2.0
    var percentSize = 11.0
    var smallSize = 10.0, smallLine = 11.0, rowGap = 1.0
    var padTop = 7.0, padLeading = 11.0, padTrailing = 9.0
    var weekResetDayOnly = false
    /// The face is always the dark one (the notch).
    var darkFace = false

    static let bar = WaterCardStyle()
    static let strip = WaterCardStyle(weekResetDayOnly: true)
    static let notch = WaterCardStyle(darkFace: true)
    static let header = WaterCardStyle(radius: 0, face: false, nameSize: 13, nameWeight: .semibold, nameRow: 18, nameGap: 6, percentSize: 18,
                                       smallSize: 11.5, smallLine: 14, rowGap: 5, padTop: 15, padLeading: 16, padTrailing: 16)
}

/// One plan as a card: its name, the big number (the 5 hours or the week, by the setting), the other limit small
/// beside it and the water behind the words, its level the week's or the 5 hours' (by the setting) over the whole
/// card. Words the water covers turn white. Claude Code working on the plan sets the water moving (drift, rays,
/// bubbles); a new reading counts the number, springs the level and sloshes the waves once. With `open` set,
/// clicking it opens its details.
struct WaterCardView: View {
    let data: WaterCardData
    let choices: WaterChoices
    var style = WaterCardStyle.bar
    /// The card's width in points at text size 1, and the fit every card in the row shares.
    let width: CGFloat
    let fit: WaterLayout.Fit
    let compact: Bool
    let k: CGFloat
    /// The window is on screen (see `MotionGate`).
    let windowRuns: Bool
    var open: ((CGRect) -> Void)? = nil

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.renderStyle) private var renderStyle
    @Environment(\.waterRenderMotion) private var renderMotion
    @Environment(\.renderSkyBand) private var renderBand
    @Environment(\.skyMotion) private var skyMotion
    @StateObject private var frame = ScreenFrameBox()
    @StateObject private var driver = WaterDriver()

    private func whole(_ limit: GlanceLimit?) -> Double { Double(Int((limit?.used ?? 0).rounded())) }

    private var theme: WidgetTheme { choices.theme }
    /// Only water lives under the sky.
    private var band: SkyBand? { theme.isScene ? nil : SkyBands.current(on: choices.sky, now: data.now, render: renderBand) }
    private var palette: WaterPalette { WaterPalette.card(sky: band, scheme: scheme, dark: style.darkFace, theme: theme) }

    private func frameInterval(working: Bool) -> Double {
        theme.isScene ? SceneMotion.frameInterval(working: working) : SkyMotion.frameInterval(working: working)
    }

    var body: some View {
        let glance = data.glance
        let old = data.old
        let level = WaterLayout.waterLevel(shows: choices.shows, five: whole(glance?.session), week: whole(glance?.week))
        let bigUsed = choices.big == .week ? whole(glance?.week) : whole(glance?.session)
        let inUse = glance != nil && data.working && choices.bubbles
        let animates = !reduceMotion && renderStyle == .live && !old
        let inputs = WaterDriver.Inputs(hasReading: glance != nil, used: level, big: bigUsed, wants: inUse && windowRuns, animates: animates)
        let state = animates ? driver.state : nil
        // Idle water moves gently while the window is on screen; Claude Code working is livelier and redraws faster.
        let idleRuns = animates && windowRuns && choices.idle
        // A ZStack, not a Group: a Group hands each modifier below to its branches, so when the motion stops and the
        // branch switches, the frame reader is rebuilt and the click reads a removed view (a zero frame: the details
        // card opened at the screen's left edge), and the appear/disappear hooks fire on every switch.
        ZStack {
            if let state, state.running(at: Date()) {
                TimelineView(.animation(minimumInterval: frameInterval(working: true))) { context in
                    card(glance, old: old, level: level, inUse: inUse, state: state, now: context.date)
                }
            } else if idleRuns, let state {
                if skyMotion.ambient {
                    // On the main window's Usage page the idle motion rides the window's one clock, not a timeline per card.
                    AmbientTimeline { time in
                        card(glance, old: old, level: level, inUse: inUse, state: state, now: Date(timeIntervalSinceReferenceDate: time))
                    }
                } else {
                    TimelineView(.animation(minimumInterval: frameInterval(working: false))) { context in
                        card(glance, old: old, level: level, inUse: inUse, state: state, now: context.date)
                    }
                }
            } else {
                card(glance, old: old, level: level, inUse: inUse, state: state, now: nil)
            }
        }
        .frame(width: width * k)
        .frame(maxHeight: .infinity)
        .background { if renderStyle == .live, open != nil { ScreenFrameReader(box: frame) } }
        .onAppear { driver.update(inputs, plan: data.id) }
        .onChange(of: inputs) { _, new in driver.update(new, plan: data.id) }
        .onDisappear { driver.leave(plan: data.id) }
        .modifier(OpensDetails(label: data.label, open: open.map { open in { open(frame.screenRect) } }))
    }

    private func card(_ glance: Glance?, old: Bool, level: Double, inUse: Bool, state: WaterState?, now: Date?) -> some View {
        let p = palette
        let shape = RoundedRectangle(cornerRadius: style.radius * k, style: .continuous)
        return GeometryReader { geo in
            let room = Double(geo.size.height / k)
            ZStack(alignment: .topLeading) {
                if theme.isScene {
                    sceneCard(glance, size: geo.size, old: old, level: level, inUse: inUse, state: state, now: now, p: p, shape: shape)
                        .environment(\.colorScheme, .dark)
                } else {
                    if style.face { WaterFace(k: k, radius: CGFloat(style.radius), dark: style.darkFace, sky: band) }
                    else if band != nil { Rectangle().fill(LinearGradient(gradient: p.faceGradient, startPoint: .top, endPoint: .bottom)) }
                    if let glance {
                        let spec = spec(height: geo.size.height / k, old: old, level: level, inUse: inUse, state: state, now: now, p: p)
                        Canvas { ctx, size in WaterDrawing.draw(&ctx, size: size, spec: spec) }
                            .clipShape(shape).accessibilityHidden(true)
                        if let pace = data.paceNow(choices) {
                            paceMark(pace, spec: spec, glance: glance, room: room, old: old, state: state, now: now, p: p, shape: shape)
                        }
                        // Two copies of the words, split along the front wave: ordinary above it, white where the water
                        // covers them. An old reading's faint water leaves the ordinary copy whole.
                        if !old, spec.level > 0 {
                            words(glance, room: room, old: old, ink: .dry(p), state: state, now: now)
                                .mask { WaterWave(spec: spec, water: false) }
                            words(glance, room: room, old: old, ink: .white, state: state, now: now)
                                .mask { WaterWave(spec: spec, water: true) }
                                .accessibilityHidden(true)
                        } else {
                            words(glance, room: room, old: old, ink: .dry(p), state: state, now: now)
                        }
                    } else {
                        missing(old: old, ink: .dry(p))
                    }
                }
            }
        }
    }

    /// The card as a scene: the scene with the level in it, the pace mark, and one copy of the words on a soft shade.
    @ViewBuilder
    private func sceneCard(_ glance: Glance?, size: CGSize, old: Bool, level: Double, inUse: Bool, state: WaterState?, now: Date?,
                           p: WaterPalette, shape: RoundedRectangle) -> some View {
        let room = Double(size.height / k)
        let shown = state.map { $0.level(at: now) } ?? level
        let clock = state.map { $0.clock(at: now) } ?? (inUse ? renderMotion?.clock : nil) ?? 0
        let spec = SceneSpec(theme: theme, width: Double(width) * SceneMotion.height / max(room, 1),
                             y: SceneMotion.level(cardHeight: room, used: glance == nil ? 0 : shown),
                             phase: SceneMotion.phase(time: now?.timeIntervalSinceReferenceDate, clock: clock, idle: choices.idle && !reduceMotion),
                             works: inUse && !old, out: level >= 99.5 || (glance?.week.used ?? 0) >= 100, old: old)
        Canvas { ctx, size in SceneDrawing.draw(ctx, size: size, spec: spec) }
            .clipShape(shape).accessibilityHidden(true)
        if style.face { shape.strokeBorder(p.border, lineWidth: 1).allowsHitTesting(false).accessibilityHidden(true) }
        if let glance {
            if let pace = data.paceNow(choices) {
                // The mark's own drawing takes a water spec, for its size alone.
                let water = self.spec(height: CGFloat(room), old: old, level: level, inUse: false, state: state, now: now, p: p)
                paceMark(pace, spec: water, glance: glance, room: room, old: old, state: state, now: now, p: p, shape: shape)
            }
            words(glance, room: room, old: old, ink: .onScene, state: state, now: now)
        } else {
            missing(old: old, ink: .onScene)
        }
    }

    /// The words thickened by about 2 pt all round (the same words drawn again at small offsets), for cutting the dotted
    /// styles around the real text.
    private static let cutOffsets: [CGPoint] = {
        var points = [CGPoint(x: 0, y: 0)]
        for i in 0..<8 { let a = Double(i) * Double.pi / 4; points.append(CGPoint(x: 2.1 * cos(a), y: 2.1 * sin(a))) }
        for i in 0..<4 { let a = Double(i) * Double.pi / 2 + Double.pi / 4; points.append(CGPoint(x: 1.1 * cos(a), y: 1.1 * sin(a))) }
        return points
    }()

    /// The pace mark: over the water, under the words. Ink where it is in the air, white where the water covers it,
    /// split along the moving front wave like the words; the mark itself stays still. The dotted styles step around
    /// the words.
    private func paceMark(_ pace: Double, spec: WaterSpec, glance: Glance, room: Double, old: Bool, state: WaterState?, now: Date?,
                          p: WaterPalette, shape: RoundedRectangle) -> some View {
        let style = choices.pace
        let marks = ZStack {
            if theme.isScene {
                PaceMarkInk(style: choices.pace, pace: pace, spec: spec, color: .white, radius: self.style.radius)
                    .shadow(color: .black.opacity(0.9), radius: 0.8 * k)
            } else {
                PaceMarkInk(style: choices.pace, pace: pace, spec: spec, color: p.fg, radius: self.style.radius)
                    .mask { WaterWave(spec: spec, water: false) }
                PaceMarkInk(style: choices.pace, pace: pace, spec: spec, color: .white, radius: self.style.radius)
                    .mask { WaterWave(spec: spec, water: true) }
            }
        }
        return ZStack {
            if style == .ghost, spec.level > pace { PaceWarm(pace: pace, spec: spec).opacity(theme.isScene ? 0.55 : 1) }
            if style == .edges {
                marks
            } else {
                marks.mask {
                    ZStack {
                        Color.black
                        ForEach(0..<Self.cutOffsets.count, id: \.self) { i in
                            words(glance, room: room, old: old, ink: .dry(p), state: state, now: now)
                                .offset(x: Self.cutOffsets[i].x * k, y: Self.cutOffsets[i].y * k)
                                .blendMode(.destinationOut)
                        }
                    }
                    .compositingGroup()
                }
            }
        }
        .clipShape(shape).accessibilityHidden(true).allowsHitTesting(false)
    }

    private func spec(height: CGFloat, old: Bool, level: Double, inUse: Bool, state: WaterState?, now: Date?, p: WaterPalette) -> WaterSpec {
        let tone = data.state
        // How far down the words reach: the sun's or moon's path on the water begins under them.
        var bottom = style.padTop + style.nameRow + style.nameGap + fit.bigSize
        if compact ? fit.otherLine : fit.bottomRow { bottom += style.rowGap + style.smallLine }
        if weekFirst { bottom = 66 * Double(weekFirstScale) }
        return WaterSpec(
            plan: data.id, width: width, height: height,
            level: state.map { $0.level(at: now) } ?? level, old: old, palette: p,
            glow: p.band != nil ? nil : tone == .out ? p.red : tone == .runsOutEarly ? p.amber : nil,
            sloshMultiplier: state.map { $0.slosh(at: now) } ?? 1,
            clock: state.map { $0.clock(at: now) } ?? (inUse ? renderMotion?.clock : nil) ?? 0,
            intensity: state.map { $0.rate(at: now) } ?? (inUse ? renderMotion?.rate : nil) ?? 0,
            bubbles: inUse && !old, burst: state.flatMap { $0.burst(at: now) },
            band: p.band, time: now?.timeIntervalSinceReferenceDate ?? SkyMotion.stillTime,
            idleWaves: choices.idle && !reduceMotion, wordsBottom: bottom)
    }

    private func nameRow(old: Bool, ink: WaterInk) -> some View {
        HStack(spacing: (width < 60 && choices.layout == .weekFirst ? 3 : 5) * k) {
            StateShape(data.state, hollow: old, size: (style.face ? 8 : 9) * k)
            Text(WaterLayout.nameInitialOnly(cardWidth: Double(width)) ? String(data.name.prefix(1)) : data.name)
                .font(theme.font(style.nameSize * k, style.nameWeight)).foregroundStyle(ink.name).lineLimit(1).truncationMode(.tail)
                .fixedSize(horizontal: WaterLayout.nameInitialOnly(cardWidth: Double(width)), vertical: false)
            if compact, choices.layout == .weekFirst, !old, data.extras.tag == .switchTo {
                if width >= 60 { Spacer(minLength: 0) }
                CardTagPill(tag: .switchTo, theme: theme, ink: ink, k: k, arrowOnly: true)
            }
        }
        .frame(height: style.nameRow * k)
    }

    /// A limit's percent without its sign ("34"), or its dash.
    private func digits(_ limit: GlanceLimit) -> String {
        let text = limit.percentText
        return text.hasSuffix("%") ? String(text.dropLast()) : text
    }

    /// The week-first card, where there is room for it; a compact card keeps its two lines, the week big.
    private var weekFirst: Bool { choices.layout == .weekFirst && !compact }
    /// The details card's header sets the same words larger.
    private var weekFirstScale: CGFloat { style.face ? 1 : 1.55 }

    /// The card's words in one ink, lifted off what they stand on.
    private func words(_ glance: Glance, room: Double, old: Bool, ink: WaterInk, state: WaterState?, now: Date?) -> some View {
        Group {
            if weekFirst {
                WeekFirstWords(name: data.name, state: data.state, old: old, card: data.weekFirst(glance), tag: old ? nil : data.extras.tag,
                               theme: theme, ink: ink, counting: state?.counting(at: now), fit: WeekFirstCard.fit(room: room / Double(weekFirstScale)), narrow: width < 110,
                               k: k * weekFirstScale)
                    .equatable()   // the scene moves on every frame; the words don't
            } else {
                classicWords(glance, old: old, ink: ink, state: state, now: now)
            }
        }
        .modifier(WordsLift(ink: ink, k: k))
    }

    /// All the card's words in one ink: the same layout both times, so the two copies line up.
    private func classicWords(_ glance: Glance, old: Bool, ink: WaterInk, state: WaterState?, now: Date?) -> some View {
        let weekOut = (glance.week.used ?? 0) >= 100
        let bigLimit = choices.big
        let big = bigLimit == .week ? glance.week : glance.session
        let small = bigLimit == .week ? glance.session : glance.week
        let readsOut = WaterLayout.bigReadsOut(big: bigLimit, weekOut: weekOut) || (choices.layout == .weekFirst && weekOut)
        let dayOnly = !readsOut && WaterLayout.dayOnly(bigPercent: Int((big.used ?? 0).rounded()), strip: style.weekResetDayOnly)
        let fiveNote = data.fiveNote
        // Red ink is the 5 hours' alone, and not once the week is out (the card says so already).
        func inkFor(_ limit: GlanceLimit) -> Color {
            old ? ink.dim : (limit.tone == .red && !weekOut && limit.cells == 5 ? ink.red : ink.fg)
        }
        let bigText = readsOut ? "Out" : (state?.counting(at: now).map(String.init) ?? digits(big))
        let smallLine = Text(WaterLayout.label(bigLimit.other) + " ").foregroundColor(ink.dim)
            + Text(small.percentText).fontWeight(.medium).foregroundColor(inkFor(small))
        let bigView = readsOut
            ? Text(bigText).font(theme.font(fit.bigSize * k, theme.bigWeight)).foregroundColor(old ? ink.dim : ink.fg)
            : Text(bigText).font(theme.font(fit.bigSize * k, theme.bigWeight)).foregroundColor(old ? ink.dim : inkFor(big))
                + Text("%").font(theme.font(style.percentSize * k, .regular)).foregroundColor(ink.dim)
        let lineHeight = style.smallLine * k
        let content = VStack(alignment: .leading, spacing: 0) {
            nameRow(old: old, ink: ink)
            Spacer().frame(height: style.nameGap * k)
            HStack(alignment: .bottom, spacing: 4 * k) {
                bigView.monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                    .frame(height: fit.bigSize * k, alignment: .bottom)
                if !compact {
                    Spacer(minLength: 2 * k)
                    VStack(alignment: .trailing, spacing: 0) {
                        smallLine.frame(height: lineHeight)
                        if fit.rightReset,
                           let line = WaterLayout.rightReset(big: bigLimit, fiveNote: fiveNote, weekReset: data.weekReset,
                                                             now: data.now, formatting: data.formatting, dayOnly: dayOnly) {
                            Text(line).foregroundStyle(ink.dim).frame(height: lineHeight)
                        }
                    }
                    .font(theme.font(style.smallSize * k)).lineLimit(1).minimumScaleFactor(0.8)
                    .padding(.bottom, 1 * k)
                }
            }
            if compact, fit.otherLine {
                Spacer().frame(height: style.rowGap * k)
                smallLine.font(theme.font(style.smallSize * k)).lineLimit(1).minimumScaleFactor(0.8).frame(height: lineHeight)
            }
            if !compact, fit.bottomRow,
               let line = WaterLayout.bottomRow(big: bigLimit, weekOut: weekOut, fiveNote: fiveNote, weekReset: data.weekReset,
                                                now: data.now, formatting: data.formatting) {
                Spacer().frame(height: style.rowGap * k)
                Text(line).font(theme.font(style.smallSize * k)).foregroundStyle(ink.dim).lineLimit(1).minimumScaleFactor(0.8).frame(height: lineHeight)
            }
        }
        .monospacedDigit()
        .padding(.top, style.padTop * k).padding(.leading, style.padLeading * k).padding(.trailing, style.padTrailing * k)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        return content
    }

    private func missing(old: Bool, ink: WaterInk) -> some View {
        let problem = data.problem
        return VStack(alignment: .leading, spacing: 2 * k) {
            nameRow(old: old, ink: ink)
            Text(problem == nil ? "No reading yet" : "Couldn’t read").font(theme.font(11 * k, .semibold))
                .foregroundStyle(ink.fg).lineLimit(1)
            if let problem, !compact {
                let text = UsageCopy.short(problem)
                Text(text.prefix(1).uppercased() + text.dropFirst()).font(theme.font(10 * k)).foregroundStyle(ink.dim).lineLimit(2)
            }
        }
        .padding(.top, style.padTop * k).padding(.leading, style.padLeading * k).padding(.trailing, style.padTrailing * k)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .modifier(WordsLift(ink: ink, k: k))
    }
}

/// Words over water carry a soft blue shadow; words on a scene a dark halo, so they read over whatever passes behind them.
private struct WordsLift: ViewModifier {
    let ink: WaterInk
    let k: CGFloat

    func body(content: Content) -> some View {
        if ink.scene {
            content.compositingGroup()
                .shadow(color: hx(0x05030C, 0.95), radius: 0.7 * k)
                .shadow(color: hx(0x05030C, 0.75), radius: 1.6 * k)
        } else {
            content.shadow(color: ink.wet ? hx(0x0A1E5A, 0.35) : .clear, radius: 1 * k, x: 0, y: 1 * k)
        }
    }
}

/// Makes a card one button to VoiceOver (its sentence also the tooltip) when it opens something; a card that does
/// not (the details card's header) is read as its sentence alone.
private struct OpensDetails: ViewModifier {
    let label: String
    let open: (() -> Void)?

    func body(content: Content) -> some View {
        if let open {
            content.orgButton(label, open: open)
        } else {
            content.accessibilityElement(children: .ignore).accessibilityLabel(label)
        }
    }
}

// MARK: The pace mark

/// One copy of the pace mark in one ink, in the card's own points (the canvas scaled to the card).
/// Edges: a pointer on each side edge. Dotted line: round dots across. Ghost tide: round dots along a wave in the
/// front wave's shape (period 56, amplitude 2.3), standing still.
struct PaceMarkInk: View {
    let style: PaceMark
    let pace: Double
    let spec: WaterSpec
    let color: Color
    let radius: Double

    private var opacity: Double {
        let wet = color == .white
        switch style {
        case .edges: return wet ? 0.95 : 0.78
        case .line: return wet ? 0.95 : 0.8
        case .ghost: return wet ? 0.9 : 0.7
        case .off: return 0
        }
    }

    var body: some View {
        Canvas { ctx, size in
            let k = size.width / spec.width
            var c = ctx
            c.scaleBy(x: k, y: k)
            let w = spec.width, h = spec.height
            let y = CGFloat(PaceMarkLayout.y(height: Double(h), evenPace: pace))
            let ink = GraphicsContext.Shading.color(color.opacity(opacity))
            switch style {
            case .edges:
                let e = CGFloat(PaceMarkLayout.edgeInset(y: Double(y), height: Double(h), radius: radius))
                // 7.5 pt long, so the point stays in the card's margin (9 pt on the right) and never reaches the words.
                let a0 = e - 1, a1 = e + 5, tip = e + 7.5, th: CGFloat = 1.35
                func pointer(_ x: (CGFloat) -> CGFloat) -> Path {
                    var path = Path()
                    path.move(to: CGPoint(x: x(a0), y: y - th))
                    path.addLine(to: CGPoint(x: x(a1), y: y - th))
                    path.addLine(to: CGPoint(x: x(tip), y: y))
                    path.addLine(to: CGPoint(x: x(a1), y: y + th))
                    path.addLine(to: CGPoint(x: x(a0), y: y + th))
                    path.closeSubpath()
                    return path
                }
                c.fill(pointer { $0 }, with: ink)
                c.fill(pointer { w - $0 }, with: ink)
            case .line:
                var line = Path()
                line.move(to: CGPoint(x: 2, y: y))
                line.addLine(to: CGPoint(x: w - 2, y: y))
                c.stroke(line, with: ink, style: StrokeStyle(lineWidth: 1.3, lineCap: .round, dash: [0.1, 3.2]))
            case .ghost:
                let wave = WaterDrawing.wavePath(from: -56, y: y, to: w + 80, period: 56, amp: 2.3)
                c.stroke(wave, with: ink, style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [0.1, 3]))
            case .off:
                break
            }
        }
    }
}

/// The ghost tide's warm slice: the water above the even pace, between its surface and the ghost wave (the water only;
/// the slice's foot follows the ghost wave), a vertical glow from orange to a deeper orange.
struct PaceWarm: View {
    let pace: Double
    let spec: WaterSpec

    var body: some View {
        Canvas { ctx, size in
            let k = size.width / spec.width
            var c = ctx
            c.scaleBy(x: k, y: k)
            let h = spec.height
            let ys = CGFloat(WaterLayout.surface(height: Double(h), used: spec.level))
            let ym = CGFloat(PaceMarkLayout.y(height: Double(h), evenPace: pace))
            let ghost = WaterDrawing.wavePath(from: -56, y: ym, to: spec.width + 80, period: 56, amp: 2.3)
            c.fill(WaterDrawing.closed(ghost, from: -56, deep: -30), with: .linearGradient(
                Gradient(colors: [hx(0xFF9F4A, 0.78), hx(0xF0703A, 0.5)]),
                startPoint: CGPoint(x: 0, y: ys), endPoint: CGPoint(x: 0, y: ym + 6)))
        }
        .mask { WaterWave(spec: spec, water: true) }
    }
}
