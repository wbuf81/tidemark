import SwiftUI
import TidemarkCore

/// One trend row opened: its colour and name on the sky, its total, its own tide of the weeks, then the weeks newest first,
/// each opening that week.
struct TrendDetail: View {
    let row: TrendRow
    let trends: TrendModel
    let now: Date
    let onBack: () -> Void
    let onOpenWeek: (Date) -> Void
    @Environment(\.skyPalette) private var palette
    private let cal = Calendar.current

    /// The row on its own: a model with just this row, so the chart and its notes are the pane's, for one layer.
    private var insights: TrendInsights {
        let single = TrendModel(weeks: trends.weeks, rows: [row], lastIsPartial: trends.lastIsPartial, totals: row.seconds, byHour: [])
        return TrendInsights(model: single, now: now, calendar: cal)
    }

    private var color: Color { Palette.c[min(max(row.colorIndex, 0), Palette.c.count - 1)] }

    var body: some View {
        let insights = insights
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SkyBandHeader(name: "trend-\(row.name)") {
                    VStack(alignment: .leading, spacing: 0) {
                        titleRow
                        bigRow(insights).padding(.top, 8)
                        TrendsChart(insights: insights, showQuiet: false, showUsual: false, trigger: row.name)
                            .padding(.top, 16).padding(.bottom, -16)
                    }
                }
                VStack(alignment: .leading, spacing: 0) {
                    WeekLabels(insights: insights)
                    weeksCard(insights).padding(.top, 14)
                }
                .padding(EdgeInsets(top: 14, leading: 24, bottom: 24, trailing: 24))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var titleRow: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 5).fill(color).frame(width: 16, height: 16)
                .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Color.white.opacity(0.55), lineWidth: 1))
            Text(row.name)
                .font(.system(size: 24, weight: .bold)).tracking(-0.24)
                .foregroundStyle(palette.fg).lineLimit(2).truncationMode(.tail)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 12)
            Button { onBack() } label: { Text("‹ Trends") }
                .buttonStyle(.sky)
                .accessibilityLabel("Back to Trends")
        }
    }

    private func bigRow(_ insights: TrendInsights) -> some View {
        HStack(alignment: .center, spacing: 18) {
            BigHours(seconds: row.total)
            VStack(alignment: .leading, spacing: 2) {
                Text(insights.overWords).font(Theme.font(15, .semibold)).foregroundStyle(palette.fg)
                Text(insights.detailSentence(row)).font(Theme.font(14)).foregroundStyle(palette.dim).lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: 430, alignment: .leading)
            Spacer(minLength: 0)
        }
        .padding(.trailing, 50)
    }

    private func isPartial(_ i: Int) -> Bool { trends.lastIsPartial && i == trends.weeks.count - 1 }

    private func weeksCard(_ insights: TrendInsights) -> some View {
        let top = max(row.seconds.max() ?? 0, 1)
        return SkyCard(below: true) {
            Text("Weeks").skyEyebrow()
            ForEach(Array(trends.weeks.enumerated().reversed()), id: \.offset) { i, start in
                let seconds = row.seconds.indices.contains(i) ? row.seconds[i] : 0
                Button { onOpenWeek(start) } label: {
                    HStack(spacing: 12) {
                        Text(isPartial(i) ? "This week so far" : "Week of " + TrendInsights.format(start, "d MMM", cal))
                            .font(Theme.font(14, isPartial(i) ? .semibold : .regular)).foregroundStyle(palette.fg)
                            .frame(width: 150, alignment: .leading)
                        WeekBar(fraction: seconds / top, color: color)
                        Text(HoursText.short(seconds)).font(Theme.font(14, .semibold)).foregroundStyle(palette.fg)
                            .frame(width: 64, alignment: .trailing)
                        Text("›").font(.system(size: 18)).foregroundStyle(palette.faint).frame(width: 14)
                    }
                    .padding(.vertical, 8).padding(.horizontal, 2)
                    .overlay(alignment: .bottom) { palette.line.frame(height: 1) }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(PanesCopy.detailWeekVoiceOver(start: start, seconds: seconds, isPartial: isPartial(i), calendar: cal))
            }
        }
    }
}

/// A thin bar of water to scale.
private struct WeekBar: View {
    let fraction: Double
    let color: Color
    @Environment(\.skyPalette) private var palette

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(palette.line)
                Capsule()
                    .fill(LinearGradient(colors: [color.opacity(0.95), color.opacity(0.72)], startPoint: .top, endPoint: .bottom))
                    .frame(width: max(geo.size.width * CGFloat(min(max(fraction, 0), 1)), fraction > 0 ? 4 : 0))
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}
