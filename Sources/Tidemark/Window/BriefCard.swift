import SwiftUI
import TidemarkCore

/// What sits on the sky at the top of the Week pane (the mockup's `.w22bin`): the range and its buttons, the big hours and
/// what they mean, the brief, the two notes and the week's tanks. Drawn with plain stacks so it can be copied as a picture.
struct WeekBandContent<Buttons: View>: View {
    let week: WeekModel
    let now: Date
    let calendar: Calendar
    let usual: UsualWeek?
    @ViewBuilder var buttons: Buttons
    @Environment(\.skyPalette) private var palette

    private var isThisWeek: Bool { week.days.count > 7 && now >= week.days[0] && now < week.days[7] }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            titleRow
            bigRow.padding(.top, 8)
            if !week.brief.isEmpty {
                Text(week.brief)
                    .font(Theme.font(16, .medium))
                    .foregroundStyle(palette.fg)
                    .lineSpacing(3)
                    .frame(maxWidth: 580, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 12)
            }
            if week.sessions > 0 {
                TwoUp(minColumn: 320, spacing: 12) {
                    if week.projects.contains(where: { $0.seconds > 0 }) { WhereItWentCard(week: week) }
                    UnderWhichSkyCard(week: week, calendar: calendar)
                }
                .padding(.top, 14)
            }
            WeekTanks(week: week, now: now, calendar: calendar)
                .padding(.top, 16)
        }
    }

    /// The range with its buttons: the full month names when they fit beside the buttons, else the short form, else the buttons under it.
    private var titleRow: some View {
        func heading(_ text: String, lines: Int = 1) -> some View {
            Text(text)
                .font(.system(size: 24, weight: .bold))
                .tracking(-0.24)
                .foregroundStyle(palette.fg)
                .lineLimit(lines)
                .truncationMode(.tail)
                .accessibilityAddTraits(.isHeader)
        }
        let long = WeekInsights.longRange(week, calendar: calendar)
        let short = WindowCopy.range(week, calendar: calendar)
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                heading(long).fixedSize()
                Spacer(minLength: 12)
                HStack(spacing: 8) { buttons }.fixedSize()
            }
            HStack(spacing: 12) {
                heading(short).fixedSize()
                Spacer(minLength: 12)
                HStack(spacing: 8) { buttons }.fixedSize()
            }
            VStack(alignment: .leading, spacing: 10) {
                heading(short, lines: 2)
                HStack(spacing: 8) { buttons }.fixedSize()
            }
        }
    }

    private var bigRow: some View {
        HStack(alignment: .center, spacing: 18) {
            if week.total > 0 { BigHours(seconds: week.total) } else { ZeroHours() }
            VStack(alignment: .leading, spacing: 2) {
                Text(isThisWeek ? "so far this week" : "that week")
                    .font(Theme.font(15, .bold)).foregroundStyle(palette.fg)
                if week.sessions == 0 {
                    Text(isThisWeek ? "nothing yet this week" : "no sessions that week")
                        .font(Theme.font(14)).foregroundStyle(palette.dim)
                } else {
                    if let pace = WeekInsights.pace(week, usual: usual, now: now, calendar: calendar) {
                        Text(pace).font(Theme.font(14)).foregroundStyle(palette.dim)
                    }
                    stats
                }
            }
            .frame(maxWidth: 430, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var stats: some View {
        let line = WeekInsights.stats(week, calendar: calendar)
        let dim = palette.dim, fg = palette.fg
        let text: Text
        if let r = line.range(of: "high tide ") {
            text = Text(String(line[..<r.upperBound])).foregroundColor(dim)
                + Text(String(line[r.upperBound...])).fontWeight(.bold).foregroundColor(fg)
        } else {
            text = Text(line).foregroundColor(dim)
        }
        return text.font(Theme.font(13))
    }
}

/// "0h": the big number of a week with nothing in it (`BigHours` writes "0m").
private struct ZeroHours: View {
    @Environment(\.skyPalette) private var palette

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 1) {
            Text("0").font(.system(size: 56, weight: .ultraLight).monospacedDigit()).tracking(-1.7).foregroundStyle(palette.fg)
            Text("h").font(.system(size: 26, weight: .light)).foregroundStyle(palette.dim)
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("0 hours")
    }
}

// MARK: Layouts that choose by the width they are offered

/// Two views side by side (equal widths and heights) when each gets `minColumn` points, else one above the other.
struct TwoUp: Layout {
    var minColumn: CGFloat
    var spacing: CGFloat = 12

    private func side(_ proposal: ProposedViewSize) -> Bool { (proposal.width ?? .infinity) >= minColumn * 2 + spacing }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? minColumn * 2 + spacing
        if side(proposal) {
            let column = (width - spacing) / 2
            let tallest = subviews.map { $0.sizeThatFits(ProposedViewSize(width: column, height: nil)).height }.max() ?? 0
            return CGSize(width: width, height: tallest)
        }
        let heights = subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height }
        return CGSize(width: width, height: heights.reduce(0, +) + spacing * CGFloat(max(subviews.count - 1, 0)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        if side(ProposedViewSize(width: bounds.width, height: nil)) {
            let column = (bounds.width - spacing) / 2
            let tallest = subviews.map { $0.sizeThatFits(ProposedViewSize(width: column, height: nil)).height }.max() ?? 0
            for (i, view) in subviews.enumerated() {
                view.place(at: CGPoint(x: bounds.minX + CGFloat(i) * (column + spacing), y: bounds.minY),
                           proposal: ProposedViewSize(width: column, height: tallest))
            }
        } else {
            var y = bounds.minY
            for view in subviews {
                let height = view.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil)).height
                view.place(at: CGPoint(x: bounds.minX, y: y), proposal: ProposedViewSize(width: bounds.width, height: height))
                y += height + spacing
            }
        }
    }
}

// MARK: The two notes

/// A sentence in parts: the words in the dim colour, the bold parts in the bright one.
struct SaidText: View {
    let parts: [TextPart]
    @Environment(\.skyPalette) private var palette

    var body: some View {
        let dim = palette.dim, fg = palette.fg
        let text = parts.reduce(Text("")) { acc, part in
            acc + (part.bold ? Text(part.text).fontWeight(.semibold).foregroundColor(fg) : Text(part.text).foregroundColor(dim))
        }
        text.font(Theme.font(14)).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
    }
}

/// "Where it went": a sentence, a bar of the projects' shares in their colours and the legend. At most six projects; the rest are "Other".
struct WhereItWentCard: View {
    let week: WeekModel
    @Environment(\.skyPalette) private var palette

    struct Slice: Identifiable {
        var name: String
        var seconds: TimeInterval
        var colorIndex: Int
        var id: String { name }
    }

    static func slices(_ projects: [ProjectTotal]) -> [Slice] {
        let all = projects.filter { $0.seconds > 0 }
        var out = all.prefix(6).map { Slice(name: $0.name, seconds: $0.seconds, colorIndex: $0.colorIndex) }
        let rest = all.dropFirst(6)
        if !rest.isEmpty { out.append(Slice(name: "Other", seconds: rest.reduce(0) { $0 + $1.seconds }, colorIndex: 6)) }
        return out
    }

    var body: some View {
        let slices = Self.slices(week.projects)
        let sum = slices.reduce(0) { $0 + $1.seconds }
        SkyCard {
            Text("Where it went").skyEyebrow()
            if let top = slices.first, sum > 0 {
                SaidText(parts: WeekInsights.whereSentence(project: top.name, share: top.seconds / sum)).padding(.top, 4).padding(.bottom, 8)
                ProjectBar(projects: slices.map { ProjectTotal(name: $0.name, seconds: $0.seconds, sessions: 0, commits: 0, colorIndex: $0.colorIndex) })
                    .accessibilityHidden(true)
                WeekFlowLayout(spacing: 14, lineSpacing: 4) {
                    ForEach(slices) { slice in
                        HStack(spacing: 5) {
                            RoundedRectangle(cornerRadius: 3).fill(Palette.c[min(slice.colorIndex, 6)]).frame(width: 9, height: 9)
                            Text(slice.name).foregroundStyle(palette.dim).lineLimit(1).truncationMode(.tail)
                            Text(HoursText.short(slice.seconds)).fontWeight(.semibold).foregroundStyle(palette.fg)
                            Text("\(Int((slice.seconds / sum * 100).rounded()))%").foregroundStyle(palette.faint)
                        }
                        .font(Theme.font(13))
                        .frame(maxWidth: 300, alignment: .leading)
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.top, 8)
            }
        }
    }
}

/// The sky split of the items last asked about: the week's items are walked hour by hour, so a redraw of the same week reuses it.
@MainActor
final class SkySplitCache: ObservableObject {
    private var items: [WeekItem]?
    private var value = SkySplit()

    func split(_ new: [WeekItem], calendar: Calendar) -> SkySplit {
        if let items, items == new { return value }
        value = WeekInsights.skySplit(new, calendar: calendar)
        items = new
        return value
    }
}

/// "Under which sky": how the hours fell under dawn, day, sunset and night, with the days that ran into sunset or started at dawn.
struct UnderWhichSkyCard: View {
    let week: WeekModel
    let calendar: Calendar
    @Environment(\.skyPalette) private var palette
    @StateObject private var cache = SkySplitCache()

    var body: some View {
        let split = cache.split(week.items, calendar: calendar)
        SkyCard {
            Text("Under which sky").skyEyebrow()
            SaidText(parts: WeekInsights.skySentence(split, dayNames: WeekInsights.dayNames(week, calendar: calendar)))
                .padding(.top, 4).padding(.bottom, 8)
            SkyShareBar(split: split).accessibilityHidden(true)
            WeekFlowLayout(spacing: 14, lineSpacing: 4) {
                ForEach(SkyBand.allCases, id: \.self) { band in
                    let seconds = split.seconds(band)
                    HStack(spacing: 5) {
                        WeekSkyGlyph(band: band, size: 13)
                        Text(Self.name(band)).foregroundStyle(palette.dim)
                        Text(seconds > 0 ? HoursText.short(seconds) : "none").fontWeight(.semibold).foregroundStyle(palette.fg)
                    }
                    .font(Theme.font(13))
                    .foregroundStyle(palette.dim)
                    .opacity(seconds > 0 ? 1 : 0.6)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.top, 8)
        }
    }

    static func name(_ band: SkyBand) -> String {
        switch band {
        case .dawn: "Dawn"
        case .day: "Day"
        case .sunset: "Sunset"
        case .night: "Night"
        }
    }
}

/// The bar of the four skies, each as wide as the time under it, in its own gradient.
struct SkyShareBar: View {
    let split: SkySplit

    static func gradient(_ band: SkyBand) -> LinearGradient {
        func c(_ v: UInt32) -> Color { Color(.sRGB, red: Double(v >> 16 & 0xFF) / 255, green: Double(v >> 8 & 0xFF) / 255, blue: Double(v & 0xFF) / 255) }
        let stops: [Color]
        switch band {
        case .dawn: stops = [c(0xF2C3C3), c(0xFFE0C4)]
        case .day: stops = [c(0x7DB8FF), c(0xB9DCFF)]
        case .sunset: stops = [c(0x9C4C7C), c(0xEE8A5C)]
        case .night: stops = [c(0x18214B), c(0x18214B)]
        }
        return LinearGradient(colors: stops, startPoint: .leading, endPoint: .trailing)
    }

    var body: some View {
        let shown = SkyBand.allCases.filter { split.seconds($0) > 0 }
        let total = shown.reduce(0) { $0 + split.seconds($1) }
        GeometryReader { geo in
            let room = max(geo.size.width - 2 * CGFloat(max(shown.count - 1, 0)), 0)
            HStack(spacing: 2) {
                ForEach(shown, id: \.self) { band in
                    Rectangle().fill(Self.gradient(band)).frame(width: max(total > 0 ? room * split.seconds(band) / total : 0, 3))
                }
            }
        }
        .frame(height: 10)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

// MARK: Tanks

/// One tank of water per day, lined up with the grid's day columns: its hours in a pill above, "ahead" for days still to
/// come, today outlined with bubbles. A full tank is ten hours.
struct WeekTanks: View {
    let week: WeekModel
    let now: Date
    let calendar: Calendar
    @Environment(\.skyPalette) private var palette

    static let tankHeight: CGFloat = 102
    static let pillHeight: CGFloat = 26

    var body: some View {
        let tide = WeekInsights.highTide(week.perDay)
        HStack(alignment: .top, spacing: 0) {
            Color.clear.frame(width: WeekGridMetrics.axisWidth, height: 1)
            ForEach(0..<7, id: \.self) { d in
                tank(d, high: tide == d).frame(maxWidth: .infinity)
            }
        }
        // A new week fills again.
        .id(week.start)
    }

    private func tank(_ d: Int, high: Bool) -> some View {
        let hours = week.perDay.indices.contains(d) ? week.perDay[d] : 0
        let date = week.days.indices.contains(d) ? week.days[d] : week.start
        let ahead = date > now
        let today = calendar.isDate(date, inSameDayAs: now)
        // The pill rides above the tank without taking part in the column's width, so the seven tanks stay equal.
        return WaterTank(fraction: hours / 36000, future: ahead, today: today, bubbles: today && hours > 0, seed: 40 + d,
                         riseDelay: Double(d) * 0.12)
            .frame(height: Self.tankHeight)
            .overlay(alignment: .top) {
                GeometryReader { proxy in
                    label(hours: hours, ahead: ahead, today: today, high: high, roomy: proxy.size.width >= 80)
                        .frame(height: Self.pillHeight)
                        .fixedSize()
                        .frame(width: proxy.size.width)
                        .offset(y: -(Self.pillHeight + 4))
                }
            }
            .padding(.top, Self.pillHeight + 4)
            .padding(.horizontal, 9)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WeekInsights.tankVoiceOver(week, day: d, now: now, calendar: calendar))
    }

    @ViewBuilder private func label(hours: TimeInterval, ahead: Bool, today: Bool, high: Bool, roomy: Bool) -> some View {
        if ahead {
            SkyPill(text: "ahead", style: .ahead)
        } else if hours <= 0 {
            SkyPill(text: "none", style: .ahead)
        } else {
            let text = HoursText.short(hours)
            let style: SkyPill.Style = high ? .high : .normal
            if today {
                SkyPill(text: text, small: roomy ? "so far" : "", style: style)
            } else {
                SkyPill(text: text, style: style)
            }
        }
    }
}

// MARK: The bar of projects

/// The bar of a week's projects, each as wide as its share, with 2 pt gaps, 10 pt tall.
struct ProjectBar: View {
    let projects: [ProjectTotal]

    var body: some View {
        let shown = projects.filter { $0.seconds > 0 }
        let total = shown.reduce(0) { $0 + $1.seconds }
        GeometryReader { geo in
            let room = max(geo.size.width - 2 * CGFloat(max(shown.count - 1, 0)), 0)
            HStack(spacing: 2) {
                ForEach(shown, id: \.name) { p in
                    Rectangle()
                        .fill(Palette.c[min(p.colorIndex, 6)])
                        .frame(width: max(total > 0 ? room * p.seconds / total : 0, 3))
                }
            }
        }
        .frame(height: 10)
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}

/// Wraps its children onto lines, as many to a line as fit.
struct WeekFlowLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        layout(proposal.width ?? .infinity, subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(bounds.width, subviews)
        for (subview, origin) in zip(subviews, result.origins) {
            subview.place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y), proposal: .unspecified)
        }
    }

    private func layout(_ width: CGFloat, _ subviews: Subviews) -> (size: CGSize, origins: [CGPoint]) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0, widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += lineHeight + lineSpacing; lineHeight = 0 }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            widest = max(widest, x - spacing)
            lineHeight = max(lineHeight, size.height)
        }
        return (CGSize(width: widest, height: y + lineHeight), origins)
    }
}
