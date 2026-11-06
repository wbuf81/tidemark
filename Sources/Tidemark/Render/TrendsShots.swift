import AppKit
import SwiftUI
import TidemarkCore

/// Trends and one project's chart on their own, from the demo calendar at Wed 21 Oct 2026.
enum TrendsShots {
    @MainActor private static func shot(_ state: String, _ about: String, _ make: @escaping @MainActor () -> AnyView) -> Shot {
        Shot(screen: "window", state: state, about: about, byLook: false) { dark in PaneShot.draw(make(), dark: dark) }
    }

    @MainActor private static func trends(_ stage: RenderStage, count: Int = 8, grouping: TrendGrouping = .project, open: String? = nil) -> TrendsPaneModel {
        let model = TrendsPaneModel(store: DemoCalendar.store(), settings: PaneShot.settings(stage), now: { DemoCalendar.now })
        model.count = count
        model.grouping = grouping
        model.open = open
        return model
    }

    @MainActor static func shots(_ stage: RenderStage) -> [Shot] {
        [
            shot("trends-8", "Trends over 8 weeks, one row per project") {
                AnyView(TrendsPane(model: trends(stage), onOpenWeek: { _ in }))
            },
            shot("trends-quarter", "Trends over a quarter") {
                AnyView(TrendsPane(model: trends(stage, count: 13), onOpenWeek: { _ in }))
            },
            shot("trends-by-tag", "Trends by tag") {
                AnyView(TrendsPane(model: trends(stage, grouping: .tag), onOpenWeek: { _ in }))
            },
            shot("trends-detail", "One project's chart and weeks") {
                AnyView(TrendsPane(model: trends(stage, count: 13, open: "tide-tables"), onOpenWeek: { _ in }))
            },
        ]
    }
}
