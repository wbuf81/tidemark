import AppKit
import SwiftUI
import TidemarkCore

/// Month on its own, from the demo calendar at Wed 21 Oct 2026.
enum MonthShots {
    @MainActor private static func shot(_ state: String, _ about: String, _ make: @escaping @MainActor () -> AnyView) -> Shot {
        Shot(screen: "window", state: state, about: about, byLook: false) { dark in PaneShot.draw(make(), dark: dark) }
    }

    @MainActor static func shots(_ stage: RenderStage) -> [Shot] {
        [
            shot("month", "Month: October 2026, today outlined") {
                let model = MonthPaneModel(store: DemoCalendar.store(), settings: PaneShot.settings(stage), now: { DemoCalendar.now })
                return AnyView(MonthPane(model: model, onOpenWeek: { _ in }))
            },
        ]
    }
}
