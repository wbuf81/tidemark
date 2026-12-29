import SwiftUI
import TidemarkCore

func sceneHex(_ value: UInt32, _ alpha: Double = 1) -> Color {
    Color(.sRGB, red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255,
          blue: Double(value & 0xFF) / 255, opacity: alpha)
}

/// What one scene draws, as plain values. A scene is 82 units tall whatever the card's height, and `width` units wide.
struct SceneSpec {
    var theme: WidgetTheme
    var width: Double
    /// The level's height from the top, in scene units (see `SceneMotion.level`).
    var y: Double
    /// How far the animation has run.
    var phase: Double
    var works = false
    /// The limit the level shows is used up: the scene turns red.
    var out = false
    /// An old reading's scene is faint.
    var old = false
}

/// The few strokes every scene is made of, over a `GraphicsContext`.
struct ScenePen {
    var c: GraphicsContext

    func rect(_ color: Color, _ x: Double, _ y: Double, _ w: Double, _ h: Double) {
        c.fill(Path(CGRect(x: x, y: y, width: w, height: h)), with: .color(color))
    }

    /// A rectangle filled top to bottom with evenly spaced colours running from `y0` to `y1`.
    func fade(_ colors: [Color], from y0: Double, to y1: Double, _ x: Double, _ y: Double, _ w: Double, _ h: Double) {
        fill(Path(CGRect(x: x, y: y, width: w, height: h)), colors, from: y0, to: y1)
    }

    func fill(_ path: Path, _ colors: [Color], from y0: Double, to y1: Double) {
        c.fill(path, with: .linearGradient(Gradient(colors: colors), startPoint: CGPoint(x: 0, y: y0), endPoint: CGPoint(x: 0, y: y1)))
    }

    func glow(_ color: Color, _ x: Double, _ y: Double, _ r: Double) {
        c.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
               with: .radialGradient(Gradient(colors: [color, color.opacity(0)]), center: CGPoint(x: x, y: y), startRadius: 0, endRadius: r))
    }

    func line(_ color: Color, _ width: Double, _ points: (Double, Double)...) {
        c.stroke(Self.path(points), with: .color(color), lineWidth: width)
    }

    func shape(_ color: Color, _ points: [(Double, Double)]) {
        var p = Self.path(points)
        p.closeSubpath()
        c.fill(p, with: .color(color))
    }

    static func path(_ points: [(Double, Double)]) -> Path {
        var p = Path()
        for (i, q) in points.enumerated() {
            let point = CGPoint(x: q.0, y: q.1)
            if i == 0 { p.move(to: point) } else { p.addLine(to: point) }
        }
        return p
    }

    static func circle(_ x: Double, _ y: Double, _ r: Double) -> Path {
        Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    }

    func faded(_ opacity: Double) -> ScenePen {
        var p = self
        p.c.opacity = c.opacity * opacity
        return p
    }

    func clipped(_ path: Path) -> ScenePen {
        var p = self
        p.c.clip(to: path)
        return p
    }

    func clipped(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> ScenePen {
        clipped(Path(CGRect(x: x, y: y, width: max(w, 0), height: max(h, 0))))
    }

    /// `count` twinkling stars for a card 120 wide (more on a wider one), above `below`.
    func stars(_ p: Double, _ count: Int, width: Double, below: Double = SceneMotion.height) {
        for i in 0..<sceneCount(count, width) {
            let n = Double(i), size = SceneMotion.noise(n + 70) > 0.85 ? 1.1 : 0.6
            rect(.white.opacity(0.35 + 0.6 * abs(sin(p * 0.7 + n * 2))), SceneMotion.noise(n) * width, SceneMotion.noise(n + 9) * below, size, size)
        }
    }
}

/// How many of something a scene `width` wide needs, for `count` on a card 120 wide.
func sceneCount(_ count: Int, _ width: Double) -> Int { max(Int((Double(count) * width / 120).rounded()), 1) }

func sceneMod(_ a: Double, _ b: Double) -> Double {
    let r = a.truncatingRemainder(dividingBy: b)
    return r < 0 ? r + b : r
}

enum SceneDrawing {
    /// Draws the scene over the whole canvas, then the soft shade the words stand on.
    static func draw(_ context: GraphicsContext, size: CGSize, spec s: SceneSpec) {
        var ctx = context
        let k = size.height / SceneMotion.height
        ctx.scaleBy(x: k, y: k)
        var pen = ScenePen(c: ctx)
        pen.rect(sceneHex(0x0B0D16), 0, 0, s.width, SceneMotion.height)
        if s.old { pen = pen.faded(0.38) }
        switch s.theme {
        case .water: break
        case .tokyo: TokyoScene.draw(pen, s)
        case .orbit: OrbitScene.draw(pen, s)
        case .nebula: NebulaScene.draw(pen, s)
        case .drive: DriveScene.draw(pen, s)
        case .blocks: BlocksScene.draw(pen, s)
        }
        let dark = sceneHex(0x05030C)
        // The blocks are bright edge to edge, so their words need more.
        let shade = s.theme == .blocks ? 0.6 : 0.52
        // Full strength from the plan's name to the 5-hour bar, gone by the foot, where the scene shows clear.
        let stops = [(0.0, shade * 0.6), (0.12, shade), (0.76, shade), (0.97, 0)].map { Gradient.Stop(color: dark.opacity($0.1), location: $0.0) }
        ctx.fill(Path(CGRect(x: 0, y: 0, width: s.width, height: SceneMotion.height)),
                 with: .linearGradient(Gradient(stops: stops), startPoint: .zero, endPoint: CGPoint(x: 0, y: SceneMotion.height)))
    }
}
