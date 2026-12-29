import SwiftUI
import TidemarkCore

/// The chosen plan under the band, on the window's own colour: this week's tide (or a model or 5-hour limit's), then Pace and the
/// busiest hours side by side (stacked below 700 pt).
struct UsageDetail: View {
    @ObservedObject var model: AppModel
    let org: Org
    let summary: UsageSummary
    @ObservedObject var chosen: UsageSelection

    /// The plan's limits that are shown, in row order.
    private var kinds: [LimitKind] { summary.limits.filter { $0.id.org == org.id }.map(\.id.kind) }

    var body: some View {
        // A limit that went away (a hidden model's) falls back to the week.
        let kind = kinds.contains(chosen.kind) ? chosen.kind : .week
        VStack(alignment: .leading, spacing: 12) {
            TideCard(model: model, org: org, summary: summary, chosen: chosen, kind: kind, kinds: kinds)
            if let raw = model.latest[org.id] {
                let reading = raw.adjusted(to: model.now)
                UsageTwoUp {
                    PaceCardView(model: model, org: org, reading: reading)
                    BusiestCardView(model: model, reading: reading)
                }
            }
        }
    }
}

// MARK: The tide

/// "This week's tide · Harbor Labs": the sentence on how to read it, the choice of limit, the chart and its keys.
private struct TideCard: View {
    @ObservedObject var model: AppModel
    let org: Org
    let summary: UsageSummary
    @ObservedObject var chosen: UsageSelection
    let kind: LimitKind
    let kinds: [LimitKind]
    @Environment(\.skyPalette) private var palette

    private static func word(_ kind: LimitKind) -> String {
        switch kind {
        case .week: "Week"
        case .model(let name): name
        case .session: "5 hours"
        }
    }

    private struct Drawn {
        var series: TideSeries
        var window: String
        var past: Bool
        var detail: LimitDetail?
        var explainer: [TextRun]
    }

    var body: some View {
        let now = model.now, f = model.formatting
        let raw = model.latest[org.id]
        let reading = raw?.adjusted(to: now)
        let previous: LeftChart? = kind == .week ? model.derived("tide-last|\(org.id)") { reading.flatMap { LeftChart.lastWeek(reading: $0, history: model.history) } } : nil
        let showsLast = previous != nil && chosen.lastWeek
        SkyCard(below: true) {
            Text(UsageCopy.tideEyebrow(kind: kind, org: org.name, lastWeek: showsLast)).skyEyebrow()
            header(previous: previous, reading: reading, showsLast: showsLast)
            if let raw, let reading {
                content(raw: raw, reading: reading, previous: previous, showsLast: showsLast)
            } else {
                Text(UsageCopy.unreadLine(model.orgProblems[org.id])).font(Theme.font(14)).foregroundStyle(palette.dim).padding(.top, 8)
            }
        }
    }

    // MARK: Header

    private func header(previous: LeftChart?, reading: Reading?, showsLast: Bool) -> some View {
        let choices = VStack(alignment: .trailing, spacing: 8) {
            if kinds.count > 1 {
                SkySegmented(options: kinds.map { ($0, Self.word($0)) }, selection: Binding(get: { kind }, set: { chosen.kind = $0 }))
            }
            if previous != nil {
                SkySegmented(options: [(false, "Now"), (true, "Last week")], selection: Binding(get: { chosen.lastWeek }, set: { chosen.lastWeek = $0 }))
            }
        }
        .fixedSize()
        if reading == nil { return AnyView(EmptyView()) }
        return AnyView(ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 12) {
                explainer(reading: reading, showsLast: showsLast).frame(maxWidth: 560, alignment: .leading)
                Spacer(minLength: 8)
                choices
            }
            VStack(alignment: .leading, spacing: 10) {
                explainer(reading: reading, showsLast: showsLast)
                choices
            }
        }
        .padding(.top, 4))
    }

    private func explainer(reading: Reading?, showsLast: Bool) -> some View {
        let now = model.now
        let pace = reading.flatMap { PaceReading.make(reading: $0, now: now) }
        // Whether the forecast fills before the reset (a nearly-out plan is red, not "runs out early", but still fills early).
        let early = model.forecast(for: org)?.fillsBeforeReset ?? false
        let out = (reading?.week ?? 0) >= 100
        let runs = showsLast
            ? [TextRun("The water is what was used. "), TextRun("The dashed diagonal is even pace", bold: true),
               TextRun(": under it, the week would have lasted.")]
            : UsageCopy.tideExplainer(kind: kind, name: org.name, pace: pace, runsOutEarly: early, isOut: out,
                                      hasWeek: reading?.weekResetsAt != nil)
        return usageText(runs, bold: palette.fg, plain: palette.dim)
            .font(Theme.font(14)).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Chart

    @ViewBuilder private func content(raw: Reading, reading: Reading, previous: LeftChart?, showsLast: Bool) -> some View {
        let now = model.now, f = model.formatting, t = model.settings.thresholds
        let old = !raw.isFresh(now: now)
        if kind == .week {
            if let chart = showsLast ? previous : model.derived("tide-chart|\(org.id)", { LeftChart.make(reading: reading, history: model.history, now: now) }) {
                if old, !showsLast {
                    Text(UsageCopy.asOfLine(raw.time, now: now, formatting: f)).font(Theme.font(12.5)).foregroundStyle(palette.dim).padding(.top, 8)
                }
                let series = model.derived("tide-series|\(org.id)|\(showsLast)") { TideSeries.make(chart: chart, formatting: f) }
                chartBlock(series, kind: .week, last: showsLast, old: old, now: now)
            } else {
                note(old ? Self.resetSince(raw, now: now, formatting: f) : "Not started. It starts when you next use it.")
            }
        } else {
            let id = LimitID(org: org.id, kind: kind)
            if let detail = model.derived("limit-detail|\(org.id)|\(kind)", { LimitDetails.make(id, reading: reading, history: model.history, now: now, thresholds: t) }) {
                if old {
                    Text(UsageCopy.asOfLine(raw.time, now: now, formatting: f)).font(Theme.font(12.5)).foregroundStyle(palette.dim).padding(.top, 8)
                }
                chartBlock(model.derived("limit-series|\(org.id)|\(kind)") { TideSeries.make(detail: detail, now: now, formatting: f) }, kind: kind, last: false, old: old, now: now)
                Rectangle().fill(palette.line).frame(height: 1).padding(.vertical, 12)
                LimitDetailView(detail: detail, old: old, now: now, formatting: f, thresholds: t)
            } else {
                note(old ? Self.resetSince(raw, now: now, formatting: f) : kind == .session ? "Not started. It opens when you next use it." : "Not started. It starts when you next use it.")
            }
        }
    }

    /// An old reading with no window left: whether a new one has started isn't known.
    private static func resetSince(_ raw: Reading, now: Date, formatting: Formatting) -> String {
        "\(UsageCopy.asOfLine(raw.time, now: now, formatting: formatting)). Not read since."
    }

    private func chartBlock(_ series: TideSeries, kind: LimitKind, last: Bool, old: Bool, now: Date) -> some View {
        let f = model.formatting
        let window = kind == .week ? (last ? "last week" : "this week") : kind == .session ? "5-hour window" : "\(Self.word(kind)) limit"
        let labels = TideLabels.make(series, name: org.name, window: window, now: now, formatting: f, thresholds: model.settings.thresholds)
        let working = model.waterData(for: org).working && model.settings.bubblesWhileWorking
        return VStack(alignment: .leading, spacing: 0) {
            TideChartView(series: series, labels: labels,
                          resetLabel: UsageCopy.tideResetLabel(kind: kind, reset: series.reset, past: last, now: now, formatting: f),
                          riseKey: "\(org.id)|\(kind)|\(last)", working: working && !last, old: old)
                .padding(.top, 8)
            TideLegend(series: series).padding(.top, 8)
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).font(Theme.font(14)).foregroundStyle(palette.dim).padding(.top, 8)
    }
}

// MARK: Pace

/// "1.8× faster than even", the week gone and the use as two bars, and what to do about it.
private struct PaceCardView: View {
    @ObservedObject var model: AppModel
    let org: Org
    let reading: Reading
    @Environment(\.skyPalette) private var palette

    var body: some View {
        let now = model.now
        let card = PaceCard.make(reading: reading, forecast: model.forecast(for: org), now: now, formatting: model.formatting,
                                 thresholds: model.settings.thresholds)
        UsageCard {
            Text("Pace").skyEyebrow()
            if let card {
                HStack(alignment: .center, spacing: 14) {
                    big(card)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(card.words).font(Theme.font(15, .bold)).foregroundStyle(palette.fg)
                        Text(card.detail).font(Theme.font(13.5)).foregroundStyle(palette.dim)
                    }
                }
                .padding(.top, 4).padding(.bottom, 8)
                VStack(spacing: 6) {
                    bar("Week gone", card.weekGone, fill: weekGone)
                    bar("Used", card.used, fill: LinearGradient(colors: [palette.water.bottom, palette.water.top], startPoint: .leading, endPoint: .trailing))
                }
                .padding(.bottom, 10)
                usageText(card.ease, bold: palette.fg, plain: palette.dim).font(Theme.font(13.5)).lineSpacing(1.5)
                    .fixedSize(horizontal: false, vertical: true)
                if let warning = card.warning {
                    Text(warning).font(Theme.font(13.5)).lineSpacing(1.5)
                        .foregroundStyle(card.warningIsAlert ? UsageInk.alertText(palette) : palette.dim)
                        .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
                }
            } else {
                Text("Pace shows once the week has started.").font(Theme.font(13.5)).foregroundStyle(palette.dim).padding(.top, 6)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var weekGone: LinearGradient {
        LinearGradient(colors: [UsageInk.hx(0x98C8FF), UsageInk.hx(0xC9E5FF)], startPoint: .leading, endPoint: .trailing)
    }

    @ViewBuilder private func big(_ card: PaceCard) -> some View {
        if let number = card.big {
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(number).font(.system(size: 48, weight: .ultraLight).monospacedDigit()).tracking(-1.4).foregroundStyle(palette.fg)
                Text("×").font(.system(size: 26, weight: .light)).foregroundStyle(palette.dim)
            }
            .fixedSize()
        }
    }

    private func bar(_ label: String, _ share: Double, fill: LinearGradient) -> some View {
        HStack(spacing: 8) {
            Text(label).font(Theme.font(13)).foregroundStyle(palette.dim).frame(width: 74, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.line)
                    Capsule().fill(fill).frame(width: max(geo.size.width * CGFloat(min(max(share, 0), 1)), share > 0 ? 6 : 0))
                }
            }
            .frame(height: 12)
            Text("\(Int((share * 100).rounded()))%").font(Theme.font(13, .bold).monospacedDigit()).foregroundStyle(palette.fg)
                .frame(width: 40, alignment: .trailing)
        }
    }
}

// MARK: Busiest hours

/// What the hours that took the most of the week were: the sentence, the day's own sky with a bar per clock hour, and the top three.
private struct BusiestCardView: View {
    @ObservedObject var model: AppModel
    let reading: Reading
    @Environment(\.skyPalette) private var palette

    var body: some View {
        let hours = model.derived("busiest|\(reading.org)") { HourlyUse.measuredBusiest(reading: reading, history: model.history, now: model.now, count: 24 * 7) }
        let card = BusiestCard.make(hours: hours, formatting: model.formatting)
        UsageCard {
            Text("Busiest hours").skyEyebrow()
            usageText(card.sentence, bold: palette.fg, plain: palette.dim)
                .font(Theme.font(14)).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4).padding(.bottom, 10)
            HourStrip(byHour: card.byClockHour, summary: card.voiceOver)
            VStack(spacing: 4) {
                ForEach(Array(card.rows.enumerated()), id: \.offset) { i, row in
                    HStack(spacing: 8) {
                        Text("\(i + 1)").font(Theme.font(11, .bold)).foregroundStyle(palette.dim)
                            .frame(width: 18, height: 18)
                            .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(palette.line))
                        Text(row.range).font(Theme.font(13.5)).foregroundStyle(palette.fg)
                        Spacer(minLength: 6)
                        Text(row.used).font(Theme.font(13.5, .bold).monospacedDigit()).foregroundStyle(palette.fg)
                    }
                }
            }
            .padding(.top, 10)
        }
    }
}

/// The 24-hour sky with a bar per clock hour on it (the same strip as Trends' When you work, fixed colours: it is the day's own
/// sky, whatever the window's), and its ticks.
private struct HourStrip: View {
    let byHour: [Double]
    let summary: String
    @Environment(\.skyPalette) private var palette

    private static let stops: [(Double, UInt32)] = [
        (0, 0x0C1330), (4.6, 0x18214B), (5.4, 0xF2C3C3), (7.6, 0xFFE8CF), (8.4, 0x98C8FF), (16.6, 0xC9E5FF),
        (17.4, 0x9C4C7C), (19.6, 0xEE8A5C), (20.4, 0x18214B), (24, 0x0C1330),
    ]
    private static let height: CGFloat = 86

    private var gradient: Gradient {
        Gradient(stops: Self.stops.map { h, c in .init(color: UsageInk.hx(c), location: h / 24) })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            GeometryReader { geo in strip(width: geo.size.width) }.frame(height: Self.height)
            GeometryReader { geo in ticks(width: geo.size.width) }.frame(height: 16)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(summary)
    }

    private func strip(width: CGFloat) -> some View {
        let bw = width / 24
        let top = max(byHour.max() ?? 0, 0.1)
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        return ZStack(alignment: .topLeading) {
            shape.fill(LinearGradient(gradient: gradient, startPoint: .leading, endPoint: .trailing))
            ZStack(alignment: .topLeading) {
                ForEach(0..<min(byHour.count, 24), id: \.self) { hr in
                    if byHour[hr] > 0 {
                        let h = 5 + CGFloat(byHour[hr] / top) * (Self.height - 26)
                        RoundedRectangle(cornerRadius: 2.5)
                            .fill(Color.white.opacity(0.9))
                            .overlay(RoundedRectangle(cornerRadius: 2.5).strokeBorder(UsageInk.hx(0x0A143C, 0.25), lineWidth: 1))
                            .frame(width: bw - 3, height: h)
                            .offset(x: CGFloat(hr) * bw + 1.5, y: Self.height - h)
                    }
                }
            }
            .frame(width: width, height: Self.height, alignment: .topLeading)
            .tideRise(on: summary)
            .clipShape(shape)
        }
        .frame(width: width, height: Self.height)
    }

    private func ticks(width: CGFloat) -> some View {
        let bw = width / 24
        let marks: [(Int, String)] = [(0, "12 AM"), (6, "6 AM"), (12, "noon"), (18, "6 PM"), (24, "12 AM")]
        return ZStack(alignment: .topLeading) {
            ForEach(Array(marks.enumerated()), id: \.offset) { _, m in
                AnchoredLabel(x: CGFloat(m.0) * bw, y: 8, edge: m.0 == 0 ? .leading : (m.0 == 24 ? .trailing : .center)) {
                    Text(m.1).font(Theme.font(12)).foregroundStyle(palette.faint)
                }
            }
        }
    }
}

/// Two cards side by side, equal width and height; stacked when the pane is under 700 pt (652 inside its padding).
struct UsageTwoUp: Layout {
    var gap: CGFloat = 12
    var stackBelow: CGFloat = 652

    private func side(_ width: CGFloat) -> Bool { width >= stackBelow }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 780
        if side(w) {
            let cell = (w - gap) / 2
            let h = subviews.map { $0.sizeThatFits(ProposedViewSize(width: cell, height: nil)).height }.max() ?? 0
            return CGSize(width: w, height: h)
        }
        let hs = subviews.map { $0.sizeThatFits(ProposedViewSize(width: w, height: nil)).height }
        return CGSize(width: w, height: hs.reduce(0, +) + gap * CGFloat(max(hs.count - 1, 0)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        if side(bounds.width) {
            let cell = (bounds.width - gap) / 2
            let h = bounds.height
            for (i, sub) in subviews.enumerated() {
                sub.place(at: CGPoint(x: bounds.minX + CGFloat(i) * (cell + gap), y: bounds.minY), anchor: .topLeading,
                          proposal: ProposedViewSize(width: cell, height: h))
            }
        } else {
            var y = bounds.minY
            for sub in subviews {
                let h = sub.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil)).height
                sub.place(at: CGPoint(x: bounds.minX, y: y), anchor: .topLeading, proposal: ProposedViewSize(width: bounds.width, height: h))
                y += h + gap
            }
        }
    }
}

/// `SkyCard(below: true)` that fills the height it is given (two cards side by side stay the same height).
private struct UsageCard<Content: View>: View {
    @ViewBuilder var content: Content
    @Environment(\.skyPalette) private var palette

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        VStack(alignment: .leading, spacing: 0) { content }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(shape.fill(palette.card))
            .overlay(shape.strokeBorder(palette.cardLine, lineWidth: 1))
    }
}
