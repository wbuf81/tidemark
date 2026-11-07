import AppKit
import SwiftUI
import TidemarkCore

// The 1.1 README's compositions: the hero, the window tiles, the share card and the sky GIF's frames. Every window
// in them is the real view drawn by the render (settled, the water risen), laid on a sky of drawn shapes.

/// A small seeded generator, so a picture's stars and glitter are the same on every run.
struct ReadmeRandom {
    private var state: UInt64
    init(_ seed: UInt64) { state = seed &* 6364136223846793005 &+ 1442695040888963407 }
    mutating func next() -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat(state >> 11) / CGFloat(UInt64(1) << 53)
    }
    mutating func range(_ low: CGFloat, _ high: CGFloat) -> CGFloat { low + (high - low) * next() }
}

private func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> Color {
    Color(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255).opacity(Double(alpha))
}

/// Stars scattered over the top `height` points of a `size` picture.
struct ReadmeStars: View {
    var size: CGSize
    var height: CGFloat
    var count: Int
    var seed: UInt64
    var body: some View {
        Canvas { context, _ in
            var random = ReadmeRandom(seed)
            for _ in 0..<count {
                let x = random.range(0, size.width)
                let y = random.range(0, height)
                let r = random.range(0.6, 2.0)
                let a = random.range(0.3, 0.9)
                context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(.white.opacity(Double(a))))
            }
        }
        .frame(width: size.width, height: size.height)
    }
}

/// The sea and the sky above it, as the hero and the share card draw them: a gradient, stars, the sun or moon with its
/// halo, one or two swells of water, a bright line along the nearest one and the glitter under the orb.
struct ReadmeSeaScene: View {
    struct Swell {
        var base: CGFloat, amp: CGFloat, period: CGFloat, zero: CGFloat
        /// A flat wash (colour, opacity) or the water gradient.
        var wash: (UInt32, CGFloat)?
        var crest = false
    }
    var size: CGSize
    var night: Bool
    var sky: [(UInt32, CGFloat)]
    var starsHeight: CGFloat
    var starCount: Int
    var orb: CGPoint
    var orbRadius: CGFloat
    var haloRadius: CGFloat
    var haloAlpha: CGFloat
    var swells: [Swell]
    var glitterTop: CGFloat
    var glitterRows: Int
    var seed: UInt64

    private func y(_ s: Swell, _ x: CGFloat) -> CGFloat { s.base - s.amp * CGFloat(sin(Double(2 * CGFloat.pi * (x - s.zero) / s.period))) }

    private func path(_ s: Swell, closed: Bool) -> Path {
        var p = Path()
        if closed { p.move(to: CGPoint(x: 0, y: size.height)) }
        var x: CGFloat = 0
        var first = true
        while x <= size.width + 0.5 {
            let point = CGPoint(x: x, y: y(s, x))
            if first && !closed { p.move(to: point) } else { p.addLine(to: point) }
            first = false
            x += 5
        }
        if closed { p.addLine(to: CGPoint(x: size.width, y: size.height)); p.closeSubpath() }
        return p
    }

    var body: some View {
        let top = sky.map { Gradient.Stop(color: rgb($0.0), location: $0.1) }
        ZStack(alignment: .topLeading) {
            LinearGradient(stops: top, startPoint: .top, endPoint: .bottom)
            ReadmeStars(size: size, height: starsHeight, count: starCount, seed: seed)
            Canvas { context, _ in
                let glow = night ? rgb(0xC9D6FF) : rgb(0xFF8650)
                context.fill(Path(ellipseIn: CGRect(x: orb.x - haloRadius, y: orb.y - haloRadius, width: 2 * haloRadius, height: 2 * haloRadius)),
                             with: .radialGradient(Gradient(colors: [glow.opacity(Double(haloAlpha)), glow.opacity(0)]), center: orb, startRadius: 0, endRadius: haloRadius))
                let core = CGRect(x: orb.x - orbRadius, y: orb.y - orbRadius, width: 2 * orbRadius, height: 2 * orbRadius)
                context.fill(Path(ellipseIn: core), with: .color(night ? rgb(0xF3EFDF) : rgb(0xFFB36E)))
                if night {
                    // The crescent: a disc of the sky's own colour over the moon's shoulder.
                    let cut = CGRect(x: orb.x + 12 - 31, y: orb.y - 8 - 31, width: 62, height: 62)
                    context.fill(Path(ellipseIn: cut), with: .color(rgb(0x0A1030)))
                }
                for s in swells {
                    let bottom = size.height
                    let water: GraphicsContext.Shading
                    if let wash = s.wash {
                        water = .color(rgb(wash.0, wash.1))
                    } else {
                        let stops: [Color] = night ? [rgb(0x3D61B6), rgb(0x21408C), rgb(0x0C1B52)] : [rgb(0xC2717F), rgb(0x7550A6), rgb(0x2B3590)]
                        water = .linearGradient(Gradient(colors: stops), startPoint: CGPoint(x: 0, y: s.base - s.amp), endPoint: CGPoint(x: 0, y: bottom))
                    }
                    context.fill(path(s, closed: true), with: water)
                    if s.crest {
                        context.stroke(path(s, closed: false), with: .color((night ? rgb(0xD3DEFF) : rgb(0xFFE1CC)).opacity(0.85)), lineWidth: 2)
                    }
                }
                var random = ReadmeRandom(seed &+ 7)
                for i in 0..<glitterRows {
                    let w = CGFloat(6 + 3 * i)
                    let x = orb.x - w / 2 + random.range(-9, 7)
                    let rect = CGRect(x: x, y: glitterTop + CGFloat(i) * 7, width: w, height: 2)
                    context.fill(Path(roundedRect: rect, cornerRadius: 1),
                                 with: .color((night ? rgb(0xDCE6FF) : rgb(0xFFC79A)).opacity(Double(random.range(0.3, 0.75)))))
                }
            }
        }
        .frame(width: size.width, height: size.height)
        .clipped()
    }
}

/// A picture of a window or pane, rounded and cut to `height`, lifted off its sky.
struct ReadmeFramed: View {
    let rep: NSBitmapImageRep
    var width: CGFloat
    var height: CGFloat
    var radius: CGFloat
    var dark: Bool
    var shadowAlpha: CGFloat = 0.45
    var body: some View {
        let ratio = CGFloat(rep.pixelsHigh) / CGFloat(rep.pixelsWide)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        Group {
            if let cg = rep.cgImage {
                Image(decorative: cg, scale: 1).resizable().interpolation(.high)
            } else { Color.clear }
        }
        .frame(width: width, height: width * ratio)
        .frame(width: width, height: height, alignment: .top)
        .clipShape(shape)
        .overlay(shape.strokeBorder(dark ? Color.white.opacity(0.14) : rgb(0x0F1E3C, 0.10), lineWidth: 1))
        .shadow(color: rgb(0x0A1432, shadowAlpha), radius: 28, y: 20)
    }
}

/// The soft sky behind a window tile: the day's blue by day, the night's navy with stars by night.
struct ReadmeTileSky: View {
    var dark: Bool
    var body: some View {
        let stops: [Gradient.Stop] = dark
            ? [.init(color: rgb(0x03050E), location: 0), .init(color: rgb(0x0C1330), location: 0.55), .init(color: rgb(0x1B2552), location: 1)]
            : [.init(color: rgb(0x8EC2FF), location: 0), .init(color: rgb(0xC4E2FF), location: 0.55), .init(color: rgb(0xEEF6FF), location: 1)]
        ZStack {
            LinearGradient(stops: stops, startPoint: .top, endPoint: .bottom)
            if dark { ReadmeStars(size: ReadmeTile.size, height: 195, count: 34, seed: 11) }
        }
        .frame(width: ReadmeTile.size.width, height: ReadmeTile.size.height)
    }
}

/// A window tile: the window (or pane) on a soft sky, centred, 48 points from the top and cut by the tile's foot.
struct ReadmeWindowTile: View {
    let rep: NSBitmapImageRep
    var dark: Bool
    var width: CGFloat
    var body: some View {
        ZStack(alignment: .top) {
            ReadmeTileSky(dark: dark)
            ReadmeFramed(rep: rep, width: width, height: ReadmeTile.size.height, radius: 16, dark: dark, shadowAlpha: dark ? 0.85 : 0.45)
                .padding(.top, 48)
        }
        .frame(width: ReadmeTile.size.width, height: ReadmeTile.size.height, alignment: .top)
        .clipped()
    }
}

/// One of the widget's water cards at twice its size, as Usage draws it, under the given sky.
struct ReadmeWaterCard: View {
    @ObservedObject var model: AppModel
    var index: Int
    var band: SkyBand
    var body: some View {
        let k: CGFloat = 2
        let fit = WaterLayout.fit(room: 82, compact: false)
        if model.orgs.indices.contains(index) {
            WaterCardView(data: model.waterData(for: model.orgs[index]), choices: model.waterChoices, width: 120, fit: fit,
                          compact: false, k: k, windowRuns: true)
                .frame(width: 120 * k, height: 82 * k)
                .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
                .shadow(color: rgb(0x06041E, 0.8), radius: 14, y: 12)
                .environment(\.renderSkyBand, band)
        }
    }
}

/// The hero: the Week window at sunset (night in the dark picture) and the two water cards on the sea.
struct ReadmeHeroScene: View {
    static let size = CGSize(width: 1280, height: 600)
    let window: NSBitmapImageRep
    @ObservedObject var model: AppModel
    var night: Bool
    var body: some View {
        let band: SkyBand = night ? .night : .sunset
        ZStack(alignment: .topLeading) {
            ReadmeSeaScene(size: Self.size, night: night,
                           sky: night ? [(0x02040C, 0), (0x0A1030, 0.55), (0x1B2552, 0.84)]
                                      : [(0x2A2160, 0), (0x5A3880, 0.34), (0x9C4C7C, 0.58), (0xD9746A, 0.74), (0xEE8A5C, 0.84)],
                           starsHeight: 300, starCount: 32, orb: CGPoint(x: 1090, y: 420), orbRadius: 36, haloRadius: 150, haloAlpha: 0.7,
                           swells: [.init(base: 470, amp: 8, period: 260, zero: 85, wash: nil, crest: true)],
                           glitterTop: 500, glitterRows: 13, seed: night ? 5 : 3)
            ReadmeFramed(rep: window, width: 760, height: 502, radius: 18, dark: true, shadowAlpha: 0.9)
                .offset(x: 96, y: 44)
            ReadmeWaterCard(model: model, index: 0, band: band)
                .rotationEffect(.degrees(-3))
                .position(x: 880 + 118, y: 200 + 81)
            ReadmeWaterCard(model: model, index: 1, band: band)
                .rotationEffect(.degrees(2.5))
                .position(x: 960 + 118, y: 330 + 81)
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }
}

/// The share card (1280 x 640 points): the name, the line, the pills, the Trends window at sunset tilted on the
/// right, the two water cards on the sea and the sun going down.
struct ReadmeShareCard: View {
    static let size = CGSize(width: 1280, height: 640)
    let trends: NSBitmapImageRep
    @ObservedObject var model: AppModel
    var body: some View {
        ZStack(alignment: .topLeading) {
            ReadmeSeaScene(size: Self.size, night: false,
                           sky: [(0x2A2160, 0), (0x5A3880, 0.34), (0x9C4C7C, 0.58), (0xD9746A, 0.74), (0xEE8A5C, 0.82)],
                           starsHeight: 330, starCount: 36, orb: CGPoint(x: 548, y: 486), orbRadius: 46, haloRadius: 170, haloAlpha: 0.75,
                           swells: [.init(base: 486, amp: 7, period: 220, zero: 115, wash: (0xFFB088, 0.35)),
                                    .init(base: 496, amp: 9, period: 300, zero: 85, wash: nil, crest: true)],
                           glitterTop: 490, glitterRows: 20, seed: 21)
            ReadmeFramed(rep: trends, width: 580, height: 412, radius: 20, dark: true, shadowAlpha: 0.85)
                .rotationEffect(.degrees(2.2))
                .position(x: 640 + 290, y: 58 + 206)
            ReadmeWaterCard(model: model, index: 0, band: .sunset)
                .rotationEffect(.degrees(-4))
                .position(x: 640 + 118, y: 398 + 81)
            ReadmeWaterCard(model: model, index: 1, band: .sunset)
                .rotationEffect(.degrees(2))
                .position(x: 890 + 118, y: 428 + 81)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 20) {
                    ReadmeIcon(size: 84)
                    Text("Tidemark").font(.system(size: 96, weight: .heavy)).kerning(-3.4).foregroundStyle(.white)
                        .lineLimit(1).fixedSize()
                }
                .frame(height: 96)
                Text("Your Claude Code week,\nas a tide under your sky.")
                    .font(.system(size: 36, weight: .semibold)).foregroundStyle(rgb(0xFFF4EC))
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 22)
                Text("Water that rises as you use your plans, batteries in the menu bar, and a window that tells you what your week meant.")
                    .font(.system(size: 20)).foregroundStyle(rgb(0xFFECE2, 0.86)).lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 16)
                HStack(spacing: 10) {
                    pill("Free", solid: true)
                    pill("macOS 14+", solid: false)
                    pill("No account, no server", solid: false)
                }
                .padding(.top, 22)
            }
            .frame(width: 560, alignment: .leading)
            .offset(x: 72, y: 96)
        }
        .frame(width: Self.size.width, height: Self.size.height)
    }

    private func pill(_ text: String, solid: Bool) -> some View {
        Text(text).font(.system(size: 17, weight: .semibold))
            .foregroundStyle(solid ? rgb(0x352B6A) : Color.white)
            .padding(.horizontal, 15).padding(.vertical, 7)
            .background(Capsule().fill(solid ? rgb(0xFFE1CC) : Color.white.opacity(0.16)))
            .overlay(Capsule().strokeBorder(solid ? Color.clear : Color.white.opacity(0.28), lineWidth: 1))
            .fixedSize()
    }
}

/// One frame of the sky GIF: the Week page without its sidebar, from the top to the day tanks.
struct ReadmeSkyFrame: View {
    static let size = CGSize(width: 1010, height: 450)
    let window: NSBitmapImageRep
    var body: some View {
        let ratio = CGFloat(window.pixelsHigh) / CGFloat(window.pixelsWide)
        let full = Self.size.width * 1180 / 1010
        Group {
            if let cg = window.cgImage { Image(decorative: cg, scale: 1).resizable().interpolation(.high) } else { Color.clear }
        }
        .frame(width: full, height: full * ratio)
        .offset(x: -full * 170 / 1180)
        .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
        .clipped()
    }
}
