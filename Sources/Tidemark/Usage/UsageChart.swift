import SwiftUI
import TidemarkCore

/// The tide chart of a limit's window (the mockup's `w24chart`): the used share as water rising from the reset, a dashed even-pace
/// diagonal, the forecast dotted from now to where it fills (or to the reset), the locked stretch hatched red, a line for now, the
/// day lines, and the use of each hour in a thin strip under it. The labels are Core's.
struct TideChartView: View {
    let series: TideSeries
    let labels: TideLabels
    /// The label of the foot's last mark ("resets Sun 9 AM").
    let resetLabel: String
    /// The water rises again when this changes.
    var riseKey = ""
    /// Claude Code is working on this plan: bubbles in the water.
    var working = false
    /// The reading is old: the water goes faint.
    var old = false
    @Environment(\.skyPalette) private var palette

    static let height: CGFloat = 236
    static let top: CGFloat = 18
    static let stripHeight: CGFloat = 26

    private struct Frame {
        let width: CGFloat
        func x(_ share: Double) -> CGFloat { CGFloat(share) * width }
        /// `used` is 0...1.
        func y(_ used: Double) -> CGFloat { TideChartView.top + CGFloat(1 - min(max(used, 0), 1)) * (TideChartView.height - TideChartView.top - 2) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            GeometryReader { geo in
                chart(Frame(width: max(geo.size.width, 1)))
            }
            .frame(height: Self.height)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(labels.voiceOver)
            if !series.hours.isEmpty {
                GeometryReader { geo in strip(Frame(width: max(geo.size.width, 1))) }
                    .frame(height: Self.stripHeight)
                    .padding(.top, 2)
                    .accessibilityHidden(true)
            }
            GeometryReader { geo in foot(Frame(width: max(geo.size.width, 1))) }
                .frame(height: 20)
                .padding(.top, 6)
                .accessibilityHidden(true)
        }
    }

    // MARK: The chart

    private func chart(_ f: Frame) -> some View {
        let h = Self.height
        let now = series.now
        return ZStack(alignment: .topLeading) {
            behind(f)
            water(f)
            ahead(f)
            pills(f)
            if let now, series.forecastEnd == nil, series.lockedFrom == nil, f.width - f.x(now.x) > 110 {
                Text("Not known yet").font(Theme.font(12)).foregroundStyle(palette.faint)
                    .position(x: (f.x(now.x) + f.width) / 2, y: f.y(0.5))
            }
        }
        .frame(width: f.width, height: h, alignment: .topLeading)
    }

    /// Grid, day lines, the locked hatch and the even-pace diagonal: under the water.
    private func behind(_ f: Frame) -> some View {
        Canvas { ctx, size in
            for used in [0.5, 1.0] {
                var line = Path()
                line.move(to: CGPoint(x: 0, y: f.y(used))); line.addLine(to: CGPoint(x: size.width, y: f.y(used)))
                ctx.stroke(line, with: .color(palette.fg.opacity(0.12)), style: StrokeStyle(lineWidth: 1, dash: [3, 5]))
            }
            for mark in series.marks where mark.x > 0.001 {
                var line = Path()
                line.move(to: CGPoint(x: f.x(mark.x), y: Self.top)); line.addLine(to: CGPoint(x: f.x(mark.x), y: size.height))
                ctx.stroke(line, with: .color(palette.line), lineWidth: 1)
            }
            if let from = series.lockedFrom {
                let rect = Path(CGRect(x: f.x(from), y: Self.top, width: max(size.width - f.x(from), 0), height: size.height - Self.top))
                TideHatch.fill(&ctx, region: rect, spacing: 7, stripe: 1.6, stripeColor: UsageInk.fullRed.opacity(0.45),
                               base: UsageInk.fullRed.opacity(0.10))
            }
            if let even = series.evenPace {
                var line = Path()
                line.move(to: CGPoint(x: f.x(even.from.x), y: f.y(even.from.y))); line.addLine(to: CGPoint(x: f.x(even.to.x), y: f.y(even.to.y)))
                ctx.stroke(line, with: .color(palette.fg.opacity(0.5)), style: StrokeStyle(lineWidth: 1.4, dash: [7, 6]))
            }
        }
        .allowsHitTesting(false)
    }

    /// What's used, as water: the crest, and bubbles while Claude Code works on the plan.
    @ViewBuilder private func water(_ f: Frame) -> some View {
        let points = unitPoints(f)
        if points.count >= 2 {
            let top = points.map(\.y).min() ?? 0
            ZStack {
                WaterFilled(shape: SmoothWaterShape(points: points), top: top)
                TideCrest(shape: SmoothWaterShape(points: points, closed: false), glint: true)
                if working, !old, let now = series.now {
                    Bubbles(count: 8, seed: 24, surface: f.y(now.y))
                }
            }
            .frame(width: f.width, height: Self.height)
            .opacity(old ? 0.55 : 1)
            .tideRise(on: riseKey)
            .accessibilityHidden(true)
        }
    }

    private func unitPoints(_ f: Frame) -> [CGPoint] {
        var out: [CGPoint] = []
        for p in series.used {
            let point = CGPoint(x: f.x(p.x) / f.width, y: f.y(p.y) / Self.height)
            if let last = out.last, point.x <= last.x + 0.0005 { out[out.count - 1] = point } else { out.append(point) }
        }
        return out
    }

    /// The forecast, the now line and the dots.
    private func ahead(_ f: Frame) -> some View {
        Canvas { ctx, size in
            guard let now = series.now else { return }
            let at = CGPoint(x: f.x(now.x), y: f.y(now.y))
            if let end = series.forecastEnd {
                var line = Path()
                line.move(to: at); line.addLine(to: CGPoint(x: f.x(end.x), y: f.y(end.y)))
                ctx.stroke(line, with: .color(palette.fg), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [3, 5]))
            }
            var nowLine = Path()
            nowLine.move(to: CGPoint(x: at.x, y: Self.top - 4)); nowLine.addLine(to: CGPoint(x: at.x, y: size.height))
            ctx.stroke(nowLine, with: .color(palette.now), lineWidth: 1.5)
            func dot(_ c: CGPoint, r: CGFloat, fill: Color, edge: Color) {
                let rect = CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)
                ctx.fill(Path(ellipseIn: rect), with: .color(fill)); ctx.stroke(Path(ellipseIn: rect), with: .color(edge), lineWidth: 2)
            }
            dot(at, r: 4.5, fill: palette.button, edge: palette.isDark ? palette.fg : .white)
            if series.lockedFrom != nil, let end = series.forecastEnd {
                dot(CGPoint(x: f.x(end.x), y: f.y(end.y)), r: 5, fill: UsageInk.fullRed, edge: .white)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: Labels on the chart

    private func pills(_ f: Frame) -> some View {
        ZStack(alignment: .topLeading) {
            if let now = series.now, let text = labels.now {
                let size = TrendsChart.size(text, style: .high)
                let y = f.y(now.y) - 34
                SkyPill(text: text, style: .high)
                    .position(x: min(max(f.x(now.x) - 8 - size.width / 2, size.width / 2), f.width - size.width / 2), y: max(y, 0) + size.height / 2)
            }
            if let end = series.forecastEnd, let text = labels.end {
                if labels.endIsFull { fullPill(text, at: end, f) } else { spare(text, at: end, f) }
            }
            if series.evenPace != nil, let now = series.now { evenPill(f, nowX: now.x) }
            if let from = series.lockedFrom, let hours = labels.lockedHours {
                let w = f.width - f.x(from)
                VStack(spacing: 1) {
                    Text("Locked"); Text(hours)
                }
                .font(Theme.font(12, .bold)).tracking(0.24).multilineTextAlignment(.center)
                .foregroundStyle(UsageInk.alertText(palette))
                .frame(width: max(w, 0))
                .position(x: f.x(from) + w / 2, y: from < 0.75 ? f.y(0.14) : f.y(0.55) + 16)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func fullPill(_ text: String, at end: ChartPoint, _ f: Frame) -> some View {
        let size = TrendsChart.size(text, style: .normal)
        return Text(text).font(Theme.font(13, .semibold)).foregroundStyle(Color.white).lineLimit(1).fixedSize()
            .padding(.horizontal, 9).padding(.vertical, 5)
            .background(Capsule().fill(UsageInk.fullRed).shadow(color: .black.opacity(0.22), radius: 5, y: 3))
            .position(x: min(max(f.x(end.x) - 10 - size.width / 2, size.width / 2), f.width - size.width / 2), y: f.y(end.y) + 22 + size.height / 2)
    }

    /// "~20% spare" where a forecast that lasts ends at the reset: above its end, at the right.
    private func spare(_ text: String, at end: ChartPoint, _ f: Frame) -> some View {
        let size = TrendsChart.size(text, style: .normal)
        return SkyPill(text: text, style: .normal)
            .position(x: f.width - 6 - size.width / 2, y: min(max(f.y(end.y) - 22, size.height / 2), Self.height - size.height / 2))
    }

    private func evenPill(_ f: Frame, nowX: Double) -> some View {
        let text = "even pace"
        let size = TrendsChart.size(text, style: .usual)
        // Over the dry stretch to the right of now when there is room, else over the water at the left.
        let share = nowX < 0.55 ? 0.70 : 0.30
        return SkyPill(text: text, style: .usual)
            .position(x: f.x(share), y: f.y(share - 0.04) + 6 + size.height / 2)
    }

    // MARK: Under the chart

    /// What each hour used, as short bars the width of an hour.
    private func strip(_ f: Frame) -> some View {
        let top = max(series.hours.map(\.used).max() ?? 0, 0.1)
        return Canvas { ctx, size in
            for bar in series.hours {
                let h = 2 + CGFloat(bar.used / top) * 20
                let rect = CGRect(x: f.x(bar.x), y: size.height - h, width: max(f.x(bar.width) - 0.6, 2), height: h)
                ctx.fill(Path(roundedRect: rect, cornerRadius: 1), with: .color(palette.dim.opacity(0.7)))
            }
            var base = Path()
            base.move(to: CGPoint(x: 0, y: size.height - 0.5)); base.addLine(to: CGPoint(x: size.width, y: size.height - 0.5))
            ctx.stroke(base, with: .color(palette.line), lineWidth: 1)
        }
    }

    /// The days (or hours) along the foot, today bold in the now colour, and the reset at the right.
    private func foot(_ f: Frame) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(series.marks.enumerated()), id: \.offset) { i, mark in
                if f.x(mark.x) < f.width - 110 || i == 0 {
                    AnchoredLabel(x: f.x(mark.x), y: 9, edge: i == 0 ? .leading : .center) {
                        Text(mark.label).font(Theme.font(12.5, mark.isToday ? .bold : .regular))
                            .foregroundStyle(mark.isToday ? palette.now : palette.dim)
                    }
                }
            }
            AnchoredLabel(x: f.width, y: 9, edge: .trailing) {
                Text(resetLabel).font(Theme.font(12.5, .bold)).foregroundStyle(palette.fg)
            }
        }
    }
}

/// The chart's keys, only for what the chart draws.
struct TideLegend: View {
    let series: TideSeries
    @Environment(\.skyPalette) private var palette

    var body: some View {
        WrapLayout(spacing: 14, lineSpacing: 4) {
            key("Used") { RoundedRectangle(cornerRadius: 2).fill(LinearGradient(gradient: palette.waterGradient, startPoint: .top, endPoint: .bottom)).frame(width: 10, height: 10) }
            if series.forecastEnd != nil {
                key("If the pace holds") { dashes(palette.fg, dash: [3, 4], width: 2) }
            }
            if series.evenPace != nil {
                key("Even pace") { dashes(palette.dim, dash: [5, 4], width: 1.6) }
            }
            if series.lockedFrom != nil {
                key("Locked until the reset") { LockedSwatch(size: 10) }
            }
            if !series.hours.isEmpty {
                key("Used each hour") { RoundedRectangle(cornerRadius: 1).fill(palette.dim).frame(width: 4, height: 10) }
            }
        }
        .font(Theme.font(12.5)).foregroundStyle(palette.dim)
    }

    private func key<S: View>(_ text: String, @ViewBuilder _ swatch: () -> S) -> some View {
        HStack(spacing: 5) { swatch(); Text(text).fixedSize() }
    }

    private func dashes(_ color: Color, dash: [CGFloat], width: CGFloat) -> some View {
        Canvas { ctx, size in
            var line = Path()
            line.move(to: CGPoint(x: 0, y: size.height / 2)); line.addLine(to: CGPoint(x: size.width, y: size.height / 2))
            ctx.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: width, dash: dash))
        }
        .frame(width: 14, height: 3)
    }
}

/// The locked mark: a small square in the red hatch, as the chart's locked stretch.
struct LockedSwatch: View {
    var size: CGFloat = 12

    var body: some View {
        Canvas { ctx, canvas in
            let rect = Path(roundedRect: CGRect(origin: .zero, size: canvas), cornerRadius: 2)
            TideHatch.fill(&ctx, region: rect, spacing: 3.4, stripe: 1.3, stripeColor: UsageInk.fullRed.opacity(0.7), base: UsageInk.fullRed.opacity(0.16))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
