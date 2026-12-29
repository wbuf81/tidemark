import AppKit
import os
import SwiftUI
import TidemarkCore

/// Tokyo, 1999, in Tokyo Night's colours. The elevated line is the level: the city is lit below it and dark above it.
enum TokyoScene {
    private static let sky = [sceneHex(0x0E0E14), sceneHex(0x1F2340), sceneHex(0x5A4A94)]
    private static let lit = [sceneHex(0x7AA2F7), sceneHex(0xBB9AF7), sceneHex(0xFF9E64), sceneHex(0x7DCFFF)]
    private static let signInk = [sceneHex(0xF7768E), sceneHex(0x7AA2F7), sceneHex(0xFF9E64)]
    private static let signs: [(text: [String], at: Double)] = [(["東", "京"], 0.25), (["酒", "場"], 0.7), (["電", "気"], 0.84)]
    private static let red = sceneHex(0xFF3B30), near = sceneHex(0x0F1019), off = sceneHex(0x262A45)

    static func draw(_ pen: ScenePen, _ s: SceneSpec) {
        let w = s.width, h = SceneMotion.height, p = s.phase, y = s.y
        let haze = s.out ? red.opacity(0.33) : lit[1].opacity(0.33)
        pen.fade(sky, from: 0, to: h, 0, 0, w, h)
        pen.glow(haze, w * 0.17, 38, 60)
        pen.glow(haze, w * 0.87, 46, 44)
        for i in 0...Int(w / 10) {
            let tall = 22 + SceneMotion.noise(Double(i) + 3) * 24
            pen.rect(sceneHex(0x1C1F38), Double(i) * 10 - 3, h - tall, 8.6, tall)
        }
        let towerX = w * 0.475
        tower(pen, x: towerX, dim: y < 60 ? 1 : 0.75, blink: sceneMod(p, 2) < 1)
        city(pen, s, towerX: towerX)
        if !s.out { trains(pen, s) }
        let black = sceneHex(0x05070C), rail = s.out ? red : lit[3]
        for x in stride(from: 8.0, to: w, by: 26) { pen.rect(black, x, y + 1, 1.8, h) }
        pen.rect(black, 0, y - 1, w, 3.2)
        pen.rect(rail.opacity(0.25), 0, y - 2.6, w, 4)
        pen.rect(rail, 0, y - 1.2, w, 1.1)
        neon(pen, s)
        rain(pen, s)
        var scan = Path()
        for k in stride(from: 0.0, to: h, by: 2) { scan.addRect(CGRect(x: 0, y: k, width: w, height: 0.8)) }
        pen.c.fill(scan, with: .color(.black.opacity(0.14)))
    }

    private static func tower(_ pen: ScenePen, x: Double, dim: Double, blink: Bool) {
        let t = pen.faded(dim), ink = signInk[0], h = SceneMotion.height
        for d in [-1.0, 1.0] { t.line(ink, 1.2, (x + d * 13, h), (x + d * 5, 44), (x + d * 1.6, 20), (x, 5)) }
        for i in 0..<9 {
            let ty = 22 + Double(i) * 6.5, half = 1.8 + max(0, ty - 20) * 0.17
            t.line(ink, 0.6, (x - half, ty), (x + half, ty + 5))
            t.line(ink, 0.6, (x + half, ty), (x - half, ty + 5))
        }
        t.rect(sceneHex(0xFFE3D6), x - 5.5, 40, 11, 2.6)
        t.rect(sceneHex(0xFFE3D6), x - 2.6, 22, 5.2, 1.6)
        if blink { pen.glow(sceneHex(0xFF5738), x, 5, 6) }
    }

    /// The near buildings and their windows. Windows of one colour are filled together, so a redraw stays cheap.
    private static func city(_ pen: ScenePen, _ s: SceneSpec, towerX: Double) {
        let h = SceneMotion.height
        var walls = Path(), masts = Path(), darkWindows = Path()
        var bright = [Path(), Path(), Path(), Path()]
        var twinkles: [(CGRect, Int, Double)] = []
        var x = -3.0, i = 0.0
        while x < s.width {
            let width = 10 + SceneMotion.noise(i + 20) * 7, mid = x + width / 2
            let tall = abs(mid - towerX) < 13 ? 15 : 30 + SceneMotion.noise(i + 44) * 26
            let top = h - tall
            walls.addRect(CGRect(x: x, y: top, width: width, height: tall))
            if SceneMotion.noise(i + 9) > 0.5 { masts.addRect(CGRect(x: mid - 0.4, y: top - 6, width: 0.8, height: 6)) }
            for wy in stride(from: top + 3, to: h - 1, by: 3.6) {
                for wx in stride(from: x + 1.6, to: x + width - 1.8, by: 2.9) {
                    let rect = CGRect(x: wx, y: wy, width: 1.6, height: 1.7)
                    guard wy > s.y + 3 else { darkWindows.addRect(rect); continue }
                    let chance = SceneMotion.noise(wx * 3.1 + wy * 7.7)
                    if chance < 0.22 { continue }
                    let color = chance > 0.93 ? 3 : Int(SceneMotion.noise(i * 3 + (wy / 9).rounded(.down)) * 3)
                    if chance > 0.95 { twinkles.append((rect, color, 0.4 + 0.6 * abs(sin(s.phase * 3 + chance * 50)))) }
                    else { bright[color].addRect(rect) }
                }
            }
            x += width + 1
            i += 1
        }
        pen.c.fill(walls, with: .color(near))
        pen.c.fill(masts, with: .color(near))
        pen.c.fill(darkWindows, with: .color(off.opacity(0.55)))
        for (color, path) in bright.enumerated() { pen.c.fill(path, with: .color((s.out ? red : lit[color]).opacity(0.88))) }
        for (rect, color, opacity) in twinkles { pen.c.fill(Path(rect), with: .color((s.out ? red : lit[color]).opacity(opacity))) }
    }

    /// A letter's outline, centred on zero: laying it out as text on every frame cost more than the rest of the city.
    private static func outline(_ letter: String) -> Path {
        outlines.withLock { known in
            if let path = known[letter] { return path }
            let font = NSFont.systemFont(ofSize: 4.8, weight: .bold)
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: letter, attributes: [.font: font]))
            var path = Path()
            for run in CTLineGetGlyphRuns(line) as! [CTRun] {
                // The run's own font: the system's has no Japanese and hands over to one that has.
                let used = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName] as! CTFont
                for i in 0..<CTRunGetGlyphCount(run) {
                    var glyph = CGGlyph(), origin = CGPoint.zero
                    CTRunGetGlyphs(run, CFRange(location: i, length: 1), &glyph)
                    CTRunGetPositions(run, CFRange(location: i, length: 1), &origin)
                    if let shape = CTFontCreatePathForGlyph(used, glyph, nil) {
                        path.addPath(Path(shape), transform: CGAffineTransform(translationX: origin.x, y: origin.y))
                    }
                }
            }
            let box = path.boundingRect
            path = path.applying(CGAffineTransform(translationX: -box.midX, y: -box.midY)).applying(CGAffineTransform(scaleX: 1, y: -1))
            known[letter] = path
            return path
        }
    }
    private static let outlines = OSAllocatedUnfairLock(initialState: [String: Path]())

    private static func neon(_ pen: ScenePen, _ s: SceneSpec) {
        for (i, sign) in signs.enumerated() {
            let tall = Double(sign.text.count) * 5.2 + 2, x = s.width * sign.at, top = SceneMotion.height - tall - 1
            let on = top > s.y - 6 || s.out
            let color = on ? (s.out ? red : signInk[i]) : off
            // The first sign has a bad tube.
            let flicker = on && i == 0 && sceneMod(s.phase, 5) < 0.25 ? 0.35 : 1
            if on { pen.faded(0.6 * flicker).glow(color, x + 3.3, top + tall / 2, 15) }
            pen.rect(sceneHex(0x05060A), x, top, 6.6, tall)
            let tube = pen.faded(flicker)
            tube.c.stroke(Path(CGRect(x: x, y: top, width: 6.6, height: tall)), with: .color(color), lineWidth: 0.7)
            for (n, letter) in sign.text.enumerated() {
                let at = CGAffineTransform(translationX: x + 3.3, y: top + 3.6 + Double(n) * 5.2)
                tube.c.fill(outline(letter).applying(at), with: .color(color))
            }
        }
    }

    private static func trains(_ pen: ScenePen, _ s: SceneSpec) {
        let lap = s.width + (s.works ? 70 : 140)
        for offset in s.works ? [0, lap / 2] : [0] {
            let head = sceneMod(s.phase * (s.works ? 16 : 9) + offset, lap) - 10
            for car in 0..<4 {
                let x = head - Double(car) * 15 - 14
                pen.rect(sceneHex(0xDFE9EE), x, s.y - 6.6, 14, 5.4)
                pen.rect(signInk[0], x, s.y - 2.7, 14, 1)
                for n in 0..<4 { pen.rect(sceneHex(0xFFF2B8), x + 1.2 + Double(n) * 3.2, s.y - 5.6, 2.2, 2) }
            }
            pen.glow(sceneHex(0xFFF6D0), head + 2, s.y - 3, 7)
        }
    }

    private static func rain(_ pen: ScenePen, _ s: SceneSpec) {
        var drops = Path()
        for i in 0..<sceneCount(s.works ? 40 : 20, s.width) {
            let n = Double(i), x = SceneMotion.noise(n) * s.width * 1.1
            let y = sceneMod(SceneMotion.noise(n + 5) * 82 + s.phase * (26 + SceneMotion.noise(n) * 18), 92) - 6
            drops.move(to: CGPoint(x: x, y: y))
            drops.addLine(to: CGPoint(x: x - 1, y: y + 5))
        }
        pen.c.stroke(drops, with: .color(sceneHex(0xD8F6FF, 0.22)), lineWidth: 0.45)
    }
}
