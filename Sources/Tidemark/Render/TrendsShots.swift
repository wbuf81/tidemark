import AppKit
import SwiftUI
import TidemarkCore

/// Trends and one project's chart on their own, from the demo calendar at Wed 21 Oct 2026. The light picture is the day sky and the
/// dark one the night sky; `-sky-dawn-sunset` is dawn and sunset, `-sky-off` the plain light and dark.
enum TrendsShots {
    /// The pane at the round 22 width, tall enough to show all of it.
    static let tall = NSSize(width: 830, height: 1200)

    private enum Look { case byLook, dawnSunset, off }

    @MainActor private static func shot(_ state: String, _ about: String, look: Look = .byLook, size: NSSize = TrendsShots.tall,
                                        _ make: @escaping @MainActor () -> AnyView) -> Shot {
        Shot(screen: "window", state: state, about: about, byLook: false) { dark in
            let sky: RenderSky
            switch look {
            case .byLook: sky = .byLook(dark: dark)
            case .dawnSunset: sky = .band(dark ? .sunset : .dawn)
            case .off: sky = .off
            }
            return PaneShot.draw(make(), dark: dark, size: size, sky: sky)
        }
    }

    @MainActor private static func trends(_ stage: RenderStage, count: Int = 8, grouping: TrendGrouping = .project, open: String? = nil) -> TrendsPaneModel {
        let model = TrendsPaneModel(store: DemoCalendar.store(), settings: PaneShot.settings(stage), now: { DemoCalendar.now })
        model.count = count
        model.grouping = grouping
        model.open = open
        return model
    }

    /// Only the last two weeks have time (the second is this one, still going): too little for a usual week.
    @MainActor private static func fewWeeks(_ stage: RenderStage) -> TrendsPaneModel {
        let full = trends(stage)
        let t = full.trends
        let keep = t.weeks.count - 2
        func cut(_ values: [TimeInterval]) -> [TimeInterval] { values.enumerated().map { $0.offset >= keep ? $0.element : 0 } }
        let cutRows = t.rows.map { r -> TrendRow in
            let seconds = cut(r.seconds)
            return TrendRow(name: r.name, seconds: seconds, total: seconds.reduce(0, +))
        }.filter { $0.total > 0 }.sorted { $0.total > $1.total }
        let rows = cutRows.enumerated().map { i, r -> TrendRow in
            var row = r
            row.colorIndex = min(i, 6)
            return row
        }
        let few = TrendModel(weeks: t.weeks, rows: rows, lastIsPartial: t.lastIsPartial, totals: cut(t.totals), byHour: t.byHour)
        return TrendsPaneModel(fixed: few, store: DemoCalendar.store(), settings: PaneShot.settings(stage), now: { DemoCalendar.now })
    }

    @MainActor static func shots(_ stage: RenderStage) -> [Shot] {
        [
            shot("trends-8", "Trends over 8 weeks under the day sky (night in dark), one layer of water per project") {
                AnyView(TrendsPane(model: trends(stage), onOpenWeek: { _ in }))
            },
            shot("trends-quarter", "Trends over a quarter") {
                AnyView(TrendsPane(model: trends(stage, count: 13), onOpenWeek: { _ in }))
            },
            shot("trends-by-tag", "Trends by tag") {
                AnyView(TrendsPane(model: trends(stage, grouping: .tag), onOpenWeek: { _ in }))
            },
            shot("trends-detail", "One project's tide and weeks") {
                AnyView(TrendsPane(model: trends(stage, open: "tide-tables"), onOpenWeek: { _ in }))
            },
            shot("trends-sky-dawn-sunset", "Trends under dawn (light) and sunset (dark)", look: .dawnSunset) {
                AnyView(TrendsPane(model: trends(stage), onOpenWeek: { _ in }))
            },
            shot("trends-sky-off", "Trends with the sky switched off: the plain light and dark", look: .off) {
                AnyView(TrendsPane(model: trends(stage), onOpenWeek: { _ in }))
            },
            shot("trends-few-weeks", "Trends with only two weeks of time: no usual week, no rising or steady", look: .dawnSunset) {
                AnyView(TrendsPane(model: fewWeeks(stage), onOpenWeek: { _ in }))
            },
            shot("trends-narrow", "Trends in the smallest window: a 590 pt pane", size: NSSize(width: 590, height: 1500)) {
                AnyView(TrendsPane(model: trends(stage, count: 13), onOpenWeek: { _ in }))
            },
        ]
    }
}
