import AppKit
import SwiftUI
import TidemarkCore

/// What the notch window shows: open or at rest, and the glass's size and corner. The view
/// pins the glass to that corner of its bounds, so it stays put while the window resizes.
final class NotchState: ObservableObject {
    @Published var open = false
    /// The glass's size, already multiplied by `k`.
    @Published var glassSize = CGSize.zero
    @Published var place = NotchPlace.topRight
    /// The look, set with the place and insets so they never disagree for a frame.
    @Published var look = NotchLook.hardware
    /// The glass's gap from the window's right edge, and from its top (top right) or bottom
    /// (bottom right) edge: 0 for the hardware look, the shadow margin for the island.
    @Published var trailingInset: CGFloat = 0
    @Published var edgeInset: CGFloat = 0
    @Published var k: CGFloat = 1
}

/// The hardware notch: flush to two screen edges, one rounded corner (16), and a flare (14)
/// where each free side meets an edge.
private struct HardwareNotchShape: Shape {
    var place: NotchPlace
    var glass: CGRect
    var radius: CGFloat
    var flare: CGFloat

    func path(in rect: CGRect) -> Path {
        let g = glass
        var p = Path()
        switch place {
        case .topRight:
            p.move(to: CGPoint(x: g.minX - flare, y: g.minY))
            p.addLine(to: CGPoint(x: g.maxX, y: g.minY))
            p.addLine(to: CGPoint(x: g.maxX, y: g.maxY + flare))
            p.addArc(tangent1End: CGPoint(x: g.maxX, y: g.maxY), tangent2End: CGPoint(x: g.minX, y: g.maxY), radius: flare)
            p.addArc(tangent1End: CGPoint(x: g.minX, y: g.maxY), tangent2End: CGPoint(x: g.minX, y: g.minY), radius: radius)
            p.addArc(tangent1End: CGPoint(x: g.minX, y: g.minY), tangent2End: CGPoint(x: g.minX - flare, y: g.minY), radius: flare)
        case .bottomRight:
            p.move(to: CGPoint(x: g.minX - flare, y: g.maxY))
            p.addLine(to: CGPoint(x: g.maxX, y: g.maxY))
            p.addLine(to: CGPoint(x: g.maxX, y: g.minY - flare))
            p.addArc(tangent1End: CGPoint(x: g.maxX, y: g.minY), tangent2End: CGPoint(x: g.minX, y: g.minY), radius: flare)
            p.addArc(tangent1End: CGPoint(x: g.minX, y: g.minY), tangent2End: CGPoint(x: g.minX, y: g.maxY), radius: radius)
            p.addArc(tangent1End: CGPoint(x: g.minX, y: g.maxY), tangent2End: CGPoint(x: g.minX - flare, y: g.maxY), radius: flare)
        }
        p.closeSubpath()
        return p
    }
}

/// The notch's colours in each look, light and dark.
extension NotchLook {
    private func hex(_ value: UInt32, _ alpha: Double = 1) -> Color {
        Color(.sRGB, red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255,
              blue: Double(value & 0xFF) / 255, opacity: alpha)
    }

    /// The notch is always black, like the hardware one: every word on it is lifted to pass on black.
    func background(dark: Bool) -> Color { .black }

    /// The island's 1 pt edge; the hardware notch has none.
    func border(dark: Bool) -> Color {
        switch self {
        case .hardware: .clear
        case .island: Color.white.opacity(0.14)
        }
    }

    func shadow(dark: Bool) -> Color {
        switch self {
        case .hardware: dark ? .clear : Color.black.opacity(0.10)
        case .island: Color.black.opacity(dark ? 0.45 : 0.16)
        }
    }
}

/// The notch at rest: each plan's tiny glass of water (at the Water shows level) and its big number's %. Claude Code's
/// status glyph stands alone only where there are no plan cards (limits off, or a message in their place).
private struct NotchRestContent: View {
    @ObservedObject var model: AppModel
    var actions: AppActions
    let k: CGFloat
    @Environment(\.renderSkyBand) private var renderBand

    var body: some View {
        let word = GlanceCopy.notchWord(signedIn: model.signedIn || model.limitsOff, problem: model.limitsOff ? nil : problemWhenUnread,
                                        loading: !model.limitsOff && model.widgetMessage != nil, message: model.widgetMessage)
        let showsPlans = !model.limitsOff && model.widgetMessage == nil
        HStack(spacing: 10 * k) {
            if !showsPlans, let mood = model.codeMood ?? (model.limitsOff ? .idle : nil) {
                StatusGlyph(mood, size: 15 * k)
                    .accessibilityLabel("Claude Code: \(mood.word)")
            }
            if let word, model.widgetMessage != nil, !model.limitsOff {
                HStack(spacing: 5 * k) {
                    StateShape(nil, size: 10 * k)
                    Text(word).font(Theme.font(12 * k, .semibold)).foregroundStyle(Palette.notchBright)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                .accessibilityElement(children: .combine)
                .help(model.widgetMessage?.sentence ?? word)
            } else if showsPlans {
                ForEach(model.orgs) { org in orgView(org) }
            }
        }
        .padding(.horizontal, 14 * k)
    }

    /// The refresh problem while nothing has been read.
    private var problemWhenUnread: RefreshProblem? {
        model.orgs.allSatisfy { model.glance(for: $0) == nil } ? model.refreshProblem : nil
    }

    private func orgView(_ org: Org) -> some View {
        let glance = model.glance(for: org)
        let old = model.isOld(org), choices = model.waterChoices
        return HStack(spacing: 5 * k) {
            if let glance {
                let five = Double(Int((glance.session.used ?? 0).rounded())), week = Double(Int((glance.week.used ?? 0).rounded()))
                NotchTankView(level: WaterLayout.waterLevel(shows: choices.shows, five: five, week: week), old: old, k: k,
                              working: model.settings.bubblesWhileWorking && model.waterData(for: org).working,
                              band: model.skyBand(render: renderBand), theme: choices.theme)
                Text(NotchTank.text(big: choices.big, five: five, week: week))
                    .font(.system(size: 11.5 * k, weight: .semibold)).monospacedDigit()
                    .foregroundStyle(old ? Palette.notchDim : Palette.notchBright).fixedSize()
            } else {
                StateShape(model.state(for: org), hollow: true, size: 8 * k).fixedSize()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(model.summary(for: org))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { actions.openWindow(.usage, org.id) }
    }
}

/// A tiny glass: 11 by 15, a 1 pt white rim at 40%, water clipped inside it at `level` % with a 0.9 pt light crest, in
/// the bar's water gradient. An old reading's glass is dim. While Claude Code works on the plan its surface bobs
/// up and down (a 15 fps timer that exists only while working; Reduce Motion and image renders keep it still).
struct NotchTankView: View {
    let level: Double
    let old: Bool
    let k: CGFloat
    var working = false
    /// The sky the water takes its colours from (nil: the plain dark gradient).
    var band: SkyBand? = nil
    var theme = WidgetTheme.water

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.renderStyle) private var renderStyle
    @Environment(\.waterRenderMotion) private var renderMotion

    var body: some View {
        if working, !old, let frame = renderMotion {
            glass(bob: WaterMotion.notchBob(time: frame.time) * frame.rate)
        } else if working, !reduceMotion, renderStyle == .live, !old {
            TimelineView(.animation(minimumInterval: 1.0 / 15)) { context in
                glass(bob: WaterMotion.notchBob(time: context.date.timeIntervalSinceReferenceDate))
            }
        } else {
            glass(bob: 0)
        }
    }

    private func glass(bob: Double) -> some View {
        let w = CGFloat(NotchTank.width), h = CGFloat(NotchTank.height)
        let p = WaterPalette.card(sky: band, scheme: .dark, theme: theme)
        return Canvas { ctx, size in
            var c = ctx
            c.scaleBy(x: size.width / w, y: size.height / h)
            if old { c.opacity = 0.45 }
            let y = CGFloat(NotchTank.surface(used: level) + bob)
            var water = c
            water.clip(to: Path(roundedRect: CGRect(x: 1, y: 1, width: w - 2, height: h - 2), cornerRadius: 2.5))
            if level > 0 {
                water.fill(Path(CGRect(x: 0, y: y, width: w, height: h)), with: .linearGradient(
                    Gradient(stops: [.init(color: p.top, location: 0), .init(color: p.mid, location: 0.42), .init(color: p.bottom, location: 1)]),
                    startPoint: CGPoint(x: 0, y: y), endPoint: CGPoint(x: 0, y: h)))
                water.fill(Path(CGRect(x: 0, y: y, width: w, height: 0.9)), with: .color(p.crest))
            }
            c.stroke(Path(roundedRect: CGRect(x: 0.6, y: 0.6, width: w - 1.2, height: h - 1.2), cornerRadius: 3),
                     with: .color(.white.opacity(0.4)), lineWidth: 1)
        }
        .frame(width: w * k, height: h * k)
        .accessibilityHidden(true)
    }
}

/// The notch open: the widget's water cards on black (the dark face in both themes), 10 pt of padding and 8 pt between
/// cards; with plan limits off the status card and the week card; a message in a plan's place stays a message.
private struct NotchOpenContent: View {
    @ObservedObject var model: AppModel
    var actions: AppActions
    let k: CGFloat

    var body: some View {
        let pad = CGFloat(NotchSizing.openPadding) * k
        Group {
            if model.limitsOff {
                LimitsOffCardsView(model: model, actions: actions, k: k, darkFace: true)
            } else if let message = model.widgetMessage {
                MessageCard(message: message, k: k, actions: actions)
            } else {
                let width = NotchSizing.openCardWidth(model.settings.notchOpensTo)
                let compact = WaterLayout.isCompact(cardWidth: width)
                let fit = WaterLayout.fit(room: WaterLayout.stripCardHeight(compact: compact), compact: compact)
                HStack(spacing: CGFloat(WaterLayout.gap) * k) {
                    ForEach(model.orgs) { org in
                        WaterCardView(data: model.waterData(for: org), choices: model.waterChoices, style: .notch, width: CGFloat(width),
                                      fit: fit, compact: compact, k: k, windowRuns: true,
                                      open: { actions.openDetails(org.id, $0, .notch) })
                    }
                }
            }
        }
        .padding(pad)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// The notch: a look's shape over the window, the rest or open content on its glass, and the
/// optional rim and advice glow.
struct NotchView: View {
    @ObservedObject var model: AppModel
    var actions: AppActions
    @ObservedObject var state: NotchState
    @Environment(\.colorScheme) private var scheme

    private var look: NotchLook { state.look }
    private var place: NotchPlace { state.place }
    private var dark: Bool { scheme == .dark }
    private var k: CGFloat { state.k }

    /// The glass in a window of `size` (y down), pinned to its corner.
    private func glassRect(in size: CGSize) -> CGRect {
        let g = state.glassSize
        let y = place == .topRight ? state.edgeInset : size.height - state.edgeInset - g.height
        return CGRect(x: size.width - state.trailingInset - g.width, y: y, width: g.width, height: g.height)
    }

    var body: some View {
        GeometryReader { geo in card(glassRect(in: geo.size)) }
    }

    private func card(_ glass: CGRect) -> some View {
        let shape = self.shape(glass)
        return ZStack {
            shape.fill(look.background(dark: dark))
                .modifier(LookShadow(look: look, color: look.shadow(dark: dark), k: k))
            // A 2 pt stroke clipped to the shape leaves its inner 1 pt, as a strokeBorder would.
            if look == .island { shape.stroke(look.border(dark: dark), lineWidth: 2).clipShape(shape) }
            content
                .animation(.easeInOut(duration: 0.15), value: state.open)
                                .frame(width: glass.width, height: glass.height)
                .clipShape(shape.offsetBy(dx: -glass.minX, dy: -glass.minY))
                .position(x: glass.midX, y: glass.midY)
            rim(glass)
        }
        .environment(\.colorScheme, .dark)
        .contentShape(shape)
        .onTapGesture { actions.openWindow(.usage, nil) }
        .accessibilityAction(.default) { actions.openWindow(.usage, nil) }
        .simultaneousGesture(MagnificationGesture()
            .onChanged { actions.pinch($0, false) }
            .onEnded { actions.pinch($0, true) })
        .contextMenu { WidgetMenu(model: model, actions: actions, notch: true) }
    }

    /// The look's shape over the glass.
    private func shape(_ glass: CGRect) -> AnyShape {
        switch look {
        case .hardware:
            return AnyShape(HardwareNotchShape(place: place, glass: glass, radius: 16 * k,
                                        flare: CGFloat(NotchPlacement.flare) * k))
        case .island:
            let island: AnyShape = state.open
                ? AnyShape(RoundedRectangle(cornerRadius: 22 * k, style: .continuous))
                : AnyShape(Capsule())
            return AnyShape(IslandShape(glass: glass, inner: island))
        }
    }

    @ViewBuilder
    private var content: some View {
        if state.open {
            NotchOpenContent(model: model, actions: actions, k: k)
                .transition(.opacity)
        } else {
            NotchRestContent(model: model, actions: actions, k: k)
                .transition(.opacity)
        }
    }

    /// The most urgent tone across the orgs' glances; nil without a reading.
    private var urgentTone: GlanceTone? {
        let tones = model.orgs.compactMap { model.glance(for: $0) }.flatMap { [$0.session.tone, $0.week.tone] }
        guard let top = tones.max(), top != .none else { return nil }
        return top
    }

    @ViewBuilder
    private func rim(_ glass: CGRect) -> some View {
        if model.settings.notchRim, let tone = urgentTone {
            Capsule().fill(tone.color)
                .frame(width: max(glass.width - 36 * k, 0), height: 2 * k)
                .position(x: glass.midX, y: place == .topRight ? glass.maxY - k : glass.minY + k)
        }
    }
}

/// The island's capsule or card, placed over the glass inside the window.
private struct IslandShape: Shape {
    var glass: CGRect
    var inner: AnyShape

    func path(in rect: CGRect) -> Path { inner.path(in: glass) }
}

private extension Shape {
    /// The shape drawn in a rect at the origin, shifted: clips content placed at a glass rect's origin.
    func offsetBy(dx: CGFloat, dy: CGFloat) -> some Shape { OffsetShape(base: self, dx: dx, dy: dy) }
}

private struct OffsetShape<S: Shape>: Shape {
    var base: S
    var dx: CGFloat
    var dy: CGFloat

    func path(in rect: CGRect) -> Path {
        base.path(in: rect.offsetBy(dx: -dx, dy: -dy)).offsetBy(dx: dx, dy: dy)
    }
}

/// The look's drop shadow: the hardware notch's only in light, the island's always.
private struct LookShadow: ViewModifier {
    let look: NotchLook
    let color: Color
    let k: CGFloat

    func body(content: Content) -> some View {
        switch look {
        case .hardware: content.shadow(color: color, radius: 4 * k, y: 3 * k)
        case .island: content.shadow(color: color, radius: 12 * k, x: 0, y: 8 * k)
        }
    }
}
