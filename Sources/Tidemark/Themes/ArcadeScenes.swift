import SwiftUI
import TidemarkCore

/// An eighties sunset over a neon grid: the grid's horizon is the level.
enum DriveScene {
    static func draw(_ pen: ScenePen, _ s: SceneSpec) {
        let w = s.width, h = SceneMotion.height, p = s.phase, y = s.y
        pen.fade([sceneHex(0x170B3B), sceneHex(0x6B1D7C), sceneHex(0xFF6B8B)], from: 0, to: max(y, 20), 0, 0, w, h)
        pen.stars(p, 22, width: w, below: max(y, 0) * 0.6)
        if !s.out { sun(pen, x: w * 0.62, y: y, p) }
        let hills = sceneHex(0x2B0F4D)
        pen.shape(hills, [(0, y), (0, y - 9), (10, y - 15), (19, y - 6), (30, y - 12), (40, y - 3), (48, y)])
        pen.shape(hills, [(w - 26, y), (w - 20, y - 5), (w - 11, y - 13), (w, y - 8), (w, y)])
        grid(pen, s)
        pen.line(sceneHex(0x5DF2FF, 0.25), 4, (0, y), (w, y))
        pen.line(sceneHex(0xA9F8FF), 1, (0, y), (w, y))
        if !s.out, y < 62 { car(pen, s) }
    }

    private static func sun(_ pen: ScenePen, x: Double, y: Double, _ p: Double) {
        let sky = pen.clipped(0, 0, 10_000, y).clipped(ScenePen.circle(x, y - 5, 25))
        sky.fade([sceneHex(0xFFE45C), sceneHex(0xFF7A4D), sceneHex(0xFF2E88)], from: y - 30, to: y, x - 25, y - 32, 50, 36)
        for i in 0..<6 {
            let q = sceneMod(Double(i) / 6 + p * 0.03, 1)
            sky.rect(sceneHex(0x7B2280), x - 25, y - 20 + q * 20, 50, 0.5 + q * 2.2)
        }
    }

    private static func grid(_ pen: ScenePen, _ s: SceneSpec) {
        let w = s.width, h = SceneMotion.height, y = s.y, ink = s.out ? sceneHex(0xFF4A5E) : sceneHex(0xFF4FD0)
        pen.fade([s.out ? sceneHex(0x4A0820) : sceneHex(0x3A0D63), sceneHex(0x120428)], from: y, to: h, 0, y, w, h - y)
        let floor = pen.clipped(0, y, w, h - y)
        var lanes = Path()
        let half = Int(w / 14) + 1
        for i in -half...half {
            lanes.move(to: CGPoint(x: w / 2 + Double(i) * 7, y: y))
            lanes.addLine(to: CGPoint(x: w / 2 + Double(i) * 38, y: y + 60))
        }
        floor.c.stroke(lanes, with: .color(ink.opacity(0.75)), lineWidth: 0.6)
        for i in 0..<9 {
            let q = sceneMod(Double(i) / 9 + s.phase * 0.09, 1), at = y + q * q * 66
            floor.line(ink.opacity(0.3 + 0.5 * q), 0.4 + q * 0.7, (0, at), (w, at))
        }
    }

    private static func car(_ pen: ScenePen, _ s: SceneSpec) {
        let x = s.width / 2 + sin(s.phase * 0.35) * 7, b = 77 + (s.works ? sin(s.phase * 5) * 0.3 : 0)
        let outline: [(Double, Double)] = [(-10, 0), (-10, -5), (-7, -6), (-4.8, -10), (4.8, -10), (7, -6), (10, -5), (10, 0)]
        pen.shape(sceneHex(0x0C0418), outline.map { (x + $0.0, b + $0.1) })
        pen.rect(sceneHex(0x5DF2FF), x - 4, b - 9, 8, 2.4)
        let brake = sceneHex(0xFF2F55)
        for side in [-6.5, 6.5] {
            pen.rect(brake, x + side - 2.4, b - 4.4, 4.8, 1.6)
            pen.glow(brake.opacity(0.6), x + side, b - 3.6, s.works ? 8 : 5)
            if s.works { pen.rect(brake.opacity(0.4), x + side - 2, b, 4, 5) }
        }
    }
}

/// An arcade cabinet: pieces drop in and pile up, and the pile is the level.
enum BlocksScene {
    private static let inks = [(0x3A63D8, 0x6F93FF, 0x26439A), (0xC23A64, 0xFF7D9F, 0x83203F), (0x248A70, 0x5FD3B1, 0x155A48),
                               (0xA8631F, 0xF0A552, 0x6F3E0E)].map(shades)
    private static let red = shades((0x8C2030, 0xD9485A, 0x571320))
    private static let pieces: [[(Double, Double)]] = [[(0, 0), (1, 0), (2, 0), (1, 1)], [(0, 0), (1, 0), (0, 1), (1, 1)],
                                                       [(0, 0), (0, 1), (0, 2), (1, 2)], [(0, 0), (1, 0), (2, 0), (3, 0)]]

    private static func shades(_ v: (UInt32, UInt32, UInt32)) -> [Color] { [sceneHex(v.0), sceneHex(v.1), sceneHex(v.2)] }

    /// The blocks of one colour, drawn together: the face, the lit top and left edges, the shaded foot and right.
    private struct Pile {
        var face = Path(), lit = Path(), shade = Path()

        mutating func add(_ x: Double, _ y: Double) {
            face.addRect(CGRect(x: x, y: y, width: 5.7, height: 5.7))
            lit.addRect(CGRect(x: x, y: y, width: 5.7, height: 1))
            lit.addRect(CGRect(x: x, y: y + 1, width: 1, height: 3.7))
            shade.addRect(CGRect(x: x, y: y + 4.7, width: 5.7, height: 1))
            shade.addRect(CGRect(x: x + 4.7, y: y + 1, width: 1, height: 3.7))
        }

        func draw(_ pen: ScenePen, _ ink: [Color]) {
            pen.c.fill(face, with: .color(ink[0]))
            pen.c.fill(lit, with: .color(ink[1]))
            pen.c.fill(shade, with: .color(ink[2]))
        }
    }

    static func draw(_ pen: ScenePen, _ s: SceneSpec) {
        let w = s.width, h = SceneMotion.height, p = s.phase
        pen.rect(sceneHex(0x0D0F1C), 0, 0, w, h)
        let columns = Int((w / 6).rounded(.up)), rows = max(Int(((h - s.y) / 6).rounded()), 0)
        var dots = Path()
        for i in 0..<columns { for j in 0..<14 { dots.addRect(CGRect(x: Double(i) * 6 + 2.6, y: h - Double(j) * 6 - 3.4, width: 0.8, height: 0.8)) } }
        pen.c.fill(dots, with: .color(sceneHex(0x181B2E)))
        var piles = [Pile(), Pile(), Pile(), Pile()]
        for j in 0..<rows {
            for i in 0..<columns {
                // The top row has gaps, still to be filled.
                if j == rows - 1, !s.out, SceneMotion.noise(Double(i) + 77) < 0.3 { continue }
                piles[Int(SceneMotion.noise(Double((i + j * 2) / 3 + j * 17)) * 4)].add(Double(i) * 6, h - Double(j + 1) * 6)
            }
        }
        for (i, pile) in piles.enumerated() { pile.draw(pen, s.out ? red : inks[i]) }
        if s.out {
            if sceneMod(p, 1.6) < 0.8 { pen.rect(.white.opacity(0.12), 0, 0, w, h) }
        } else {
            falling(pen, s, columns: columns, rows: rows)
            if s.works, rows > 1, sceneMod(p, 12) < 1.2 {
                pen.rect(.white.opacity(1 - sceneMod(p, 12) / 1.2), 0, h - Double(rows - 1) * 6, w, 5.7)
            }
        }
    }

    private static func falling(_ pen: ScenePen, _ s: SceneSpec, columns: Int, rows: Int) {
        let h = SceneMotion.height, span = Double(max(3, 14 - rows)), lanes = s.works ? 2 : 1
        let well = pen.clipped(0, 0, s.width, h - Double(rows) * 6)
        for n in 0..<lanes {
            let t = s.phase * 1.5 + Double(n) * span / 2, run = (t / span).rounded(.down), step = sceneMod(t, span).rounded(.down)
            let kind = Int(SceneMotion.noise(run + Double(n) * 31) * 4)
            let room = Double(max(columns / lanes - 4, 1))
            let left = Double(n * columns / lanes) + (SceneMotion.noise(run * 3 + Double(n)) * room).rounded(.down)
            var pile = Pile()
            for q in pieces[kind] { pile.add((left + q.0) * 6, h - 84 + (step + q.1 - 1) * 6) }
            pile.draw(well, inks[kind])
        }
    }
}
