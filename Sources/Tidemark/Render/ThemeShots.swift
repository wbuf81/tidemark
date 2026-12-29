import AppKit
import SwiftUI
import TidemarkCore

/// Every theme in both card layouts, on every surface that draws a card and in every state, a sheet each.
enum ThemeShots: ShotProvider {
    static var section: (title: String, about: String) {
        ("Themes", "One sheet per theme, card layout and group of screens (`theme-<theme>-<layout>-…`): `states` is the widget in every state a plan can be in; `sizes` is the widget from its narrowest to its widest, beside short and tall Docks, and each pace mark; `places` is the strip, the notch at rest and open, messages, the plan-limits-off cards, a Usage card and the details card. Scenes are always dark; their stills show one moment of the motion.")
    }

    @MainActor static func shots(_ stage: RenderStage) -> [Shot] {
        WidgetTheme.allCases.flatMap { theme in
            CardLayout.allCases.flatMap { layout in
                groups.map { name, view in
                    Shot(screen: "theme", state: "\(theme.rawValue)-\(layout.rawValue)-\(name)", about: "\(theme.label), \(layout.label): \(name)", byLook: false) { dark in
                        let make = Maker(stage: stage, theme: theme, layout: layout)
                        return Renderer.picture(view(make).padding(16).background(Palette.page).environment(\.waterRenderMotion, ReadmeShots.choppyPeak), dark: dark)
                    }
                }
            }
        }
    }

    @MainActor struct Maker {
        let stage: RenderStage
        let theme: WidgetTheme
        let layout: CardLayout

        func set(_ m: AppModel) -> AppModel { m.settings.widgetTheme = theme; m.settings.cardLayout = layout; return m }
        /// `twice` reads the same round again: advice must win two in a row.
        func mock(_ plans: [MockPlan], mood: CodeMood? = .idle, readAge: TimeInterval = 0, failing: [Org: RefreshProblem] = [:],
                  claudeCode: Org? = nil) -> AppModel {
            set(stage.mock(plans, mood: mood, readAge: readAge, failing: failing, claudeCode: claudeCode ?? plans.first?.org))
        }
        func bar(_ label: String, _ model: AppModel) -> some View { bar(label, 248, model) }
        func bar(_ label: String, _ width: CGFloat, _ model: AppModel) -> some View {
            Tile(label: label) { WidgetView(model: model, actions: .none, width: width).fixedSize() }
        }
    }

    private struct Tile<Content: View>: View {
        let label: String
        @ViewBuilder let content: Content
        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text(label).font(.system(size: 9)).foregroundStyle(Palette.fg)
                content
            }
        }
    }

    private static let groups: [(String, @MainActor (Maker) -> AnyView)] = [("states", states), ("sizes", sizes), ("places", places)]

    @MainActor private static func states(_ m: Maker) -> AnyView {
        AnyView(HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                m.bar("Over pace, Claude Code working on it", m.mock([.harborPace, .personalPace], mood: .tool))
                m.bar("On track, the plan in use is right", m.mock([.personalPace, .harborPace], mood: .thinking))
                m.bar("5 hours nearly full", m.mock([.personalBusy, .harbor], mood: .tool))
                m.bar("One plan out", m.mock([.harborOut, .personal]))
                m.bar("Nearly out", m.mock([.nearlyOut, .personal], mood: .tool))
            }
            VStack(alignment: .leading, spacing: 10) {
                m.bar("Old readings", m.mock([.personal, .harbor], readAge: 50 * 60))
                m.bar("Couldn’t read one plan", m.mock([.personal, .harbor], failing: [DemoData.harbor: .refused]))
                m.bar("Week not started", m.mock([.personal, .fresh]))
                m.bar("Out, old reading", m.mock([.harborOut, .personal], readAge: 50 * 60))
                m.bar("Long names", m.mock([.harborPace.named("Northern Harbor Maritime Research"), .personalPace.named("港湾研究所 潮汐表プロジェクト")]))
            }
        })
    }

    @MainActor private static func sizes(_ m: Maker) -> AnyView {
        func docked(_ height: CGFloat, _ scale: CGFloat) -> AppModel {
            let model = m.mock([.harborPace, .personalPace], mood: .tool)
            model.widgetHeight = height; model.widgetScale = scale
            return model
        }
        func mark(_ mark: PaceMark) -> AppModel {
            let model = m.mock([.harborPace, .personalPace])
            model.settings.paceMark = mark
            return model
        }
        return AnyView(HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                m.bar("116 wide", 116, m.mock([.harborPace, .personalPace], mood: .tool))
                m.bar("160 wide", 160, m.mock([.harborPace, .personalPace], mood: .tool))
                m.bar("208 wide", 208, m.mock([.harborPace, .personalPace], mood: .tool))
                m.bar("One plan, 320 wide", 320, m.mock([.personalPace], mood: .tool))
                m.bar("Three plans", 376, m.mock([.harborPace, .personalPace, .lighthouse], mood: .tool))
                m.bar("560 wide", 560, m.mock([.harborPace, .personalPace], mood: .tool))
            }
            VStack(alignment: .leading, spacing: 10) {
                m.bar("Short Dock: 60 pt of room", docked(60, 1))
                m.bar("Shorter: 44 pt of room", docked(44, 1))
                m.bar("Large Dock and text", docked(123, 1.5))
                m.bar("Pace mark: dotted line", mark(.line))
                m.bar("Pace mark: ghost tide", mark(.ghost))
                m.bar("Pace mark: off", mark(.off))
            }
        })
    }

    @MainActor private static func places(_ m: Maker) -> AnyView {
        func strip(_ label: String, _ width: CGFloat, _ model: AppModel) -> some View { model.vertical = true; return m.bar(label, width, model) }
        func limitsOff(_ mood: CodeMood = .tool) -> AppModel {
            let model = m.set(m.stage.mock([], mood: mood, week: m.stage.mockWeek()))
            model.settings.planLimits = false
            return model
        }
        func signedOut() -> AppModel { let model = m.set(m.stage.signedOut()); model.settings.planLimits = true; return model }
        let two = m.mock([.harborPace, .personalPace], mood: .tool)
        return AnyView(HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    strip("Strip, wide", 112, m.mock([.harborPace, .personalPace], mood: .tool))
                    strip("Strip, narrow", 64, m.mock([.harborPace, .personalPace], mood: .tool))
                    strip("Strip, out", 64, m.mock([.harborOut, .personal]))
                }
                m.bar("Signed out", signedOut())
                HStack(alignment: .top, spacing: 12) {
                    strip("Signed out, strip", 112, signedOut())
                    strip("Narrow", 64, signedOut())
                }
                m.bar("Plan limits off", 280, limitsOff())
                m.bar("Plan limits off, needs you", 280, limitsOff(.permission))
            }
            VStack(alignment: .leading, spacing: 10) {
                Tile(label: "Notch at rest") { NotchTile(model: two, open: false).frame(height: 70, alignment: .top).clipped() }
                Tile(label: "Notch open") { NotchTile(model: two, open: true).frame(height: 140, alignment: .top).clipped() }
                Tile(label: "Notch open, plan limits off") { NotchTile(model: limitsOff(), open: true).frame(height: 140, alignment: .top).clipped() }
                Tile(label: "Usage, twice the size") {
                    HStack(spacing: 12) { ForEach(two.orgs) { org in
                        WaterCardView(data: two.waterData(for: org), choices: two.waterChoices, width: 120, fit: WaterLayout.fit(room: 82, compact: false),
                                      compact: false, k: 2, windowRuns: true).frame(width: 240, height: 164)
                    } }
                }
            }
            Tile(label: "Details card") { ReadmeDetailsCard(model: two, orgID: two.orgs[0].id) }
        })
    }
}

extension MockPlan {
    /// 96%, running out this evening; its week resets Sat noon.
    static let nearlyOut = MockPlan(org: DemoData.harbor, week: 96, weekReset: harborPace.weekReset, pace: 0.6, session: 41, sessionReset: harborPace.sessionReset)
}
