import SwiftUI
import TidemarkCore

// MARK: The tide rising

/// (No `@State`: its macro isn't there under the command line tools, so this keeps the one flag in an object.)
@MainActor private final class RiseFlag: ObservableObject {
    @Published var risen = false
}

private struct TideRiseModifier<Trigger: Hashable>: ViewModifier {
    let trigger: Trigger
    let delay: Double
    @Environment(\.skyMotion) private var motion
    @StateObject private var flag = RiseFlag()

    /// Fast, then a small overshoot (the mockup's `cubic-bezier(.22, .9, .3, 1.12)`), 1.5 s.
    static var curve: Animation { .timingCurve(0.22, 0.9, 0.3, 1.12, duration: 1.5) }

    func body(content: Content) -> some View {
        content
            .scaleEffect(x: 1, y: motion.rises && !flag.risen ? 0.001 : 1, anchor: .bottom)
            .onAppear { rise() }
            .onChange(of: trigger) { _, _ in
                var t = Transaction()
                t.disablesAnimations = true
                withTransaction(t) { flag.risen = false }
                rise()
            }
    }

    private func rise() {
        guard motion.rises else { flag.risen = true; return }
        let flag = self.flag, curve = Self.curve.delay(delay)
        DispatchQueue.main.async { withAnimation(curve) { flag.risen = true } }
    }
}

extension View {
    /// The water rises from the bottom when this first shows, and again when `trigger` changes (the week, month or period
    /// shown). Nothing happens while `skyMotion.rises` is off: renders, Reduce Motion, "Gentle motion when idle" off.
    func tideRise<T: Hashable>(on trigger: T, delay: Double = 0) -> some View { modifier(TideRiseModifier(trigger: trigger, delay: delay)) }
    func tideRise(delay: Double = 0) -> some View { modifier(TideRiseModifier(trigger: 0, delay: delay)) }
}

// MARK: Water, its crest and glint

/// A shape filled with the sky's water gradient (top, mid at 55%, bottom). The gradient starts at `top` (0...1 of the
/// shape's height, where the water's surface is) so a shallow pool shows its own top colour, not the bottom's.
struct WaterFilled<S: Shape>: View {
    let shape: S
    var top: CGFloat = 0
    @Environment(\.skyPalette) private var palette

    var body: some View {
        shape.fill(LinearGradient(gradient: palette.waterGradient, startPoint: UnitPoint(x: 0.5, y: top), endPoint: .bottom))
    }
}

/// A shape's top edge drawn as the water's crest (1.6 pt, the crest colour). With `glint` (the main tide of a page: Month's,
/// the Trends and detail charts, Usage's) a glint runs along it every 7 s while the window's motion is on; tanks, pools and
/// small crests keep the line alone.
struct TideCrest<S: Shape>: View {
    let shape: S
    var glint = false
    @Environment(\.skyPalette) private var palette
    @Environment(\.skyMotion) private var motion

    var body: some View {
        ZStack {
            shape.stroke(palette.water.crest.opacity(0.9), lineWidth: 1.6)
            if glint, motion.ambient {
                AmbientTimeline { time in
                    let run = SkyMotion.crestGlint(time: time)
                    shape.trim(from: max(0, run.x - 0.07), to: run.x)
                        .stroke(Color.white, style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
                        .opacity(run.opacity)
                }
            }
        }
    }
}

/// A smooth water surface through `points` (x increasing, in 0...1 of the shape's size, y down), made with
/// `SmoothCurve.monotone` so layers stacked from it don't cross. `closed` is the water below it (to the foot); not, just the
/// surface line, for the crest.
struct SmoothWaterShape: Shape {
    let points: [CGPoint]
    let closed: Bool
    /// The curve through `points`, worked out once when the shape is made, not each time it is drawn (a glint draws it at every tick).
    private let segments: [CurveSegment]

    init(points: [CGPoint], closed: Bool = true) {
        self.points = points
        self.closed = closed
        segments = points.count >= 2 ? SmoothCurve.monotone(points.map { CurvePoint(Double($0.x), Double($0.y)) }) : []
    }

    func path(in rect: CGRect) -> Path {
        func at(_ p: CGPoint) -> CGPoint { CGPoint(x: rect.minX + p.x * rect.width, y: rect.minY + p.y * rect.height) }
        var path = Path()
        guard let first = points.first, points.count >= 2 else { return path }
        path.move(to: at(first))
        for s in segments {
            path.addCurve(to: at(CGPoint(x: s.end.x, y: s.end.y)),
                          control1: at(CGPoint(x: s.control1.x, y: s.control1.y)),
                          control2: at(CGPoint(x: s.control2.x, y: s.control2.y)))
        }
        if closed {
            if let last = points.last { path.addLine(to: CGPoint(x: at(last).x, y: rect.maxY)) }
            path.addLine(to: CGPoint(x: at(first).x, y: rect.maxY))
            path.closeSubpath()
        }
        return path
    }
}

// MARK: Bubbles

/// Bubbles rising from the foot of the view to `surface` (a y in the view) and fading (the mockup's `w22bub`): only in
/// today's tank and today's pool. Still pictures show a few part-way up; live they move with the window's motion, and with
/// motion off there are none.
struct Bubbles: View {
    let count: Int
    let seed: Int
    /// Where the water's surface is, down from the top of this view.
    let surface: CGFloat
    @Environment(\.skyMotion) private var motion
    @Environment(\.renderStyle) private var renderStyle

    var body: some View {
        if motion.ambient {
            AmbientTimeline { time in canvas(time: time) }
        } else if renderStyle == .showcase {
            canvas(time: 1.7)
        }
    }

    private func canvas(time: Double) -> some View {
        Canvas { ctx, size in
            var rnd = SeededRandom("bubbles-\(seed)")
            let foot = size.height - 2
            let travel = max(size.height - surface - 4, 0)
            for _ in 0..<max(count, 0) {
                let x = 6 + rnd.next() * max(size.width - 12, 1)
                let period = 2.2 + rnd.next() * 2.2
                let radius = 1 + rnd.next() * 1.4
                let phase = rnd.next()
                let b = SkyMotion.bubble(time: time, period: period, phase: phase)
                let y = foot - CGFloat(b.rise) * travel
                ctx.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)),
                         with: .color(.white.opacity(b.opacity)))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: The tank

/// A day as a tank of water (`.w22tanks`): a rounded glass tank (radius 12) with water to `fraction` of its height and a
/// gentle wave on top; `future` is an empty dashed outline, `today` a 2 pt outline in the "now" colour (with `bubbles`).
/// Give it the size you want; the caller supplies the label and the VoiceOver words.
struct WaterTank: View {
    var fraction: Double
    var future = false
    var today = false
    var bubbles = false
    var seed = 0
    /// Seconds before this tank's water starts rising (the mockup staggers the days by .12 s).
    var riseDelay = 0.0

    @Environment(\.skyPalette) private var palette

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width, h = proxy.size.height
            let level = WaterTank.surface(height: h, fraction: fraction)
            let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
            ZStack {
                shape.fill(future ? Color.clear : palette.glass)
                if fraction > 0 {
                    ZStack {
                        WaterFilled(shape: TankWave(level: level, closed: true), top: max(level - 5, 0) / max(h, 1))
                        TideCrest(shape: TankWave(level: level, closed: false))
                        if bubbles { Bubbles(count: 7, seed: seed, surface: level) }
                    }
                    .frame(width: w, height: h)
                    .tideRise(delay: riseDelay)
                    .clipShape(shape)
                }
                if today {
                    shape.strokeBorder(palette.now, lineWidth: 2)
                } else {
                    shape.strokeBorder(palette.glassLine, style: StrokeStyle(lineWidth: 1, dash: future ? [4, 4] : []))
                }
            }
        }
    }

    /// The water's surface, down from the tank's top: the tank is full at `fraction` 1 with 4 pt of air above the wave.
    static func surface(height: CGFloat, fraction: Double) -> CGFloat {
        height - (height - 4) * CGFloat(min(max(fraction, 0), 1))
    }
}

/// The tank's water: a wave from 4 pt left of the tank to 4 pt right of it, resting at `level`; `closed` fills down to the
/// foot, not just the surface line.
struct TankWave: Shape {
    var level: CGFloat
    var closed: Bool

    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height, y = level
        var p = Path()
        p.move(to: CGPoint(x: -4, y: y + 2))
        p.addCurve(to: CGPoint(x: w * 0.75, y: y), control1: CGPoint(x: w * 0.25, y: y - 3), control2: CGPoint(x: w * 0.5, y: y + 5))
        p.addCurve(to: CGPoint(x: w + 4, y: y + 1), control1: CGPoint(x: w, y: y - 5), control2: CGPoint(x: w + 4, y: y - 1))
        if closed {
            p.addLine(to: CGPoint(x: w + 4, y: h))
            p.addLine(to: CGPoint(x: -4, y: h))
            p.closeSubpath()
        }
        return p.offsetBy(dx: rect.minX, dy: rect.minY)
    }
}
