import AppKit
import SwiftUI
import TidemarkCore

/// Month on its own, from the demo calendar at Wed 21 Oct 2026: under the day sky (light) and the night sky (dark), under
/// dawn and sunset, with the sky off, a month that is over, a month that hasn't begun, and a narrow pane.
enum MonthShots {
    /// Tall enough for the band and all six rows of days.
    static let size = NSSize(width: PaneShot.skySize.width, height: 1160)

    @MainActor private static func model(_ stage: RenderStage, months: Int = 0, skyOff: Bool = false) -> MonthPaneModel {
        let settings = PaneShot.settings(stage)
        if skyOff { settings.skyFollowsTime = false }
        let model = MonthPaneModel(store: DemoCalendar.store(), settings: settings, now: { DemoCalendar.now })
        for _ in 0..<max(months, 0) { model.next() }
        for _ in 0..<max(-months, 0) { model.previous() }
        return model
    }

    @MainActor private static func shot(_ state: String, _ about: String, size: NSSize = MonthShots.size,
                                        sky: @escaping (Bool) -> RenderSky, _ make: @escaping @MainActor () -> MonthPaneModel) -> Shot {
        Shot(screen: "window", state: state, about: about, byLook: false) { dark in
            PaneShot.draw(MonthPane(model: make(), onOpenWeek: { _ in }), dark: dark, size: size, sky: sky(dark))
        }
    }

    @MainActor static func shots(_ stage: RenderStage) -> [Shot] {
        [
            shot("month", "Month: October 2026 under the day sky (light) and the night sky (dark): the month's total and four facts, its tide, every day a pool, today outlined",
                 sky: RenderSky.byLook) { model(stage) },
            shot("month-sky-dawn-sunset", "Month under dawn (light) and sunset (dark)",
                 sky: { .band($0 ? .sunset : .dawn) }) { model(stage) },
            shot("month-sky-off", "Month with the sky switched off: the plain light or dark of the system",
                 sky: { _ in .off }) { model(stage, skyOff: true) },
            shot("month-past", "Month: September 2026, complete (no dotted line ahead, every day counted)",
                 sky: RenderSky.byLook) { model(stage, months: -1) },
            shot("month-empty", "Month: December 2026, nothing yet (no facts, no tide, dashed days)",
                 sky: RenderSky.byLook) { model(stage, months: 2) },
            shot("month-narrow", "Month in a 590 pt pane (the window's smallest): facts two by two, buttons under the title",
                 size: NSSize(width: 590, height: 1300), sky: RenderSky.byLook) { model(stage) },
        ]
    }
}
