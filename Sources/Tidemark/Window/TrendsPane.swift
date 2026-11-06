import SwiftUI
import TidemarkCore

/// Trends under the sky: the weeks as layers of water in the band, then the week labels, insight cards, when you work and
/// one row per project (or tag). A row opens its own tide and weeks.
struct TrendsPane: View {
    @StateObject private var model: TrendsPaneModel
    private let onOpenWeek: (Date) -> Void

    init(store: CalendarStoring, settings: Settings, now: @escaping () -> Date, onOpenWeek: @escaping (Date) -> Void) {
        _model = StateObject(wrappedValue: TrendsPaneModel(store: store, settings: settings, now: now))
        self.onOpenWeek = onOpenWeek
    }

    /// For renders: a pane on a model that already exists.
    init(model: TrendsPaneModel, onOpenWeek: @escaping (Date) -> Void) {
        _model = StateObject(wrappedValue: model)
        self.onOpenWeek = onOpenWeek
    }

    var body: some View {
        TrendsView(model: model, onOpenWeek: onOpenWeek)
            .onAppear { model.reloadIfNeeded() }
    }
}

private struct TrendsView: View {
    @ObservedObject var model: TrendsPaneModel
    let onOpenWeek: (Date) -> Void
    @Environment(\.skyPalette) private var palette

    var body: some View {
        if let row = model.openRow {
            TrendDetail(row: row, trends: model.trends, now: model.now(), onBack: { model.open = nil }, onOpenWeek: onOpenWeek)
        } else {
            list
        }
    }

    private var list: some View {
        let insights = model.insights
        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SkyBandHeader(name: "trends") { band(insights) }
                below(insights)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: The band

    private func band(_ insights: TrendInsights) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            SkyTitleRow(title: "Trends") {
                SkySegmented(options: [(8, "8 weeks"), (13, "Quarter")], selection: Binding(get: { model.count }, set: { model.count = $0 }))
                SkySegmented(options: [(TrendGrouping.project, "Projects"), (TrendGrouping.tag, "Tags")],
                             selection: Binding(get: { model.grouping }, set: { model.grouping = $0 }))
            }
            bigRow(insights).padding(.top, 8)
            TrendsChart(insights: insights, trigger: model.riseKey).padding(.top, 16).padding(.bottom, -16)
        }
    }

    private func bigRow(_ insights: TrendInsights) -> some View {
        HStack(alignment: .center, spacing: 18) {
            if insights.isEmpty {
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    Text("0").font(.system(size: 56, weight: .ultraLight).monospacedDigit()).tracking(-1.7).foregroundStyle(palette.fg)
                    Text("h").font(.system(size: 26, weight: .light)).foregroundStyle(palette.dim)
                }
                .fixedSize()
                .accessibilityLabel("0 hours")
            } else {
                BigHours(seconds: insights.bigSeconds)
            }
            VStack(alignment: .leading, spacing: 2) {
                if !insights.bigLabel.isEmpty {
                    Text(insights.bigLabel).font(Theme.font(15, .semibold)).foregroundStyle(palette.fg)
                }
                sentence(insights)
                    .font(Theme.font(14)).foregroundStyle(palette.dim)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: 430, alignment: .leading)
            Spacer(minLength: 0)
        }
        .padding(.trailing, 50)   // the sun or moon sits at the band's right
    }

    private func sentence(_ insights: TrendInsights) -> Text {
        var text = Text(insights.averageSentence)
        if let p = insights.partialSentence {
            text = text + Text(" " + p.before) + Text(p.hours).fontWeight(.bold).foregroundColor(palette.fg) + Text(p.after)
        }
        return text
    }

    // MARK: Below the band

    private func below(_ insights: TrendInsights) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if !insights.isEmpty {
                WeekLabels(insights: insights)
                Legend(layers: insights.layers).padding(.top, 8)
                if !insights.insights.isEmpty { InsightCards(insights: insights).padding(.top, 14) }
                WhenYouWork(insights: insights, riseKey: model.riseKey).padding(.top, 12)
            }
            ProjectsTable(model: model, insights: insights).padding(.top, 12)
        }
        .padding(EdgeInsets(top: 14, leading: 24, bottom: 24, trailing: 24))
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: Week labels and legend

/// The week labels under the chart: the first from the left edge, "This week" bold at the right, the quarter's every other week.
struct WeekLabels: View {
    let insights: TrendInsights
    @Environment(\.skyPalette) private var palette

    var body: some View {
        GeometryReader { geo in
            let n = insights.model.weeks.count
            ZStack(alignment: .topLeading) {
                ForEach(Array(0..<n), id: \.self) { i in
                    if n <= 8 || (n - 1 - i) % 2 == 0 {
                        let last = i == n - 1 && insights.model.lastIsPartial
                        let x = n < 2 ? 0 : geo.size.width * CGFloat(i) / CGFloat(n - 1)
                        AnchoredLabel(x: x, edge: i == 0 ? .leading : (i == n - 1 ? .trailing : .center)) {
                            Text(insights.weekLabel(i))
                                .font(Theme.font(12.5, last ? .semibold : .regular))
                                .foregroundStyle(last ? palette.fg : palette.dim)
                        }
                    }
                }
            }
        }
        .frame(height: 18)
        .accessibilityHidden(true)
    }
}

private struct Legend: View {
    let layers: [TrendInsights.Layer]
    @Environment(\.skyPalette) private var palette

    private var items: some View {
        ForEach(Array(layers.enumerated()), id: \.offset) { _, layer in
            HStack(spacing: 5) {
                RoundedRectangle(cornerRadius: 3).fill(Palette.c[min(max(layer.colorIndex, 0), Palette.c.count - 1)]).frame(width: 9, height: 9)
                Text(layer.name).lineLimit(1)
            }
            .fixedSize()
        }
    }

    private var hint: some View {
        Text("Hover a week to see what was in it").font(Theme.font(12.5)).foregroundStyle(palette.faint).fixedSize()
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 14) { items; Spacer(minLength: 12); hint }
            VStack(alignment: .leading, spacing: 4) { WrapLayout(spacing: 14, lineSpacing: 4) { items }; hint }
        }
        .font(Theme.font(13))
        .foregroundStyle(palette.dim)
    }
}

// MARK: Insight cards

private struct InsightCards: View {
    let insights: TrendInsights

    var body: some View {
        let cards = insights.insights
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 12) {
                ForEach(Array(cards.enumerated()), id: \.offset) { _, c in InsightCard(insight: c, insights: insights).frame(minWidth: 209, idealWidth: 209, maxWidth: .infinity) }
            }
            .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 12) {
                ForEach(Array(cards.enumerated()), id: \.offset) { _, c in InsightCard(insight: c, insights: insights) }
            }
        }
    }
}

private struct InsightCard: View {
    let insight: TrendInsights.Insight
    let insights: TrendInsights
    @Environment(\.skyPalette) private var palette

    private var eyebrowColor: Color {
        switch insight.kind {
        case .rising: palette.isDark ? Color(.sRGB, red: 0x3C / 255, green: 0xC2 / 255, blue: 0x91 / 255) : Color(.sRGB, red: 0x1E / 255, green: 0x9E / 255, blue: 0x6E / 255)
        case .steady: palette.dim
        case .share: palette.hasSky ? palette.button : palette.button
        }
    }

    private var icon: String {
        switch insight.kind {
        case .rising: "arrow.up.right"
        case .steady: "water.waves"
        case .share: "clock"
        }
    }

    var body: some View {
        let color = Palette.c[min(max(insight.row.colorIndex, 0), Palette.c.count - 1)]
        SkyCard(below: true) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 9.5, weight: .bold))
                    .frame(width: 20, height: 20)
                    .background(Circle().fill(palette.line))
                    .foregroundStyle(palette.fg)
                Text(insight.eyebrow).skyEyebrow().foregroundStyle(eyebrowColor)
            }
            HStack(spacing: 7) {
                RoundedRectangle(cornerRadius: 3).fill(color).frame(width: 10, height: 10)
                Text(insight.row.name).font(Theme.font(16, .semibold)).foregroundStyle(palette.fg).lineLimit(1)
            }
            .padding(.top, 3)
            Text(insight.sentence)
                .font(Theme.font(13)).foregroundStyle(palette.dim).lineSpacing(1.5)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 3)
            Spacer(minLength: 10)
            Sparkline(values: Array(insight.row.seconds), color: color, height: 34)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(insight.eyebrow): \(insight.row.name). \(insight.sentence)")
    }
}

// MARK: When you work

private struct WhenYouWork: View {
    let insights: TrendInsights
    let riseKey: String
    @Environment(\.skyPalette) private var palette

    var body: some View {
        SkyCard(below: true) {
            Text("When you work").skyEyebrow()
            if let s = insights.workSentence {
                (Text(s.headline).fontWeight(.bold).foregroundColor(palette.fg) + Text(s.detail.isEmpty ? "" : " " + s.detail))
                    .font(Theme.font(14)).foregroundStyle(palette.dim).lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4).padding(.bottom, 8)
            }
            ClockStrip(insights: insights, riseKey: riseKey)
        }
    }
}

/// The 24-hour sky with a bar per hour on it (fixed colours: it is the day's own sky, whatever the window's), and its ticks.
private struct ClockStrip: View {
    let insights: TrendInsights
    let riseKey: String
    @Environment(\.skyPalette) private var palette

    private static let stops: [(Double, UInt32)] = [
        (0, 0x0C1330), (4.6, 0x18214B), (5.4, 0xF2C3C3), (7.6, 0xFFE8CF), (8.4, 0x98C8FF), (16.6, 0xC9E5FF),
        (17.4, 0x9C4C7C), (19.6, 0xEE8A5C), (20.4, 0x18214B), (24, 0x0C1330),
    ]
    private static let height: CGFloat = 96

    private func gradient() -> Gradient {
        Gradient(stops: Self.stops.map { h, c in
            .init(color: Color(.sRGB, red: Double(c >> 16 & 0xFF) / 255, green: Double(c >> 8 & 0xFF) / 255, blue: Double(c & 0xFF) / 255), location: h / 24)
        })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            GeometryReader { geo in
                strip(width: geo.size.width)
            }
            .frame(height: Self.height)
            GeometryReader { geo in
                ticks(width: geo.size.width)
            }
            .frame(height: 18)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(insights.stripSummary)
    }

    private func strip(width: CGFloat) -> some View {
        let bw = width / 24
        let hours = insights.model.byHour
        let top = max(hours.max() ?? 0, 1)
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return ZStack(alignment: .topLeading) {
            shape.fill(LinearGradient(gradient: gradient(), startPoint: .leading, endPoint: .trailing))
            bandName("NIGHT", x: 10, anchor: .leading, width: width)
            bandName("DAWN", x: bw * 6.5, anchor: .center, width: width)
            bandName("DAY", x: bw * 12.5, anchor: .center, width: width)
            bandName("SUNSET", x: bw * 18.5, anchor: .center, width: width)
            bandName("NIGHT", x: width - 10, anchor: .trailing, width: width)
            ZStack(alignment: .topLeading) {
                ForEach(0..<min(hours.count, 24), id: \.self) { hr in
                    if hours[hr] > 0 {
                        let h = 6 + CGFloat(hours[hr] / top) * (Self.height - 30)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.white.opacity(0.88))
                            .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Color(.sRGB, red: 10 / 255, green: 20 / 255, blue: 60 / 255, opacity: 0.25), lineWidth: 1))
                            .frame(width: bw - 6, height: h)
                            .offset(x: CGFloat(hr) * bw + 3, y: Self.height - h)
                    }
                }
            }
            .frame(width: width, height: Self.height, alignment: .topLeading)
            .tideRise(on: riseKey)
            StripHover(insights: insights, hours: hours, width: width, height: Self.height)
        }
        .frame(width: width, height: Self.height)
    }

    /// The hovered hour's label, with the hover state of its own: moving the mouse redraws this and not the bars.
    private struct StripHover: View {
        let insights: TrendInsights
        let hours: [TimeInterval]
        let width: CGFloat
        let height: CGFloat
        @StateObject private var hover = PaneBox<Int?>(nil)
        @Environment(\.skyPalette) private var palette

        var body: some View {
            let bw = width / 24
            ZStack(alignment: .topLeading) {
                if let hr = hover.value, hours.indices.contains(hr), hours[hr] > 0 {
                    Text(insights.hover(hour: hr))
                        .font(Theme.font(12, .semibold)).foregroundStyle(palette.pillInk)
                        .fixedSize()
                        .padding(.horizontal, 9).padding(.vertical, 5)
                        .background(Capsule().fill(palette.pill).shadow(color: .black.opacity(0.22), radius: 5, y: 3))
                        .offset(x: min(max(CGFloat(hr) * bw + bw / 2 - 70, 0), max(width - 150, 0)), y: 6)
                        .allowsHitTesting(false)
                }
                Color.clear.contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let p):
                            let hr = min(max(Int(p.x / bw), 0), 23)
                            if hover.value != hr { hover.value = hr }
                        case .ended: hover.value = nil
                        }
                    }
            }
            .frame(width: width, height: height, alignment: .topLeading)
        }
    }

    private func bandName(_ text: String, x: CGFloat, anchor: Alignment, width: CGFloat) -> some View {
        AnchoredLabel(x: x, y: 12, edge: anchor == .leading ? .leading : (anchor == .trailing ? .trailing : .center)) {
            Text(text).font(.system(size: 11, weight: .bold)).tracking(0.55).foregroundStyle(Color.white.opacity(0.85))
        }
        .allowsHitTesting(false)
    }

    private func ticks(width: CGFloat) -> some View {
        let bw = width / 24
        let marks: [(Int, String)] = [(0, "12 AM"), (6, "6 AM"), (12, "noon"), (18, "6 PM"), (24, "12 AM")]
        return ZStack(alignment: .topLeading) {
            ForEach(Array(marks.enumerated()), id: \.offset) { _, m in
                AnchoredLabel(x: CGFloat(m.0) * bw, y: 7, edge: m.0 == 0 ? .leading : (m.0 == 24 ? .trailing : .center)) {
                    Text(m.1).font(Theme.font(12)).foregroundStyle(palette.faint)
                }
            }
        }
        .padding(.top, 2)
    }
}

// MARK: The table

private struct ProjectsTable: View {
    @ObservedObject var model: TrendsPaneModel
    let insights: TrendInsights
    @Environment(\.skyPalette) private var palette

    var body: some View {
        SkyCard(below: true) {
            Text(TrendInsights.tableTitle(model.grouping, weeks: model.trends.weeks.count)).skyEyebrow()
            if model.trends.rows.isEmpty {
                Text(insights.averageSentence).font(Theme.font(13)).foregroundStyle(palette.dim).padding(.vertical, 10)
            }
            ForEach(Array(model.trends.rows.enumerated()), id: \.offset) { _, row in
                TableRow(row: row, insights: insights, grouping: model.grouping) { model.open = row.name }
            }
            if !model.trends.rows.isEmpty {
                Text(TrendInsights.tableFooter(model.grouping)).font(Theme.font(13)).foregroundStyle(palette.faint).padding(.top, 12)
            }
        }
    }
}

/// A row: dot and name, a word chip, the weeks as a sparkline, the total, the share and a chevron.
private struct TableRow: View {
    let row: TrendRow
    let insights: TrendInsights
    let grouping: TrendGrouping
    let open: () -> Void
    @Environment(\.skyPalette) private var palette

    private var color: Color { Palette.c[min(max(row.colorIndex, 0), Palette.c.count - 1)] }

    private func name(wide: Bool) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 3).fill(color).frame(width: 10, height: 10)
            Text(row.name).font(Theme.font(14, .semibold)).foregroundStyle(palette.fg).lineLimit(1).truncationMode(.tail)
        }
        .frame(width: wide ? 170 : nil, alignment: .leading)
    }

    @ViewBuilder private var chip: some View {
        if let word = insights.word(for: row) {
            Text(word.text).font(Theme.font(12, .semibold)).lineLimit(1).fixedSize()
                .padding(.horizontal, 9).padding(.vertical, 3)
                .foregroundStyle(chipInk(word)).background(Capsule().fill(chipFill(word)))
        }
    }

    private func chipInk(_ word: TrendInsights.RowWord) -> Color {
        switch word {
        case .mainTide: palette.buttonInk
        case .rising, .busier: palette.isDark ? Color(.sRGB, red: 0x6F / 255, green: 0xE0 / 255, blue: 0xB4 / 255) : Color(.sRGB, red: 0x1E / 255, green: 0x7F / 255, blue: 0x5A / 255)
        case .new: palette.isDark ? Color(.sRGB, red: 0xF3 / 255, green: 0xA6 / 255, blue: 0xC8 / 255) : Color(.sRGB, red: 0xA8 / 255, green: 0x41 / 255, blue: 0x7A / 255)
        default: palette.dim
        }
    }

    private func chipFill(_ word: TrendInsights.RowWord) -> Color {
        switch word {
        case .mainTide: palette.button
        case .rising, .busier: palette.isDark ? Color(.sRGB, red: 60 / 255, green: 194 / 255, blue: 145 / 255, opacity: 0.16) : Color(.sRGB, red: 30 / 255, green: 158 / 255, blue: 110 / 255, opacity: 0.14)
        case .new: palette.isDark ? Color(.sRGB, red: 228 / 255, green: 122 / 255, blue: 168 / 255, opacity: 0.16) : Color(.sRGB, red: 212 / 255, green: 87 / 255, blue: 140 / 255, opacity: 0.14)
        default: palette.line
        }
    }

    private var numbers: some View {
        Group {
            Text(HoursText.short(row.total)).font(Theme.font(14, .semibold)).foregroundStyle(palette.fg)
                .fixedSize().frame(minWidth: 64, alignment: .trailing)
            Text("\(insights.sharePercent(row))%").font(Theme.font(14)).foregroundStyle(palette.faint)
                .frame(width: 44, alignment: .trailing)
            Text("›").font(.system(size: 18)).foregroundStyle(palette.faint).frame(width: 14)
        }
        .lineLimit(1)
    }

    var body: some View {
        Button(action: open) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    name(wide: true)
                    ZStack(alignment: .leading) { Color.clear.frame(width: 140, height: 1); chip }.frame(width: 140, alignment: .leading)
                    Sparkline(values: row.seconds, color: color, height: 30).frame(minWidth: 90)
                    numbers
                }
                HStack(spacing: 10) {
                    name(wide: false)
                    Spacer(minLength: 4)
                    chip
                    numbers
                }
            }
            .padding(.vertical, 9).padding(.horizontal, 2)
            .overlay(alignment: .bottom) { palette.line.frame(height: 1) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(PanesCopy.trendRowVoiceOver(row, weeks: insights.model.weeks.count, grouping: grouping)
                            + (insights.word(for: row).map { " \($0.text)." } ?? ""))
    }
}
