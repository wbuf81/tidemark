import CoreImage
import ImageIO
import SwiftUI
import TidemarkCore

/// The photographs behind the space scenes (`scripts/make-scene-images.py` makes them). Each is on black and is added to
/// what is behind it, so none needs an edge.
struct SceneImages {
    let stars, nebula, earth, station: CGImage
    /// The gas and the planet when the limit is used up: the same pictures, lit by embers.
    let nebulaOut, earthOut: CGImage

    /// Nil when the pictures aren't there; the scenes then draw their skies alone.
    static let shared: SceneImages? = {
        guard let stars = load("stars.jpg"), let nebula = load("nebula.jpg"), let earth = load("earth.jpg"), let station = load("station.png"),
              let nebulaOut = embers(nebula), let earthOut = embers(earth) else {
            FileHandle.standardError.write(Data("warning: the space scenes' pictures are missing\n".utf8))
            return nil
        }
        return SceneImages(stars: stars, nebula: nebula, earth: earth, station: station, nebulaOut: nebulaOut, earthOut: earthOut)
    }()

    private static func load(_ name: String) -> CGImage? {
        var folder = Bundle.main.resourceURL?.appendingPathComponent("scenes")
        #if DEBUG
        // `swift run` and the renders have no app bundle around them.
        if let there = folder, !FileManager.default.fileExists(atPath: there.path) { folder = nil }
        folder = folder ?? URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../../Resources/scenes").standardized
        #endif
        guard let url = folder?.appendingPathComponent(name), let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
    }

    private static func embers(_ image: CGImage) -> CGImage? {
        let red = CIImage(cgImage: image).applyingFilter("CIColorMatrix", parameters: [
            "inputRVector": CIVector(x: 0.75, y: 0.5, z: 0.6), "inputGVector": CIVector(x: 0.22, y: 0.14, z: 0.06),
            "inputBVector": CIVector(x: 0.08, y: 0.05, z: 0.08)])
        return CIContext().createCGImage(red, from: red.extent)
    }
}

extension ScenePen {
    func image(_ image: CGImage, _ rect: CGRect) {
        c.draw(Image(decorative: image, scale: 1).interpolation(.medium), in: rect)
    }

    /// Adds light to what is behind.
    var added: ScenePen {
        var p = self
        p.c.blendMode = .plusLighter
        return p
    }

    /// The photographed sky, drifting one way and back so it never shows an end, with a few stars of its own that twinkle.
    func sky(_ s: SceneSpec, twinkling: Int) {
        rect(sceneHex(0x02030A), 0, 0, s.width, SceneMotion.height)
        if let stars = SceneImages.shared?.stars {
            // About a point for two pixels, so its smallest stars still show.
            let w = max(560, s.width * 1.3), h = w * Double(stars.height) / Double(stars.width)
            let sway = 0.5 + 0.5 * sin(s.phase * 0.004)
            faded(0.95).added.image(stars, CGRect(x: -(w - s.width) * sway, y: -(h - SceneMotion.height) * 0.62, width: w, height: h))
        }
        self.stars(s.phase, twinkling, width: s.width)
    }
}

/// In orbit: the planet's horizon is the level. The planet is a photograph turning about its own centre, so its limb stays
/// where it is while the cities pass under it.
enum OrbitScene {
    /// Where the planet is in its picture, in picture heights, from the script that made it.
    private static let centre = CGPoint(x: 0.55 * 1344 / 756, y: 4.2647), radius = 3.9143
    /// Copies this far apart add up to one unbroken planet; the first is this far off the top.
    private static let turn = 0.3596, middle = -0.0161

    static func draw(_ pen: ScenePen, _ s: SceneSpec) {
        let w = s.width, h = SceneMotion.height, y = s.y
        pen.sky(s, twinkling: 12)
        if s.works, !s.out { meteors(pen.clipped(0, 0, w, y), s) }
        let size = 140.0, r = radius * size, cx = w * 0.5, cy = y + r   // the picture's height, in units
        pen.c.fill(ScenePen.circle(cx, cy, r), with: .color(s.out ? sceneHex(0x140304) : sceneHex(0x020A18)))
        if let pictures = SceneImages.shared {
            let light = pen.added, reach = atan2(w / 2, r - h) + turn / 2
            let first = sceneMod(s.phase * 0.0011, turn)
            for n in Int(((-reach - first) / turn).rounded(.down))...Int(((reach - first) / turn).rounded(.up)) {
                let angle = first + Double(n) * turn
                guard abs(angle) < reach + 0.04 else { continue }
                var copy = light
                copy.c.translateBy(x: cx, y: cy)
                copy.c.rotate(by: .radians(angle - middle))
                copy.image(s.out ? pictures.earthOut : pictures.earth,
                           CGRect(x: -centre.x * size, y: -centre.y * size, width: size * 1344 / 756, height: size))
            }
        }
        // A thin bright line of air, so the level reads at a glance.
        pen.c.stroke(ScenePen.circle(cx, cy, r + 0.3), with: .color(s.out ? sceneHex(0xFF8A5C, 0.7) : sceneHex(0x7CC4FF, 0.55)), lineWidth: 0.8)
        station(pen, s, cx: cx, r: r)
    }

    private static func station(_ pen: ScenePen, _ s: SceneSpec, cx: Double, r: Double) {
        guard let picture = SceneImages.shared?.station else { return }
        let wide = 30.0, tall = wide * Double(picture.height) / Double(picture.width)
        let x = sceneMod(s.phase * 1.6 + 62, s.width + 60) - 30, away = x - cx
        var craft = pen
        // Over the horizon while there is sky for it; in front of the planet once there isn't.
        craft.c.translateBy(x: x, y: max(s.y - 12, 13) + away * away / (2 * r))
        craft.c.rotate(by: .radians(away / r - 0.12))
        craft.image(picture, CGRect(x: -wide / 2, y: -tall / 2, width: wide, height: tall))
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

/// A cloud of glowing gas gathers from the foot; its lit edge is the level, with a few wisps above it.
enum NebulaScene {
    /// Where the gas's edge is in its picture, as a part of its height, from the script that made it.
    private static let edge = 0.3979

    static func draw(_ pen: ScenePen, _ s: SceneSpec) {
        let w = s.width, h = SceneMotion.height, p = s.phase
        pen.sky(s, twinkling: s.works ? 6 : 16)
        if s.works, !s.out { warp(pen, s) }
        guard let pictures = SceneImages.shared else { return }
        let gas = s.out ? pictures.nebulaOut : pictures.nebula, shape = Double(gas.width) / Double(gas.height)
        // The gas hides most of the stars behind it.
        pen.c.fill(Path(CGRect(x: 0, y: s.y, width: w, height: max(h - s.y, 0))),
                   with: .linearGradient(Gradient(colors: [sceneHex(0x05030C, 0), sceneHex(0x05030C, 0.8)]), startPoint: CGPoint(x: 0, y: s.y),
                                         endPoint: CGPoint(x: 0, y: s.y + 14)))
        // Two sheets of it drift past each other, the far one larger, fainter and slower.
        sheet(pen.faded(0.3).added, gas, height: 225, shape: shape, y: s.y + 2, x: 60 - p * 0.35, width: w)
        let breath = 0.93 + 0.07 * sin(p * 0.4)
        sheet(pen.faded(s.out ? breath * 0.55 : breath).added, gas, height: 175, shape: shape, y: s.y, x: p * 0.8, width: w)
    }

    /// One sheet with its edge at `y`, repeated across the card. Below the picture's foot there is nothing left to see.
    private static func sheet(_ pen: ScenePen, _ gas: CGImage, height: Double, shape: Double, y: Double, x: Double, width: Double) {
        let wide = height * shape
        var left = sceneMod(x, wide) - wide
        while left < width {
            pen.image(gas, CGRect(x: left, y: y - edge * height, width: wide, height: height))
            left += wide
        }
    }

    /// The stars stretch towards you.
    private static func warp(_ pen: ScenePen, _ s: SceneSpec) {
        for i in 0..<sceneCount(34, s.width) {
            let n = Double(i), angle = SceneMotion.noise(n) * 2 * Double.pi, q = sceneMod(SceneMotion.noise(n + 8) + s.phase * 0.16, 1)
            let near = q * q * s.width * 0.7, far = near + 1 + q * 11, cx = s.width / 2
            pen.line(sceneHex(0xD9E6FF, q), 0.8, (cx + cos(angle) * near, 30 + sin(angle) * near), (cx + cos(angle) * far, 30 + sin(angle) * far))
        }
    }
}
