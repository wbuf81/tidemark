import SwiftUI
import TidemarkCore

/// What the widget shows with plan limits off: Claude Code's status as a card, and the week as a card whose days are
/// small columns of water. Both on the water card's face (always the dark one on the notch).
struct LimitsOffCardsView: View {
    @ObservedObject var model: AppModel
    var actions: AppActions
    let k: CGFloat
    /// The face is the dark one whatever the theme (the notch).
    var darkFace = false
    /// Stacked top to bottom (the strip) at `width`, or side by side at their own widths (the bar, the notch).
    var stackedWidth: CGFloat? = nil
    /// The cards' height in points at text size 1; nil fills the room it is given.
    var height: CGFloat? = nil
    /// The window is on screen (see `MotionGate`): the sky's gentle motion stops when it is not.
    var windowRuns = true
    @Environment(\.renderSkyBand) private var renderBand

    var body: some View {
        let mood = model.codeMood ?? .idle
        let gap = CGFloat(WaterLayout.gap) * k
        let theme = model.settings.widgetTheme
        let band = theme.isScene ? nil : model.skyBand(render: renderBand)
        let moves = model.settings.idleMotion && windowRuns
        let status = StatusCardView(mood: mood, k: k, darkFace: darkFace, sky: band, theme: theme, moves: moves)
        let week = model.showsWeekCard ? model.week : nil
        if let width = stackedWidth {
            VStack(spacing: gap) {
                status.frame(width: width * k, height: (height ?? CGFloat(LimitsOffCards.height)) * k)
                if let week {
                    WeekCardView(week: week, now: model.now, k: k, darkFace: darkFace, compact: width < WaterLayout.compactBelow,
                                 sky: band, theme: theme, moves: moves, open: { actions.openWindow(.week, nil) })
                        .frame(width: width * k, height: (height ?? CGFloat(LimitsOffCards.height)) * k)
                }
            }
        } else {
            HStack(spacing: gap) {
                status.frame(width: CGFloat(LimitsOffCards.statusWidth) * k)
                if let week {
                    WeekCardView(week: week, now: model.now, k: k, darkFace: darkFace, compact: false,
                                 sky: band, theme: theme, moves: moves, open: { actions.openWindow(.week, nil) })
                        .frame(width: CGFloat(LimitsOffCards.weekWidth) * k)
                }
            }
        }
    }
}

extension AppModel {
    /// The week card shows while there is a week to show and Show the week is on.
    var showsWeekCard: Bool { week != nil && settings.showWeekBand }
}

/// Claude Code's status: its glyph, its word and "Claude Code".
struct StatusCardView: View {
    let mood: CodeMood
    let k: CGFloat
    var darkFace = false
    /// The sky behind the card (nil: the plain face), and whether it moves gently.
    var sky: SkyBand? = nil
    var theme = WidgetTheme.water
    var moves = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = WaterPalette.card(sky: sky, scheme: scheme, dark: darkFace, theme: theme)
        let attention = mood == .permission
        let ink = attention ? (darkFace || theme.isScene || scheme == .dark ? Color(.sRGB, red: 0.49, green: 0.71, blue: 0.98) : Color(.sRGB, red: 0.11, green: 0.31, blue: 0.85)) : p.fg
        ZStack {
            if theme.isScene { MessageFace(theme: theme, k: k, moves: moves) } else { WaterFace(k: k, dark: darkFace, sky: sky) }
            if let sky { SkyLayerView(band: sky, plan: "status", k: k, moves: moves) }
            VStack(spacing: 4 * k) {
                StatusGlyph(mood, size: 22 * k, ink: ink)
                Text(mood.word).font(.system(size: 12.5 * k, weight: .semibold)).foregroundStyle(ink).lineLimit(1).minimumScaleFactor(0.8)
                Text("Claude Code").font(.system(size: 10 * k)).foregroundStyle(attention ? ink : p.dim).lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 5 * k)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Claude Code: \(mood.word)")
    }
}

/// The week: its hours big, the busiest project and its hours small on the right, and each day of the week as a small
/// column of water along the bottom, today's crest brighter and the days to come a faint dash. The numbers go dim
/// (never the whole card, which would fail contrast) when the calendar hasn't written lately or the week is over.
struct WeekCardView: View {
    let week: WeekSummary
    let now: Date
    let k: CGFloat
    var darkFace = false
    /// The strip's narrow card: no project on the right, thinner columns.
    var compact = false
    /// The sky behind the card (nil: the plain face), and whether it moves gently.
    var sky: SkyBand? = nil
    var theme = WidgetTheme.water
    var moves = false
    let open: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = WaterPalette.card(sky: sky, scheme: scheme, dark: darkFace, theme: theme)
        let calendar = Calendar.current
        let old = week.isStale(now: now) || week.isPast(now: now, calendar: calendar)
        let columns = week.columns(now: now, calendar: calendar)
        let hours = WeekSummary.shortHours(week.week.seconds)
        let unit = String(hours.suffix(1))
        ZStack(alignment: .topLeading) {
            if theme.isScene { MessageFace(theme: theme, k: k, moves: moves) } else { WaterFace(k: k, dark: darkFace, sky: sky) }
            if let sky { SkyLayerView(band: sky, plan: "week", k: k, moves: moves) }
            Canvas { ctx, size in draw(&ctx, size: size, columns: columns, p: p) }
                .clipShape(RoundedRectangle(cornerRadius: 16 * k, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 4 * k) {
                    Text("Week").font(.system(size: 11 * k, weight: .medium)).foregroundStyle(p.dim)
                    if !week.problems.isEmpty { Text("!").font(.system(size: 11 * k, weight: .bold)).foregroundStyle(Palette.amberInk) }
                }
                .frame(height: 14 * k)
                Spacer().frame(height: 2 * k)
                HStack(alignment: .bottom, spacing: 4 * k) {
                    (Text(String(hours.dropLast())).font(.system(size: 24 * k, weight: .thin))
                        + Text(unit).font(.system(size: 11 * k)).foregroundColor(p.dim))
                        .foregroundColor(old ? p.dim : p.fg).monospacedDigit().lineLimit(1).frame(height: 24 * k, alignment: .bottom)
                    if !compact {
                        Spacer(minLength: 2 * k)
                        if let top = week.week.projects.first {
                            VStack(alignment: .trailing, spacing: 0) {
                                Text(top.name).foregroundStyle(p.dim).lineLimit(1).truncationMode(.tail)
                                Text(WeekSummary.shortHours(top.seconds)).fontWeight(.medium).foregroundStyle(old ? p.dim : p.fg)
                            }
                            .font(.system(size: 10 * k)).padding(.bottom, 1 * k)
                        } else {
                            Text("No sessions yet").font(.system(size: 10 * k)).foregroundStyle(p.dim).padding(.bottom, 1 * k)
                        }
                    }
                }
            }
            .monospacedDigit()
            .padding(.top, 7 * k).padding(.leading, 11 * k).padding(.trailing, 9 * k)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .orgButton(week.sentence, open: open)
    }

    /// The columns: 9 pt wide at a 13 pt pitch from 12 pt in (thinner when the card is narrow), at most 26 pt tall,
    /// standing 4 pt off the bottom.
    private func draw(_ ctx: inout GraphicsContext, size: CGSize, columns: [WeekSummary.DayColumn], p: WaterPalette) {
        let width = size.width / k
        let pitch = min(13, (width - 24) / 7)
        let colWidth = pitch * 9 / 13
        let floor = size.height / k - 4
        let top = floor - 26
        let gradient = Gradient(stops: [.init(color: p.top, location: 0), .init(color: p.mid, location: 0.42), .init(color: p.bottom, location: 1)])
        var c = ctx
        c.scaleBy(x: k, y: k)
        for (i, column) in columns.enumerated() {
            let x = 12 + CGFloat(i) * pitch
            if column.hasWater {
                let h = max(26 * column.level, 2)
                let rect = CGRect(x: x, y: floor - h, width: colWidth, height: h)
                c.fill(Path(roundedRect: rect, cornerRadius: 2), with: .linearGradient(gradient, startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: 0, y: floor)))
                var crest = c
                crest.clip(to: Path(roundedRect: rect, cornerRadius: 2))
                crest.fill(Path(CGRect(x: x, y: floor - h, width: colWidth, height: 1.2)), with: .color(p.crest.opacity(column.isToday ? 0.95 : 0.6)))
            } else {
                c.fill(Path(roundedRect: CGRect(x: x, y: floor - 1.5, width: colWidth, height: 1.5), cornerRadius: 0.75),
                       with: .color(p.fg.opacity(0.25)))
            }
        }
    }
}
