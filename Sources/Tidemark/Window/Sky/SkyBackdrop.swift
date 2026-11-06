import SwiftUI
import TidemarkCore

/// The window's own coordinate space, so a band's place is measured from the window (not from a picture it is drawn in).
enum SkyWindowSpace { static let name = "tidemark.skyWindow" }

/// Where a pane's band of sky ends, measured down from the top of the window's content area (0 when the pane has no band: Usage, Names).
struct SkyBandBottomKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

/// The sky behind the window's top: the gradient to the bottom of the pane's band (the sidebar over it too), fading into the
/// window's own colour over its last 22 pt (the mockup's `.w22win::before`). Nothing with the sky off or no band.
struct SkyBackdrop: View {
    let height: CGFloat
    @Environment(\.skyPalette) private var palette

    static let fade: CGFloat = 22

    var body: some View {
        ZStack(alignment: .top) {
            Color.clear
            if palette.hasSky, height > 0 {
                Rectangle()
                    .fill(LinearGradient(gradient: palette.skyGradient, startPoint: .top, endPoint: .bottom))
                    .overlay(alignment: .bottom) {
                        LinearGradient(colors: [palette.surface.opacity(0), palette.surface], startPoint: .top, endPoint: .bottom)
                            .frame(height: min(Self.fade, height))
                    }
                    .frame(height: height)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension View {
    /// Draws the sky behind this view, down to wherever a `SkyBandHeader` inside it says its band ends.
    func skyBackdrop() -> some View {
        coordinateSpace(name: SkyWindowSpace.name)
            .backgroundPreferenceValue(SkyBandBottomKey.self) { bottom in
                // The band is measured from the safe area's top; the sky also covers the title bar above it.
                GeometryReader { proxy in
                    let inset = proxy.safeAreaInsets.top
                    SkyBackdrop(height: bottom + inset).offset(y: -inset)
                }
            }
    }
}

/// The top of a pane: its title row, big number and notes sit on this. It reports where it ends (so the window's sky stops
/// there), and draws the sun or moon and stars of the window's sky behind its content, up under the title bar.
struct SkyBandHeader<Content: View>: View {
    /// Seeds the stars, so each pane has its own and they stay put.
    let name: String
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(EdgeInsets(top: 20, leading: 24, bottom: 16, trailing: 24))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { SkyBandLayer(name: name).ignoresSafeArea(.container, edges: .top) }
            .background {
                GeometryReader { proxy in
                    Color.clear.preference(key: SkyBandBottomKey.self, value: proxy.frame(in: .named(SkyWindowSpace.name)).maxY)
                }
            }
    }
}

// MARK: Sun, moon and stars

/// The band's sun or moon with its halo, and its stars (the mockup's `w22_sky`), drawn to fill the band behind the content.
struct SkyBandLayer: View {
    let name: String
    @Environment(\.skyPalette) private var palette
    @Environment(\.skyMotion) private var motion

    var body: some View {
        if let band = palette.band {
            if motion.ambient {
                TimelineView(.animation(minimumInterval: SkyMotion.frameInterval(working: false))) { context in
                    canvas(band, time: context.date.timeIntervalSinceReferenceDate)
                }
            } else {
                canvas(band, time: SkyMotion.stillTime)
            }
        }
    }

    private func canvas(_ band: SkyBand, time: Double) -> some View {
        Canvas { ctx, size in
            SkyBandDrawing.draw(&ctx, size: size, band: band, name: name, starOpacity: palette.starOpacity, time: time)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

enum SkyBandDrawing {
    /// The orb's place and size in a band, from the mockup: y down from the band's top, x in from its right edge. Dawn and
    /// sunset sit low, just above the cards' top edge (the mockup's 150 / 160 put a hard disc behind the glass: no live blur).
    static func orb(_ band: SkyBand) -> (fromRight: Double, y: Double, radius: Double) {
        switch band {
        case .dawn: (58, 114, 17)
        case .day: (58, 98, 15)
        case .sunset: (58, 120, 20)
        case .night: (58, 96, 13)
        }
    }

    /// The same 16 stars every time for a pane: x from 30 to 60 short of the right, y in the top 55% of the band, so they
    /// sit above the content's cards.
    struct Star { var x, y, radius, period, phase: Double }

    static func stars(name: String, width: Double, height: Double) -> [Star] {
        var rnd = SeededRandom(name + "-band-stars")
        return (0..<16).map { _ in
            let x = 30 + rnd.next() * max(width - 60, 1)
            let y = 8 + rnd.next() * height * 0.55
            let period = 2.4 + rnd.next() * 3
            let radius = 0.5 + rnd.next() * 0.8
            return Star(x: x, y: y, radius: radius, period: period, phase: rnd.next())
        }
    }

    static func draw(_ ctx: inout GraphicsContext, size: CGSize, band: SkyBand, name: String, starOpacity: Double, time: Double) {
        if starOpacity > 0 {
            for star in stars(name: name, width: Double(size.width), height: Double(size.height)) {
                let r = CGFloat(star.radius)
                let rect = CGRect(x: CGFloat(star.x) - r, y: CGFloat(star.y) - r, width: r * 2, height: r * 2)
                let twinkle = SkyMotion.twinkle(time: time, period: star.period, phase: star.phase)
                ctx.fill(Path(ellipseIn: rect), with: .color(.white.opacity(twinkle * starOpacity)))
            }
        }
        let spec = orb(band), look = SkyOrb.of(band)
        let x = size.width - CGFloat(spec.fromRight), y = CGFloat(spec.y), r = CGFloat(spec.radius)
        let halo = SkyMotion.halo(time: time)
        var h = ctx
        h.translateBy(x: x, y: y)
        h.scaleBy(x: CGFloat(halo.scale), y: CGFloat(halo.scale))
        h.opacity = halo.opacity
        let reach = r * 3.6
        h.fill(Path(ellipseIn: CGRect(x: -reach, y: -reach, width: reach * 2, height: reach * 2)),
               with: .radialGradient(Gradient(colors: [look.glow.opacity(0.8), look.glow.opacity(0)]), center: .zero, startRadius: 0, endRadius: reach))
        ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(look.color))
        if band == .night {   // a crescent: the sky's own colour over one side of the moon
            let c = r - 0.6
            ctx.fill(Path(ellipseIn: CGRect(x: x + 5.5 - c, y: y - 3.5 - c, width: c * 2, height: c * 2)),
                     with: .color(Color(.sRGB, red: 7 / 255, green: 11 / 255, blue: 28 / 255)))
        }
    }
}
