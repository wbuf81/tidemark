import SwiftUI
import TidemarkCore

/// The numbers the tanks and the grid share, so a tank sits right over its day's column.
enum WeekGridMetrics {
    static let axisWidth: CGFloat = 52
    static let hourHeight: CGFloat = 30
}

/// The week's days as columns of time, under their headings: one block per session span, side by side where they overlap.
/// 09:00–18:00 unless a session runs outside it. Each hour is washed in the sky it falls under.
struct WeekGrid: View {
    let week: WeekModel
    let now: Date
    let calendar: Calendar
    var twentyFourHour = Formatting.prefers24Hour()
    @Environment(\.skyPalette) private var palette
    @Environment(\.skyMotion) private var motion

    private static var hourHeight: CGFloat { WeekGridMetrics.hourHeight }
    private static var axisWidth: CGFloat { WeekGridMetrics.axisWidth }

    /// The first and last hour shown.
    private var hours: (first: Int, last: Int) {
        var first = 9, last = 18
        for span in week.items.flatMap(\.spans) {
            first = min(first, calendar.component(.hour, from: span.start))
            var end = calendar.component(.hour, from: span.end)
            if calendar.component(.minute, from: span.end) > 0 || calendar.component(.second, from: span.end) > 0 { end += 1 }
            if !calendar.isDate(span.end, inSameDayAs: span.start) { end = 24 }
            last = max(last, end)
        }
        return (max(first, 0), min(max(last, first + 1), 24))
    }

    /// Runs of hours under one sky within the shown range: (sky, first hour, hours).
    private func runs(_ range: (first: Int, last: Int)) -> [(band: SkyBand, first: Int, count: Int)] {
        var out: [(band: SkyBand, first: Int, count: Int)] = []
        for h in range.first..<range.last {
            let band = SkyTime.band(hour: h)
            if let last = out.last, last.band == band { out[out.count - 1].count += 1 } else { out.append((band, h, 1)) }
        }
        return out
    }

    var body: some View {
        let range = hours
        let height = CGFloat(range.last - range.first) * Self.hourHeight
        let lanes = WeekLayout.lanes(week.items)
        let shared = WeekLayout.hiddenBehind(week.items)
        let runs = runs(range)
        VStack(spacing: 0) {
            headings
                .padding(.bottom, 10)
            Rectangle().fill(palette.line).frame(height: 1)
            ZStack(alignment: .topLeading) {
                washes(runs, first: range.first)
                HStack(alignment: .top, spacing: 0) {
                    axis(range, runs: runs)
                        .frame(width: Self.axisWidth, height: height, alignment: .top)
                    ZStack(alignment: .topLeading) {
                        hourLines(rows: range.last - range.first)
                        HStack(spacing: 0) {
                            ForEach(0..<7, id: \.self) { d in
                                column(d, range: range, height: height, lanes: lanes, shared: shared)
                            }
                        }
                    }
                }
            }
            .frame(height: height)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Week calendar")
    }

    // MARK: Headings

    private var headings: some View {
        HStack(alignment: .top, spacing: 0) {
            Color.clear.frame(width: Self.axisWidth, height: 1)
            ForEach(0..<7, id: \.self) { d in heading(d) }
        }
    }

    private func heading(_ d: Int) -> some View {
        let date = week.days.indices.contains(d) ? week.days[d] : week.start
        let today = calendar.isDate(date, inSameDayAs: now)
        let ahead = date > now
        let words = WindowCopy.dayHeading(week, day: d, now: now, calendar: calendar).split(separator: " ").map(String.init)
        let name = words.first ?? "", number = words.last ?? ""
        let nameColor = today ? palette.now : ahead ? palette.faint : palette.dim
        let numberColor = today ? palette.now : ahead ? palette.faint : palette.fg
        let note = week.dayNotes.indices.contains(d) ? week.dayNotes[d] : ""
        return VStack(alignment: .leading, spacing: 3) {
            (Text(name).fontWeight(.medium).foregroundColor(nameColor) + Text(" ") + Text(number).fontWeight(.bold).foregroundColor(numberColor))
                .font(.system(size: 15))
            if !note.isEmpty {
                Text(note).font(Theme.font(12.5)).foregroundStyle(palette.dim).lineSpacing(1)
                    .lineLimit(3).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }

    // MARK: Washes, hour lines, axis

    private func washes(_ runs: [(band: SkyBand, first: Int, count: Int)], first: Int) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(runs.enumerated()), id: \.offset) { _, run in
                if let colors = washColors(run.band) {
                    LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
                        .frame(height: CGFloat(run.count) * Self.hourHeight)
                        .offset(y: CGFloat(run.first - first) * Self.hourHeight)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// The mockup's `.w22wash`: stronger on the light skies for dawn, on the dark ones for sunset; night a faint navy.
    private func washColors(_ band: SkyBand) -> [Color]? {
        func c(_ r: Double, _ g: Double, _ b: Double, _ a: Double) -> Color { Color(.sRGB, red: r / 255, green: g / 255, blue: b / 255, opacity: a) }
        let dark = palette.isDark
        switch band {
        case .dawn: return dark ? [c(242, 195, 195, 0.12), c(255, 232, 207, 0.08)] : [c(242, 195, 195, 0.30), c(255, 232, 207, 0.18)]
        case .sunset: return dark ? [c(156, 76, 124, 0.22), c(238, 138, 92, 0.16)] : [c(238, 138, 92, 0.08), c(156, 76, 124, 0.16)]
        case .night: return dark ? [c(24, 33, 75, 0.45), c(24, 33, 75, 0.45)] : [c(24, 33, 75, 0.07), c(24, 33, 75, 0.07)]
        case .day: return nil
        }
    }

    private func hourLines(rows: Int) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<rows, id: \.self) { _ in
                Spacer(minLength: 0)
                Rectangle().fill(palette.line).frame(height: 1)
            }
        }
        .frame(height: CGFloat(rows) * Self.hourHeight)
        .allowsHitTesting(false)
    }

    private func axis(_ range: (first: Int, last: Int), runs: [(band: SkyBand, first: Int, count: Int)]) -> some View {
        let clock = Formatting(calendar: calendar, twentyFourHour: twentyFourHour)
        let starts = Dictionary(runs.map { ($0.first, $0.band) }, uniquingKeysWith: { a, _ in a })
        return ZStack(alignment: .topTrailing) {
            ForEach(range.first..<range.last, id: \.self) { h in
                let date = calendar.date(bySettingHour: h, minute: 0, second: 0, of: week.start) ?? week.start
                let text = twentyFourHour ? String(format: "%02d:00", h) : clock.hour(date)
                let band = starts[h]
                HStack(spacing: 2) {
                    if let band { WeekSkyGlyph(band: band, size: 11) }
                    Text(text).font(Theme.font(12, band == nil ? .regular : .semibold))
                }
                .foregroundStyle(band == nil ? palette.faint : palette.now)
                .fixedSize()
                .padding(.trailing, 10)
                // Centred on the hour's line; the first hour sits just under the grid's top edge.
                .offset(y: h == range.first ? 3 : CGFloat(h - range.first) * Self.hourHeight - 7)
            }
            ribbon(runs)
        }
        .accessibilityHidden(true)
    }

    /// A 4 pt ribbon on the axis' edge, coloured by each hour's sky.
    private func ribbon(_ runs: [(band: SkyBand, first: Int, count: Int)]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(runs.enumerated()), id: \.offset) { _, run in
                Rectangle().fill(Self.ribbonGradient(run.band)).frame(height: CGFloat(run.count) * Self.hourHeight)
            }
        }
        .frame(width: 4)
        .clipShape(RoundedRectangle(cornerRadius: 2))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    }

    private static func ribbonGradient(_ band: SkyBand) -> LinearGradient {
        func c(_ v: UInt32) -> Color { Color(.sRGB, red: Double(v >> 16 & 0xFF) / 255, green: Double(v >> 8 & 0xFF) / 255, blue: Double(v & 0xFF) / 255) }
        let colors: [Color]
        switch band {
        case .dawn: colors = [c(0xF2C3C3), c(0xFFE8CF)]
        case .day: colors = [c(0x98C8FF), c(0xC9E5FF)]
        case .sunset: colors = [c(0x9C4C7C), c(0xEE8A5C)]
        case .night: colors = [c(0x34417F), c(0x1E2A60)]
        }
        return LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
    }

    // MARK: Columns

    private func column(_ d: Int, range: (first: Int, last: Int), height: CGFloat,
                        lanes: [String: (lane: Int, lanes: Int)], shared: [String: [WeekItem]]) -> some View {
        let items = week.items.filter { $0.day == d }
        let isToday = week.days.indices.contains(d) && calendar.isDate(week.days[d], inSameDayAs: now)
        return GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                if isToday { palette.now.opacity(0.06) }
                ForEach(Array(items.enumerated()), id: \.element.id) { order, item in
                    let place = lanes[item.id] ?? (0, 1)
                    let laneWidth = geo.size.width / CGFloat(place.lanes)
                    ForEach(Array(item.spans.enumerated()), id: \.offset) { index, span in
                        let top = offset(span.start, d, range) + 1
                        let h = max(offset(span.end, d, range) - offset(span.start, d, range) - 2, 15)
                        Block(item: item, height: h, width: max(laneWidth - 8, 8), narrow: laneWidth < 60)
                            .frame(width: max(laneWidth - 8, 8), height: h)
                            .offset(x: CGFloat(place.lane) * laneWidth + 4, y: top)
                            // Where sessions share the last lane, the earliest sits on top.
                            .zIndex(Double(items.count - order))
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(index == 0
                                ? WindowCopy.voiceOver(item, sharing: (shared[item.id] ?? []).map(\.title), calendar: calendar, twentyFourHour: twentyFourHour)
                                : "\(item.title), a later part of the same session")
                    }
                }
                if isToday { nowLine(d, range: range, height: height, width: geo.size.width) }
            }
        }
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .overlay(alignment: .leading) { Rectangle().fill(palette.line).frame(width: 1) }
    }

    @ViewBuilder private func nowLine(_ d: Int, range: (first: Int, last: Int), height: CGFloat, width: CGFloat) -> some View {
        let y = offset(now, d, range)
        if y >= 0, y <= height {
            ZStack(alignment: .leading) {
                Rectangle().fill(palette.now).frame(width: width + 1, height: 2)
                NowDot(color: palette.now, pulses: motion.ambient).offset(x: -5)
            }
            .offset(x: -1, y: y - 1)
            .zIndex(1000)
            .accessibilityHidden(true)
        }
    }

    /// Points from the grid's top to `date` on day `d`, by the wall clock so a 23 or 25 hour day
    /// still lines up with its hour labels.
    private func offset(_ date: Date, _ d: Int, _ range: (first: Int, last: Int)) -> CGFloat {
        guard week.days.indices.contains(d) else { return 0 }
        let hours = WeekLayout.hourOffset(date, onDay: week.days[d], firstHour: range.first, calendar: calendar)
        return CGFloat(hours) * Self.hourHeight
    }

    /// One session's span: the project's colour at 20% over the surface (30% on the dark skies), a 3 pt edge, the title and,
    /// from 56 pt tall, how long it ran.
    private struct Block: View {
        let item: WeekItem
        let height: CGFloat
        /// The block's width, edge and padding included.
        let width: CGFloat
        var narrow = false
        @Environment(\.skyPalette) private var palette

        private static let barWidth: CGFloat = 3
        private static let padding: CGFloat = 7
        private var small: Bool { height < 26 }
        private var fontSize: CGFloat { small ? 11.5 : 12.5 }

        /// A block too narrow for three letters and the ellipsis shows no title, only its edge: "…" or "Of…"
        /// says nothing. The full title stays in VoiceOver's label.
        private var showsTitle: Bool {
            let font = NSFont.systemFont(ofSize: fontSize, weight: .semibold)
            func measure(_ text: String) -> CGFloat { (text as NSString).size(withAttributes: [.font: font]).width }
            // A point of slack: the text's real room is a little less than the arithmetic says.
            let room = width - Self.barWidth - 2 * Self.padding - 1
            return min(measure(item.title), measure(String(item.title.prefix(3)) + "…")) <= room
        }

        /// Two lines only when the longest word (a hyphen ends a piece) fits the text's width; otherwise one line, cut with "…",
        /// so a word is never broken in the middle.
        private var canWrap: Bool {
            guard !small, !narrow else { return false }
            let font = NSFont.systemFont(ofSize: fontSize, weight: .semibold)
            let room = width - Self.barWidth - 2 * Self.padding - 1
            var pieces: [String] = []
            var current = ""
            for ch in item.title {
                if ch == " " { if !current.isEmpty { pieces.append(current) }; current = ""; continue }
                current.append(ch)
                if ch == "-" { pieces.append(current); current = "" }
            }
            if !current.isEmpty { pieces.append(current) }
            let longest = pieces.map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
            return longest <= room
        }

        var body: some View {
            let tone = Palette.c[min(item.colorIndex, 6)]
            let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
            HStack(spacing: 0) {
                Rectangle().fill(tone).frame(width: Self.barWidth)
                if showsTitle {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(item.title)
                            .font(.system(size: fontSize, weight: .semibold))
                            .foregroundStyle(palette.fg)
                            .lineLimit(canWrap ? 2 : 1)
                            .truncationMode(.tail)
                        if height >= 56, !narrow {
                            Text(HoursText.short(item.seconds)).font(.system(size: 11.5)).foregroundStyle(palette.dim)
                        }
                    }
                    .padding(.horizontal, Self.padding)
                    .padding(.top, small ? 1 : 4)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                } else {
                    Spacer(minLength: 0)
                }
            }
            .background(tone.opacity(palette.isDark ? 0.30 : 0.20))
            .background(palette.surface)
            .clipShape(shape)
            .overlay(shape.strokeBorder(palette.dim, style: StrokeStyle(lineWidth: item.noCommit ? 1 : 0, dash: [3, 2])))
        }
    }
}

/// The now line's dot with its halo (the mockup's `.w22now i`), the halo breathing while the window may move.
private struct NowDot: View {
    let color: Color
    let pulses: Bool

    var body: some View {
        if pulses {
            TimelineView(.animation(minimumInterval: SkyMotion.frameInterval(working: false))) { context in
                dot(phase: (sin(context.date.timeIntervalSinceReferenceDate * 2 * .pi / 2.4) + 1) / 2)
            }
        } else {
            dot(phase: 0.5)
        }
    }

    private func dot(phase: Double) -> some View {
        ZStack {
            Circle().fill(color.opacity(0.18 + 0.14 * phase)).frame(width: 16 + 3 * phase, height: 16 + 3 * phase)
            Circle().fill(color).frame(width: 10, height: 10)
        }
        .frame(width: 10, height: 10)
    }
}

// MARK: The sky glyphs

/// The little sun-on-the-horizon, sun, sunset and moon marks of the mockup (`w22_glyph`), drawn in the text's colour.
struct WeekSkyGlyph: View {
    let band: SkyBand
    var size: CGFloat = 13

    var body: some View {
        WeekGlyphShape(band: band)
            .stroke(style: StrokeStyle(lineWidth: 1.4 * size / 16, lineCap: .round, lineJoin: .round))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// The glyphs on a 16 × 16 grid.
struct WeekGlyphShape: Shape {
    let band: SkyBand

    func path(in rect: CGRect) -> Path {
        let s = rect.width / 16
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * s, y: rect.minY + y * s) }
        var p = Path()
        func line(_ a: (CGFloat, CGFloat), _ b: (CGFloat, CGFloat)) { p.move(to: pt(a.0, a.1)); p.addLine(to: pt(b.0, b.1)) }
        switch band {
        case .dawn:
            line((3, 11.5), (13, 11.5))
            arc(&p, from: (5, 11.5), to: (11, 11.5), r: 3, large: false, sweep: true, pt: pt, move: true)
            line((8, 4.5), (8, 6.5)); line((4.2, 7.2), (5.2, 8.2)); line((11.8, 7.2), (10.8, 8.2))
        case .day:
            p.addEllipse(in: CGRect(x: rect.minX + 5.4 * s, y: rect.minY + 5.4 * s, width: 5.2 * s, height: 5.2 * s))
            line((8, 2), (8, 3.6)); line((8, 12.4), (8, 14)); line((2, 8), (3.6, 8)); line((12.4, 8), (14, 8))
            line((3.8, 3.8), (4.9, 4.9)); line((11.1, 11.1), (12.2, 12.2)); line((3.8, 12.2), (4.9, 11.1)); line((11.1, 4.9), (12.2, 3.8))
        case .sunset:
            line((3, 11.5), (13, 11.5))
            arc(&p, from: (5, 11.5), to: (11, 11.5), r: 3, large: false, sweep: true, pt: pt, move: true)
            line((8, 3.5), (8, 6.7))
            p.move(to: pt(6.6, 5.4)); p.addLine(to: pt(8, 6.8)); p.addLine(to: pt(9.4, 5.4))
        case .night:
            arc(&p, from: (11.8, 10.2), to: (5.8, 4.2), r: 5, large: false, sweep: true, pt: pt, move: true)
            arc(&p, from: (5.8, 4.2), to: (11.8, 10.2), r: 5, large: true, sweep: false, pt: pt, move: false)
            p.closeSubpath()
        }
        return p
    }

    /// An SVG elliptical arc (circular), as short lines: from `a` to `b`, `large` for the long way round, `sweep` for the direction
    /// of increasing angle (clockwise on screen).
    private func arc(_ p: inout Path, from a: (CGFloat, CGFloat), to b: (CGFloat, CGFloat), r: CGFloat, large: Bool, sweep: Bool,
                     pt: (CGFloat, CGFloat) -> CGPoint, move: Bool) {
        let dx = b.0 - a.0, dy = b.1 - a.1
        let chord = sqrt(dx * dx + dy * dy)
        let mx = (a.0 + b.0) / 2, my = (a.1 + b.1) / 2
        let h = sqrt(max(r * r - chord * chord / 4, 0))
        let nx = -dy / chord, ny = dx / chord
        var best: (cx: CGFloat, cy: CGFloat, delta: CGFloat)?
        for sign in [CGFloat(1), -1] {
            let cx = mx + sign * h * nx, cy = my + sign * h * ny
            let a0 = atan2(a.1 - cy, a.0 - cx), a1 = atan2(b.1 - cy, b.0 - cx)
            var delta = a1 - a0
            if sweep { while delta < 0 { delta += 2 * .pi } } else { while delta > 0 { delta -= 2 * .pi } }
            let isLarge = abs(delta) > .pi + 0.0001
            if isLarge == large || h == 0 { best = (cx, cy, delta); break }
        }
        guard let best else { return }
        let a0 = atan2(a.1 - best.cy, a.0 - best.cx)
        let steps = 24
        for i in 0...steps {
            let t = a0 + best.delta * CGFloat(i) / CGFloat(steps)
            let point = pt(best.cx + r * cos(t), best.cy + r * sin(t))
            if i == 0 && move { p.move(to: point) } else { p.addLine(to: point) }
        }
    }
}
