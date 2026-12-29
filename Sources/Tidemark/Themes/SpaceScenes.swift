import SwiftUI
import TidemarkCore

/// In orbit: the planet's horizon is the level.
enum OrbitScene {
    static func draw(_ pen: ScenePen, _ s: SceneSpec) {
        let w = s.width, h = SceneMotion.height, p = s.phase, y = s.y
        pen.fade([sceneHex(0x04050F), sceneHex(0x0C1636)], from: 0, to: h, 0, 0, w, h)
        pen.stars(p, 40, width: w)
        // Flat enough that the sides of a wide card stay near the level.
        let r = max(190, w * 1.6), cx = w * 0.55, cy = y + r
        let ink = s.out ? [sceneHex(0xFFB27A), sceneHex(0xD8401F), sceneHex(0x4D0B12)] : [sceneHex(0x8FF0E4), sceneHex(0x1C7F9C), sceneHex(0x0B2850)]
        for i in 1...4 { pen.c.fill(ScenePen.circle(cx, cy, r + Double(i) * 1.7), with: .color(ink[0].opacity(0.1))) }
        let disc = ScenePen.circle(cx, cy, r), land = pen.clipped(disc)
        land.fade(ink, from: y, to: y + 60, 0, y - 2, w, h - y + 4)
        let sweep = 225 / r
        for i in 0..<sceneCount(20, w) {
            let n = Double(i)
            let angle = -Double.pi / 2 + sceneMod(SceneMotion.noise(n) * sweep + p * (0.006 + SceneMotion.noise(n + 2) * 0.006), sweep) - sweep / 2
            var cloud = Path()
            cloud.addArc(center: CGPoint(x: cx, y: cy), radius: r - 4 - SceneMotion.noise(n + 30) * 62, startAngle: .radians(angle),
                         endAngle: .radians(angle + (7 + SceneMotion.noise(n + 16) * 24) / r), clockwise: false)
            land.c.stroke(cloud, with: .color((s.out ? sceneHex(0xFFD27A) : .white).opacity(0.1 + SceneMotion.noise(n + 60) * 0.2)),
                          style: StrokeStyle(lineWidth: 0.8 + SceneMotion.noise(n + 1) * 2.2, lineCap: .round))
        }
        var lights = Path()
        for i in 0..<sceneCount(46, w) {
            let n = Double(i), town = Double(i / 9)
            let x = sceneMod(SceneMotion.noise(town + 3) * (w + 20) + p * 0.9 + (SceneMotion.noise(n) - 0.5) * 17, w + 30) - 15
            lights.addRect(CGRect(x: x, y: y + 36 + SceneMotion.noise(town + 80) * 30 + (SceneMotion.noise(n + 7) - 0.5) * 7, width: 0.8, height: 0.8))
        }
        land.c.fill(lights, with: .color(sceneHex(0xFFD98C, 0.85)))
        pen.c.stroke(disc, with: .color(ink[0]), lineWidth: 1.1)
        satellite(pen, s, cx: cx, r: r)
        if s.works, !s.out { meteors(pen.clipped(0, 0, w, y), s) }
    }

    private static func satellite(_ pen: ScenePen, _ s: SceneSpec, cx: Double, r: Double) {
        let x = sceneMod(s.phase * 4, s.width + 30) - 15, away = x - cx
        var sat = pen
        sat.c.translateBy(x: x, y: s.y - 13 + away * away / (2 * r))
        sat.c.rotate(by: .radians(away / r))
        sat.rect(sceneHex(0x6EA8FF), -6, -1.3, 4, 2.6)
        sat.rect(sceneHex(0x6EA8FF), 2, -1.3, 4, 2.6)
        sat.rect(.white, -1.6, -1.6, 3.2, 3.2)
    }

    private static func meteors(_ sky: ScenePen, _ s: SceneSpec) {
        for i in 0..<2 {
            let q = sceneMod(s.phase * 0.28 + Double(i) * 0.5, 1)
            let head = CGPoint(x: s.width + 10 - q * (s.width + 50), y: -5 + Double(i) * 8 + q * 46)
            let tail = CGPoint(x: head.x + 22, y: head.y - 6)
            var streak = Path()
            streak.move(to: head)
            streak.addLine(to: tail)
            sky.c.stroke(streak, with: .linearGradient(Gradient(colors: [.white, .white.opacity(0)]), startPoint: head, endPoint: tail), lineWidth: 1.3)
        }
    }
}

/// A cloud of glowing gas gathers from the foot; its lit edge is the level.
enum NebulaScene {
    static func draw(_ pen: ScenePen, _ s: SceneSpec) {
        let w = s.width, h = SceneMotion.height, p = s.phase
        pen.rect(sceneHex(0x07061A), 0, 0, w, h)
        if s.works, !s.out { warp(pen, s) }
        pen.stars(p, s.works ? 14 : 44, width: w)
        ringed(pen, x: w - 17, y: 15)   // the rising gas covers it
        let gas = s.out ? [sceneHex(0xE0452F), sceneHex(0x8C1836), sceneHex(0x3C0B20)] : [sceneHex(0xC0469F), sceneHex(0x5B2BB0), sceneHex(0x1D1466)]
        let puffs = s.out ? [sceneHex(0xFF5A3C, 0.6), sceneHex(0xC21F3A, 0.6), sceneHex(0xFF9B52, 0.6)]
            : [sceneHex(0xE0469B, 0.6), sceneHex(0x6A3FD6, 0.6), sceneHex(0x2AA4C9, 0.6)]
        func edge(_ layer: Double, _ drop: Double) -> [(Double, Double)] {
            stride(from: 0, through: w + 4, by: 4).map { x in
                (x, s.y + drop + sin(x * 0.07 + p * 0.5 + layer) * 3 + sin(x * 0.16 - p * 0.35 + layer * 2) * 1.8)
            }
        }
        func body(_ line: [(Double, Double)]) -> Path { ScenePen.path([(0, h + 6)] + line + [(w + 4, h + 6)]) }
        for (layer, (drop, opacity)) in [(-4.0, 0.25), (-1.5, 0.6), (0.0, 1.0)].enumerated() {
            pen.faded(opacity).fill(body(edge(Double(layer), drop)), gas, from: s.y, to: h)
        }
        let front = edge(2, 0), inside = pen.clipped(body(front))
        for i in 0..<sceneCount(9, w) {
            let n = Double(i)
            inside.glow(puffs[i % 3], sceneMod(SceneMotion.noise(n) * w + p * (i % 2 == 1 ? 1.6 : -1.2), w + 40) - 20,
                        s.y + 8 + SceneMotion.noise(n + 4) * (h - s.y), 18 + SceneMotion.noise(n) * 16)
        }
        for i in 0..<sceneCount(18, w) {
            let n = Double(i)
            inside.rect(.white.opacity(0.3 + 0.6 * abs(sin(p + n))), sceneMod(SceneMotion.noise(n + 50) * w + p, w),
                        s.y + 5 + SceneMotion.noise(n + 90) * (h - s.y), 0.9, 0.9)
        }
        pen.c.stroke(ScenePen.path(front), with: .color(s.out ? sceneHex(0xFFB38A) : sceneHex(0xFF9FE0)), lineWidth: 1)
    }

    /// The stars stretch towards you.
    private static func warp(_ pen: ScenePen, _ s: SceneSpec) {
        for i in 0..<sceneCount(34, s.width) {
            let n = Double(i), angle = SceneMotion.noise(n) * 2 * Double.pi, q = sceneMod(SceneMotion.noise(n + 8) + s.phase * 0.16, 1)
            let near = q * q * s.width * 0.7, far = near + 1 + q * 11, cx = s.width / 2
            pen.line(sceneHex(0xD9E6FF, q), 0.8, (cx + cos(angle) * near, 30 + sin(angle) * near), (cx + cos(angle) * far, 30 + sin(angle) * far))
        }
    }

    private static func ringed(_ pen: ScenePen, x: Double, y: Double) {
        var planet = pen
        planet.c.translateBy(x: x, y: y)
        planet.c.rotate(by: .radians(-0.4))
        planet.c.fill(ScenePen.circle(0, 0, 5), with: .color(sceneHex(0xF3C98B)))
        let ring = ScenePen.path((0...16).map { i in
            let a = 0.25 + Double(i) / 16 * (Double.pi - 0.5)
            return (cos(a) * 9.5, sin(a) * 2.5)
        })
        planet.c.stroke(ring, with: .color(sceneHex(0xFFE9C4)), lineWidth: 1.1)
    }
}
