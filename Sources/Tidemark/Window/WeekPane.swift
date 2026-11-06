import SwiftUI
import TidemarkCore

/// A header button as the mockups draw it: 12.5 pt, a 1 pt line, and a blue fill when primary.
struct TidemarkWeekButtonStyle: ButtonStyle {
    var primary = false
    @Environment(\.isEnabled) private var enabled
    @Environment(\.colorScheme) private var scheme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(12.5, .medium))
            .foregroundStyle(primary ? (scheme == .dark ? Color(red: 0.043, green: 0.086, blue: 0.141) : .white) : Palette.fg)
            .padding(.horizontal, 11)
            .frame(minHeight: 26)
            .background(RoundedRectangle(cornerRadius: 6).fill(primary ? Palette.blue : Palette.tile))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(primary ? Palette.blue : Palette.line, lineWidth: 1))
            .opacity(enabled ? (configuration.isPressed ? 0.7 : 1) : 0.45)
    }
}

/// Everything under the band: the partial-week note, then the day headings and the grid, or the empty line.
struct WeekBelow: View {
    let week: WeekModel
    let now: Date
    let calendar: Calendar
    var twentyFourHour = Formatting.prefers24Hour()
    @Environment(\.skyPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if week.isPartial {
                Text(WindowCopy.partialWeek)
                    .font(Theme.font(12.5)).foregroundStyle(palette.dim)
            }
            if week.items.isEmpty {
                Text(WindowCopy.emptyWeek).font(Theme.font(13)).foregroundStyle(palette.dim)
            } else {
                WeekGrid(week: week, now: now, calendar: calendar, twentyFourHour: twentyFourHour)
            }
        }
        .padding(EdgeInsets(top: 14, leading: 24, bottom: 24, trailing: 24))
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}

/// What a week's usual week is, worked out once per shown week (it reads seven weeks from the store).
@MainActor
final class UsualWeekCache: ObservableObject {
    private var key: [Double] = []
    private var value: UsualWeek?

    func usual(for week: WeekModel, store: CalendarStoring, weekStart: WeekStart, now: Date) -> UsualWeek? {
        // The week's own total changing says the store changed (a refresh, another demo): read the weeks before it again.
        let k = [week.start.timeIntervalSinceReferenceDate, week.total, Double(store.revision)]
        if key == k { return value }
        value = store.usualWeek(before: week.start, weekStart: weekStart, now: now)
        key = k
        return value
    }
}

/// The Week section, or, until the user has chosen what Tidemark reads, the line that sends them to Settings → Week.
struct WeekGate: View {
    @ObservedObject var settings: Settings
    @ObservedObject var calendar: CalendarViewModel
    @ObservedObject var copy: CopyState
    var onReport: () -> Void
    var onCopy: () -> Void
    var onChooseSources: () -> Void
    var scrolls = true
    var twentyFourHour = Formatting.prefers24Hour()

    var body: some View {
        if settings.sourcesChosen {
            WeekPane(calendar: calendar, copy: copy, onReport: onReport, onCopy: onCopy, scrolls: scrolls, twentyFourHour: twentyFourHour)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text(WindowCopy.sourcesNotChosen).font(Theme.font(13)).foregroundStyle(Palette.fg)
                Button(WindowCopy.sourcesNotChosenButton, action: onChooseSources).buttonStyle(TidemarkWeekButtonStyle(primary: true))
            }
            .padding(.horizontal, 18)
            .padding(.top, 20)
            .frame(maxWidth: .infinity, maxHeight: scrolls ? .infinity : nil, alignment: .topLeading)
        }
    }
}

/// The Week section: the band of sky (range, buttons, big hours, notes, tanks), then the days below it.
struct WeekPane: View {
    @ObservedObject var calendar: CalendarViewModel
    @ObservedObject var copy: CopyState
    var onReport: () -> Void
    var onCopy: () -> Void
    var scrolls = true
    var twentyFourHour = Formatting.prefers24Hour()
    @StateObject private var usualCache = UsualWeekCache()

    private var cal: Calendar { .current }

    var body: some View {
        let week = calendar.week
        let now = calendar.now()
        let usual = usualCache.usual(for: week, store: calendar.store, weekStart: calendar.settings.weekStart, now: now)
        let content = VStack(alignment: .leading, spacing: 0) {
            SkyBandHeader(name: "week") {
                WeekBandContent(week: week, now: now, calendar: cal, usual: usual) { buttons }
            }
            WeekBelow(week: week, now: now, calendar: cal, twentyFourHour: twentyFourHour)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .onAppear { calendar.reloadIfNeeded() }
        if scrolls {
            ScrollView { content }
        } else {
            content
        }
    }

    private var buttons: some View {
        Group {
            Button("‹ \(WindowCopy.dayMonth(calendar.previousWeekStart, calendar: cal))") { calendar.previousWeek() }
                .accessibilityLabel("Previous week, from \(WindowCopy.dayMonth(calendar.previousWeekStart, calendar: cal))")
                .buttonStyle(.sky)
            if !calendar.isThisWeek {
                Button("\(WindowCopy.dayMonth(calendar.nextWeekStart, calendar: cal)) ›") { calendar.nextWeek() }
                    .accessibilityLabel("Next week, from \(WindowCopy.dayMonth(calendar.nextWeekStart, calendar: cal))")
                    .buttonStyle(.sky)
            }
            // On this week it does nothing, and stays as the mockup draws it.
            Button("Today") { calendar.today() }
                .buttonStyle(.sky)
            Button("Report") { onReport() }
                .buttonStyle(.sky)
            Button(copy.copied ? "Copied" : "Copy summary") { onCopy() }
                .buttonStyle(.skyPrimary)
        }
    }
}
