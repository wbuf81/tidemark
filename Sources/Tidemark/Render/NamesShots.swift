import AppKit
import SwiftUI
import TidemarkCore

/// Names & tags on its own, from the demo calendar at Wed 21 Oct 2026.
enum NamesShots {
    @MainActor private static func shot(_ state: String, _ about: String, _ make: @escaping @MainActor () -> AnyView) -> Shot {
        Shot(screen: "window", state: state, about: about, byLook: false) { dark in PaneShot.draw(make(), dark: dark) }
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
        ]
    }
}
