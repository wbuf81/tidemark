import AppKit
import SwiftUI
import TidemarkCore

/// Names & tags on its own, from the demo calendar at Wed 21 Oct 2026. The light picture is the day sky and the dark one the
/// night sky; `-sky-dawn-sunset` is dawn and sunset, `-sky-off` the plain light and dark.
enum NamesShots {
    /// The pane at the round 24 width, tall enough to show all of it.
    static let tall = NSSize(width: 830, height: 1000)

    private enum Look { case byLook, dawnSunset, off }

    @MainActor private static func shot(_ state: String, _ about: String, look: Look = .byLook, size: NSSize = NamesShots.tall,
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

    @MainActor private static func names(_ kind: NameKind) -> NamesPaneModel {
        let model = NamesPaneModel(store: DemoCalendar.store(), now: { DemoCalendar.now })
        model.kind = kind
        return model
    }

    @MainActor static func shots(_ stage: RenderStage) -> [Shot] {
        [
            shot("names-sessions", "Names & tags, Sessions") {
                AnyView(NamesPane(model: names(.sessions)))
            },
            shot("names-projects", "Names & tags, Projects, with a hidden project") {
                AnyView(NamesPane(model: names(.projects)))
            },
            shot("names-folders", "Names & tags, Cowork folders") {
                AnyView(NamesPane(model: names(.folders)))
            },
            shot("names-rule", "Names & tags with a starts-with rule being added") {
                let model = names(.sessions)
                model.addingRule = true
                model.rulePrefix = "Email Brief Daily"
                return AnyView(NamesPane(model: model))
            },
            shot("names-error", "A name that couldn’t be saved, in red under its row") {
                let model = names(.sessions)
                if let row = model.rows.dropFirst().first {
                    model.showError(PanesCopy.saveError(NameBookError.unreadable("the file isn’t valid JSON")), row: row)
                }
                model.showRuleError(PanesCopy.saveError(NameBookError.unreadable("the file isn’t valid JSON")))
                return AnyView(NamesPane(model: model))
            },
            shot("names-sky-dawn-sunset", "Names & tags, Projects, under dawn (light) and sunset (dark)", look: .dawnSunset) {
                AnyView(NamesPane(model: names(.projects)))
            },
            shot("names-sky-off", "Names & tags, Projects, with the sky switched off: the plain light and dark", look: .off) {
                AnyView(NamesPane(model: names(.projects)))
            },
            shot("names-narrow", "Names & tags in the smallest window: a 590 pt pane", size: NSSize(width: 590, height: 1500)) {
                AnyView(NamesPane(model: names(.projects)))
            },
        ]
    }
}
