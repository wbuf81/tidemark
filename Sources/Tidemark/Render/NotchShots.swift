import AppKit
import SwiftUI
import TidemarkCore

/// The notch, at rest and open.
enum NotchShots: ShotProvider {
    static var section: (title: String, about: String) {
        ("The notch", "One fake screen corner with a menu bar, the notch (always black) in the window `NotchPlacement` gives it, at rest or open (as when the pointer rests on it). At rest: a tiny glass of water per plan (at the Water shows level, in the water colours of the time of day) and its big number's %. Open: the bar's water cards on black (the dark face in both themes), 10 points of padding, 8 between cards.")
    }

    @MainActor static func shots(_ stage: RenderStage) -> [Shot] {
        let two: RenderMake = { stage.mock([.personal, .harbor], mood: .thinking) }
        let fullSession: RenderMake = {
            var busy = MockPlan.personalBusy
            busy.session = 100
            return stage.mock([busy, .harbor], mood: .tool)
        }
        let states: [(String, String, Bool, RenderMake)] = [
            ("rest", "At rest, two plans: each plan's tiny glass of water (the week) and its 5-hour % (214 points)", false, two),
            ("open", "Open (the pointer resting on it): the widget's water cards on black", true, two),
            ("rest-advice", "At rest with switch advice: no advice drawn any more, the same as the normal rest", false, { stage.mock([.personalBusy, .harbor], mood: .tool) }),
            ("open-advice", "Open with switch advice: no band any more, the same cards as the normal open", true,
             { stage.mock([.personalBusy, .harbor], mood: .tool) }),
            ("rest-advice-red", "At rest with advice while Claude Code's 5-hour window is full: no glow or arrow any more, the same as the normal rest (Personal's 5-hour 100%)", false, fullSession),
            ("rest-narrow", "At rest, narrowed to 150 points: the same glass and % per plan", false,
             { let m = two(); m.settings.notchWidth = 150; return m }),
            ("rest-bars", "At rest, widened to 260 points: the same glass and % per plan, more room round them", false,
             { let m = two(); m.settings.notchWidth = 260; return m }),
            ("rest-widest", "At rest, widest (the 373 asked for is held to the two-plan maximum of 268 points)", false,
             { let m = two(); m.settings.notchWidth = 373; return m }),
            ("open-m", "Open, with Opens to set to M", true, { let m = two(); m.settings.notchOpensTo = .m; return m }),
            ("rest-limits-off", "At rest with plan limits off: Claude Code's status glyph alone", false,
             { let m = stage.mock([], mood: .tool, week: stage.mockWeek()); m.settings.planLimits = false; return m }),
            ("open-limits-off", "Open with plan limits off: Claude Code's status card and the week card on black", true,
             { let m = stage.mock([], mood: .tool, week: stage.mockWeek()); m.settings.planLimits = false; return m }),
            ("rest-rim", "At rest with the status rim on, in the most urgent colour", false,
             { let m = two(); m.settings.notchRim = true; return m }),
            ("rest-three-plans", "At rest, three plans: three glasses", false, { stage.mock([.personal, .harbor, .lighthouse], mood: .tool) }),
            ("open-three-plans", "Open, three plans: three water cards", true, { stage.mock([.personal, .harbor, .lighthouse], mood: .tool) }),
            ("rest-out", "At rest, one plan out: its glass is full and its number reads Out", false, { stage.mock([.personal, .harborOut], mood: .permission) }),
            ("rest-unread-plan", "At rest, Harbor Labs couldn't be read: its hollow grey shape, no glass or number", false, {
                stage.mock([.personal, .harbor], mood: .idle, failing: [DemoData.harbor: .refused])
            }),
            ("rest-stale", "At rest, every reading old: dim glasses and dim numbers", false,
             { stage.mock([.personal, .harbor], mood: .idle, readAge: 50 * 60) }),
            ("rest-signed-out", "At rest, signed out: \"Sign in\" in white with a shape", false, { let m = stage.signedOut(); m.settings.planLimits = true; return m }),
            ("open-signed-out", "Open, signed out", true, { let m = stage.signedOut(); m.settings.planLimits = true; return m }),
            ("rest-loading", "At rest, before the first reading: \"Loading…\"", false, { let m = stage.model(); m.settings.planLimits = true; return m }),
            ("rest-offline", "At rest, nothing could be read: \"Offline\"", false, { let m = stage.cantRead(.offline); m.settings.planLimits = true; return m }),
            ("open-offline", "Open, offline: the same word, the message's own words", true, { let m = stage.cantRead(.offline); m.settings.planLimits = true; return m }),
            ("rest-blocked", "At rest, blocked by a bot check: \"Blocked\"", false, { let m = stage.cantRead(.blocked); m.settings.planLimits = true; return m }),
            ("bottom-right-rest", "At rest in the bottom-right corner (Place: Bottom right)", false,
             { let m = two(); m.settings.notchPlace = .bottomRight; return m }),
            ("bottom-right-open", "Open in the bottom-right corner", true,
             { let m = two(); m.settings.notchPlace = .bottomRight; return m }),
        ]
        return WidgetTab.notchShapes.flatMap { look, title in
            states.map { state, about, open, make in
                Shot(screen: "notch", state: "\(look.rawValue)-\(state)", about: "\(title): \(about)") { dark in
                    let model = make()
                    model.settings.notchLook = look
                    return Renderer.picture(NotchTile(model: model, open: open).background(ShowcaseWallpaper()), dark: dark)
                }
            }
        }
    }
}

/// One fake screen corner: a menu bar, and the notch in the window `NotchPlacement` gives it,
/// sized the way `NotchController` sizes it from the settings (at text size 1). At least 590
/// points wide; wider when an open notch needs it.
struct NotchTile: View {
    @ObservedObject var model: AppModel
    let open: Bool
    private let menuBar = 28.0
    private let state = NotchState()
    private let width: Double
    private let height: Double

    init(model: AppModel, open: Bool) {
        self.model = model
        self.open = open
        let settings = model.settings
        let orgs = model.orgs.count
        let restWidth = NotchSizing.clampRest(settings.notchWidth, orgs: orgs)
        width = !open ? restWidth
            : model.limitsOff ? NotchSizing.openWidth(limitsOff: true, weekCard: model.showsWeekCard, restWidth: restWidth)
            : NotchSizing.openWidth(orgs: orgs, size: settings.notchOpensTo, restWidth: restWidth)
        height = open ? NotchSizing.openHeight : NotchSizing.restHeight
        state.open = open
        state.look = settings.notchLook
        state.place = settings.notchPlace
        state.glassSize = CGSize(width: width, height: height)
        state.trailingInset = settings.notchLook == .island ? NotchPlacement.shadowMargin : 0
        state.edgeInset = state.trailingInset
    }

    var body: some View {
        let tileWidth = max(590, width + 80)
        let screen = CGRect(x: 0, y: 0, width: tileWidth, height: 210)
        let visible = CGRect(x: 0, y: 0, width: tileWidth, height: 210 - menuBar)
        let window = NotchPlacement.frames(size: CGSize(width: width, height: height), place: model.settings.notchPlace,
                                           look: model.settings.notchLook, screen: screen, visible: visible).window
        ZStack(alignment: .topLeading) {
            Rectangle().fill(Color.black.opacity(0.35)).frame(height: menuBar)
            NotchView(model: model, actions: .none, state: state)
                .frame(width: window.width, height: window.height)
                .offset(x: window.minX, y: screen.height - window.maxY)
        }
        // Pinned to the corner: the menu bar along the top, the notch where its frames put it.
        .frame(width: tileWidth, height: 210, alignment: .topLeading)
        .clipped()
    }
}
