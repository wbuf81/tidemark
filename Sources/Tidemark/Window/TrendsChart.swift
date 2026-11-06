import AppKit
import SwiftUI
import TidemarkCore

// The pieces Trends and its detail draw with: the tide of the weeks, and sparklines.

/// The water between two curves (one layer of the stack): `upper` and `lower` are points in 0...1 of the shape's size, x
/// increasing, joined with `SmoothCurve.monotone` so layers stacked on each other never cross.
struct StackedBand: Shape {
    var upper: [CGPoint]
    var lower: [CGPoint]

    func path(in rect: CGRect) -> Path {
        func at(_ p: CGPoint) -> CGPoint { CGPoint(x: rect.minX + p.x * rect.width, y: rect.minY + p.y * rect.height) }
        func curves(_ points: [CGPoint], _ path: inout Path) {
            for s in SmoothCurve.monotone(points.map { CurvePoint(Double($0.x), Double($0.y)) }) {
                path.addCurve(to: at(CGPoint(x: s.end.x, y: s.end.y)),
                              control1: at(CGPoint(x: s.control1.x, y: s.control1.y)),
                              control2: at(CGPoint(x: s.control2.x, y: s.control2.y)))
            }
        }
        var path = Path()
        guard upper.count >= 2, lower.count == upper.count, let first = upper.first, let last = lower.last else { return path }
        path.move(to: at(first))
        curves(upper, &path)
        path.addLine(to: at(last))
        // The lower edge is the same curve walked backwards (the curve is made left to right).
        let back = SmoothCurve.monotone(lower.map { CurvePoint(Double($0.x), Double($0.y)) })
        for (i, s) in back.enumerated().reversed() {
            path.addCurve(to: at(lower[i]),
                          control1: at(CGPoint(x: s.control2.x, y: s.control2.y)),
                          control2: at(CGPoint(x: s.control1.x, y: s.control1.y)))
        }
        path.closeSubpath()
        return path
    }
}

/// A row's weeks as a small area and line (the mockup's `.w22spark`: area at 28%, 2 pt line).
struct Sparkline: View {
    let values: [TimeInterval]
    let color: Color
    var height: CGFloat = 30

    var body: some View {
        let top = max(values.max() ?? 0, 3600)
        let n = max(values.count - 1, 1)
        let h = Double(height)
        let points = values.enumerated().map { i, v in
            CGPoint(x: Double(i) / Double(n), y: (h - 2 - v / top * (h - 6)) / h)
        }
        ZStack {
            SmoothWaterShape(points: points).fill(color.opacity(0.28))
            SmoothWaterShape(points: points, closed: false).stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

// MARK: The tide of the weeks

/// The chart rising out of the band's foot: each row a layer of water stacked in rank order, a dashed usual week, notes on the
/// surface and a hover for each week. Colours come from the row's `colorIndex`.
struct TrendsChart: View {
    let insights: TrendInsights
    /// The quiet-week note and the usual-week line (the one-project chart leaves them out).
    var showQuiet = true
    var showUsual = true
    /// The water rises again when this changes.
    var trigger = ""

    @Environment(\.skyPalette) private var palette

    static let height: CGFloat = 252
    static let top: CGFloat = 34

    private struct Note {
        var text: String
        var style: SkyPill.Style
        var dot: CGPoint
        var hollow: Bool
        /// Where the pill sits against its x: centred on it, ending at it, or starting at it.
        var anchor: Alignment
        var preferredTop: CGFloat
    }

    private struct Frame {
        let width: CGFloat
        let n: Int
        let scale: Double

        func x(_ i: Int) -> CGFloat { n < 2 ? 0 : CGFloat(i) * width / CGFloat(n - 1) }
        func y(_ seconds: TimeInterval) -> CGFloat {
            let t = TrendsChart.height - TrendsChart.top
            return TrendsChart.height - CGFloat(seconds / 3600 / scale) * t
        }
        func unit(_ i: Int, _ seconds: TimeInterval) -> CGPoint {
            CGPoint(x: width > 0 ? x(i) / width : 0, y: y(seconds) / TrendsChart.height)
        }
    }

    var body: some View {
        GeometryReader { geo in
            let frame = Frame(width: max(geo.size.width, 1), n: insights.model.weeks.count, scale: insights.chartScaleHours)
            ZStack(alignment: .topLeading) {
                if insights.isEmpty {
                    EmptyView()
                } else {
                    grid(frame)
                    water(frame)
                    gridLabels(frame)
                    if showUsual, let usual = insights.usualWeek { usualLine(frame, usual) }
                    notes(frame)
                    hoverLayer(frame)
                }
            }
            .frame(width: frame.width, height: Self.height, alignment: .topLeading)
        }
        .frame(height: Self.height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(insights.chartSummary)
    }

    // MARK: Parts

    private func grid(_ f: Frame) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(insights.gridHours, id: \.self) { hours in
                let y = f.y(TimeInterval(hours) * 3600)
                Path { p in p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: f.width, y: y)) }
                    .stroke(palette.fg.opacity(0.14), style: StrokeStyle(lineWidth: 1, dash: [3, 5]))
            }
        }
        .accessibilityHidden(true)
    }

    /// The gridline hours, over the water in the dim ink on a pill-coloured chip so they read on water and on sky.
    private func gridLabels(_ f: Frame) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(insights.gridHours, id: \.self) { hours in
                Text("\(hours)h").font(Theme.font(11.5)).foregroundStyle(palette.dim)
                    .padding(.horizontal, 4).padding(.vertical, 1)
                    .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(palette.pill.opacity(0.75)))
                    .fixedSize()
                    .position(x: 4 + 14, y: f.y(TimeInterval(hours) * 3600) - 12)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func water(_ f: Frame) -> some View {
        let layers = insights.layers
        let n = f.n
        var below = [TimeInterval](repeating: 0, count: n)
        var shapes: [(Int, [CGPoint], [CGPoint])] = []
        for (li, layer) in layers.enumerated() {
            let upper = (0..<n).map { below[$0] + (layer.seconds.indices.contains($0) ? layer.seconds[$0] : 0) }
            shapes.append((li, (0..<n).map { f.unit($0, upper[$0]) }, (0..<n).map { f.unit($0, below[$0]) }))
            below = upper
        }
        let surface = shapes.last.map(\.1) ?? []
        return ZStack {
            ForEach(shapes, id: \.0) { li, upper, lower in
                let color = Palette.c[min(max(layers[li].colorIndex, 0), Palette.c.count - 1)]
                let topY = upper.map(\.y).min() ?? 0, bottomY = lower.map(\.y).max() ?? 1
                StackedBand(upper: upper, lower: lower)
                    .fill(LinearGradient(colors: [color.opacity(0.95), color.opacity(0.72)],
                                         startPoint: UnitPoint(x: 0.5, y: topY), endPoint: UnitPoint(x: 0.5, y: bottomY)))
                SmoothWaterShape(points: upper, closed: false).stroke(Color.white.opacity(0.55), lineWidth: 1)
            }
            if surface.count >= 2 { TideCrest(shape: SmoothWaterShape(points: surface, closed: false), glint: true) }
        }
        .frame(width: f.width, height: Self.height)
        .tideRise(on: trigger)
        .accessibilityHidden(true)
    }

    private func usualLine(_ f: Frame, _ usual: TimeInterval) -> some View {
        let y = f.y(usual)
        return Path { p in p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: f.width, y: y)) }
            .stroke(palette.fg.opacity(0.55), style: StrokeStyle(lineWidth: 1.4, dash: [6, 5]))
            .accessibilityHidden(true)
    }

    // MARK: Notes on the surface

    private func notesList(_ f: Frame) -> [Note] {
        var list: [Note] = []
        let tops = insights.stackTops
        func dotY(_ i: Int) -> CGFloat { f.y(tops.indices.contains(i) ? tops[i] : 0) }
        if let i = insights.biggestWeek, let text = insights.biggestWeekPill() {
            list.append(Note(text: text, style: .high, dot: CGPoint(x: f.x(i), y: dotY(i)), hollow: false, anchor: .center, preferredTop: dotY(i) - 34))
        }
        if insights.model.lastIsPartial, let text = insights.partialPill() {
            let i = f.n - 1
            list.append(Note(text: text, style: .normal, dot: CGPoint(x: f.x(i) - 5, y: dotY(i)), hollow: true, anchor: .trailing, preferredTop: dotY(i) - 34))
        }
        if showQuiet, let i = insights.quietWeek, let text = insights.quietWeekPill() {
            list.append(Note(text: text, style: .normal, dot: CGPoint(x: f.x(i), y: dotY(i)), hollow: true, anchor: .center, preferredTop: dotY(i) - 34))
        }
        return list
    }

    /// Where each pill goes, so none overlap each other, the usual-week pill or a dot, and none leaves the chart.
    private func placed(_ f: Frame) -> (pills: [(Note, CGRect)], usual: CGRect?) {
        let notes = notesList(f)
        var taken: [CGRect] = notes.map { CGRect(x: $0.dot.x - 7, y: $0.dot.y - 7, width: 14, height: 14) }
        var usualRect: CGRect?
        if showUsual, let usual = insights.usualWeek, insights.usualPill() != nil {
            let size = Self.size(insights.usualPill() ?? "", style: .usual)
            let rect = CGRect(x: 36, y: f.y(usual) - 30, width: size.width, height: size.height)
            usualRect = rect
            taken.append(rect)
        }
        var out: [(Note, CGRect)] = []
        for note in notes {
            let size = Self.size(note.text, style: note.style)
            let baseX: CGFloat
            switch note.anchor {
            case .trailing: baseX = note.dot.x - 9 - size.width
            case .leading: baseX = note.dot.x
            default: baseX = note.dot.x - size.width / 2
            }
            var chosen: CGRect?
            search: for dy in [CGFloat(0), -30, 30, -60, 60, -90] {
                for dx in [CGFloat(0), -50, 50, -100, 100, -150, 150] {
                    let x = min(max(baseX + dx, 0), f.width - size.width)
                    let rect = CGRect(x: x, y: note.preferredTop + dy, width: size.width, height: size.height)
                    guard rect.minY >= 0, rect.maxY <= Self.height else { continue }
                    let own = CGRect(x: note.dot.x - 7, y: note.dot.y - 7, width: 14, height: 14)
                    if taken.contains(where: { $0 != own && $0.insetBy(dx: -2, dy: -2).intersects(rect) }) { continue }
                    chosen = rect
                    break search
                }
            }
            let rect = chosen ?? CGRect(x: min(max(baseX, 0), f.width - size.width), y: max(note.preferredTop, 0), width: size.width, height: size.height)
            taken.append(rect)
            out.append((note, rect))
        }
        return (out, usualRect)
    }

    static func size(_ text: String, style: SkyPill.Style) -> CGSize {
        let font = NSFont.systemFont(ofSize: style == .usual ? 12 : 13, weight: .semibold)
        let width = (text as NSString).size(withAttributes: [.font: font]).width
        return CGSize(width: ceil(width) + 18, height: style == .usual ? 24 : 26)
    }

    private func notes(_ f: Frame) -> some View {
        let layout = placed(f)
        return ZStack(alignment: .topLeading) {
            if let rect = layout.usual, let text = insights.usualPill() {
                SkyPill(text: text, style: .usual).position(x: rect.midX, y: rect.midY)
            }
            ForEach(Array(layout.pills.enumerated()), id: \.offset) { _, entry in
                let note = entry.0, rect = entry.1
                Circle().fill(note.hollow ? palette.pill : palette.button)
                    .overlay(Circle().strokeBorder(note.hollow ? palette.fg : Color.white, lineWidth: note.hollow ? 1.5 : 2))
                    .frame(width: note.hollow ? 8 : 9, height: note.hollow ? 8 : 9)
                    .position(note.dot)
                SkyPill(text: note.text, style: note.style).position(x: rect.midX, y: rect.midY)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: Hover

    private func hoverLayer(_ f: Frame) -> some View { HoverLayer(insights: insights, f: f) }

    /// The hovered week's column and card, with the hover state of its own: moving the mouse redraws this and nothing else (the
    /// water, the notes and the grid are not re-worked).
    private struct HoverLayer: View {
        let insights: TrendInsights
        let f: Frame
        @StateObject private var hover = PaneBox<Int?>(nil)

        private func column(_ i: Int) -> (CGFloat, CGFloat) {
            (i == 0 ? 0 : (f.x(i - 1) + f.x(i)) / 2, i == f.n - 1 ? f.width : (f.x(i) + f.x(i + 1)) / 2)
        }

        var body: some View {
            ZStack(alignment: .topLeading) {
                if let i = hover.value, let info = insights.hover(week: i) {
                    let (x0, x1) = column(i)
                    Rectangle().fill(Color.white.opacity(0.14)).frame(width: x1 - x0, height: TrendsChart.height).offset(x: x0)
                    HoverCard(title: info.title, lines: info.lines)
                        .offset(x: f.x(i) > f.width * 0.6 ? max(f.x(i) - 14 - 210, 0) : min(f.x(i) + 14, max(f.width - 210, 0)), y: 8)
                }
                Color.clear.contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let p):
                            let i = (0..<f.n).min { abs(f.x($0) - p.x) < abs(f.x($1) - p.x) }
                            if hover.value != i { hover.value = i }
                        case .ended:
                            hover.value = nil
                        }
                    }
            }
            .frame(width: f.width, height: TrendsChart.height)
        }
    }
}

/// The small popover over a hovered week: its title and a line per row.
struct HoverCard: View {
    let title: String
    let lines: [(name: String, colorIndex: Int, hours: String)]
    @Environment(\.skyPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(Theme.font(12.5, .semibold))
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2.5).fill(Palette.c[min(max(line.colorIndex, 0), Palette.c.count - 1)]).frame(width: 9, height: 9)
                    Text(line.name).lineLimit(1)
                    Spacer(minLength: 8)
                    Text(line.hours)
                }
                .font(Theme.font(12))
                .foregroundStyle(palette.pillInk.opacity(0.85))
            }
        }
        .foregroundStyle(palette.pillInk)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(width: 210, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(palette.pill).shadow(color: .black.opacity(0.25), radius: 8, y: 4))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A label set against a point on a line: it starts at `x`, ends at it, or is centred on it (set by position, so nothing
/// grows the space around it). 120 pt is wider than any label it holds.
struct AnchoredLabel<Content: View>: View {
    let x: CGFloat
    var y: CGFloat = 9
    var edge: HorizontalAlignment = .center
    @ViewBuilder var content: Content

    var body: some View {
        let w: CGFloat = 120
        let alignment: Alignment = edge == .leading ? .leading : (edge == .trailing ? .trailing : .center)
        let cx: CGFloat = edge == .leading ? x + w / 2 : (edge == .trailing ? x - w / 2 : x)
        content.fixedSize().frame(width: w, alignment: alignment).position(x: cx, y: y)
    }
}
