import SwiftUI

/// The sky behind the Usage page (the mockups' `tide_scene`): dawn in light, dusk in dark, stars, a big moon with glow
/// and glint, three waves. Static; fills its frame.
struct TideSky: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = TidePalette.for(scheme)
        ZStack {
            LinearGradient(stops: [.init(color: p.sky1, location: 0), .init(color: p.sky2, location: 0.34),
                                   .init(color: p.sky3, location: 0.52), .init(color: p.sea3, location: 1)],
                           startPoint: .top, endPoint: .bottom)
            Canvas { ctx, size in Self.scene(&ctx, size, p) }
                // The scene is 330 pt tall: its sea fades out at the foot instead of ending in an edge.
                .mask { Self.sceneFade }
        }
        .accessibilityHidden(true)
    }

    private static var sceneFade: some View {
        GeometryReader { geo in
            let bottom = 330 * max(geo.size.width / 1000, 1)
            VStack(spacing: 0) {
                Color.black.frame(height: max(bottom - 110, 0))
                LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 110)
                Color.clear
            }
        }
    }

    // MARK: Drawing

    /// A repeatable wave: quadratic bumps `half` wide that swing up then down, filled to the bottom.
    private static func wave(width: CGFloat, height: CGFloat, y: CGFloat, amp: CGFloat, half: CGFloat) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: y))
        var x: CGFloat = 0
        var index = 0
        while x < width + half {
            let swing = index % 2 == 0 ? -amp : amp
            path.addQuadCurve(to: CGPoint(x: x + half, y: y), control: CGPoint(x: x + half / 2, y: y + swing))
            x += half
            index += 1
        }
        path.addLine(to: CGPoint(x: x, y: height))
        path.addLine(to: CGPoint(x: 0, y: height))
        path.closeSubpath()
        return path
    }

    private static func glow(_ ctx: inout GraphicsContext, at c: CGPoint, radius: CGFloat, color: Color, opacity: Double) {
        let rect = CGRect(x: c.x - radius, y: c.y - radius, width: radius * 2, height: radius * 2)
        ctx.fill(Path(ellipseIn: rect), with: .radialGradient(
            Gradient(colors: [color.opacity(opacity), color.opacity(0)]), center: c, startRadius: 0, endRadius: radius))
    }

    /// The Usage page's scene: a 1000 x 330 box scaled to cover the width (never below 1x), centred.
    private static func scene(_ ctx: inout GraphicsContext, _ size: CGSize, _ p: TidePalette) {
        let k = max(size.width / 1000, 1)
        ctx.translateBy(x: (size.width - 1000 * k) / 2, y: 0)
        ctx.scaleBy(x: k, y: k)
        for (x, y, r) in [(80, 40, 1.0), (210, 22, 0.8), (330, 70, 1.1), (520, 30, 0.9), (610, 88, 0.8),
                          (700, 18, 1.0), (790, 60, 0.9), (860, 30, 1.2), (450, 110, 0.7)] as [(CGFloat, CGFloat, CGFloat)] {
            ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(p.star))
        }
        let moon = CGPoint(x: 640, y: 118)
        glow(&ctx, at: moon, radius: 90, color: p.moon, opacity: 0.45)
        ctx.fill(Path(ellipseIn: CGRect(x: moon.x - 30, y: moon.y - 30, width: 60, height: 60)), with: .color(p.moon))
        for (y, amp, color, op) in [(205.0, 7.0, p.sea1, 0.55), (228, 9, p.sea2, 0.7), (254, 8, p.sea3, 0.85)] as [(CGFloat, CGFloat, Color, Double)] {
            ctx.fill(wave(width: 1200, height: 330, y: y, amp: amp, half: 120), with: .color(color.opacity(op)))
        }
        for (y, w, op) in [(214.0, 60.0, 0.5), (226, 40, 0.4), (240, 70, 0.3), (262, 30, 0.25)] as [(CGFloat, CGFloat, Double)] {
            ctx.fill(Path(roundedRect: CGRect(x: 640 - w / 2, y: y, width: w, height: 1.6), cornerRadius: 0.8), with: .color(p.moon.opacity(op)))
        }
    }
}
