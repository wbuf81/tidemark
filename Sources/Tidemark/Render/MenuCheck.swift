import AppKit
import SwiftUI
import TidemarkCore

/// `Tidemark --check-menus [themes]`: opens the real right-click menu, the one AppKit would show, on every surface in every theme, and
/// clicks everything in it. The widgets sit in windows off the screen, on throwaway settings, so a running copy isn't touched.
/// Says what went wrong, one line each, and how much was clicked.
@MainActor
enum MenuCheck {
    private static var problems: [String] = []
    private static var clicked = 0

    static func run(_ themes: [WidgetTheme]) -> Bool {
        let stage = RenderStage()
        defer { stage.cleanUp() }
        for theme in themes {
            for layout in CardLayout.allCases {
                for off in [false, true] {
                    check(stage, "bar", theme, layout, off: off) { AnyView(WidgetView(model: $0, actions: $1)) }
                    check(stage, "strip", theme, layout, off: off, vertical: true) { AnyView(WidgetView(model: $0, actions: $1)) }
                    for open in [false, true] {
                        check(stage, open ? "notch open" : "notch at rest", theme, layout, off: off, notch: true) { model, actions in
                            let state = NotchState()
                            state.open = open
                            state.glassSize = open ? CGSize(width: 340, height: 110) : CGSize(width: 214, height: 34)
                            return AnyView(NotchView(model: model, actions: actions, state: state).frame(width: 400, height: 160))
                        }
                    }
                }
            }
        }
        problems.forEach { print("problem: \($0)") }
        print("Clicked \(clicked) menu items; \(problems.count) problems")
        return problems.isEmpty
    }

    private static func check(_ stage: RenderStage, _ place: String, _ theme: WidgetTheme, _ layout: CardLayout, off: Bool,
                              vertical: Bool = false, notch: Bool = false, view: (AppModel, AppActions) -> AnyView) {
        let model = stage.mock([.personal, .harbor], mood: .tool, week: stage.mockWeek())
        let settings = model.settings
        settings.widgetTheme = theme
        settings.cardLayout = layout
        settings.planLimits = !off
        model.vertical = vertical
        let name = "\(place), \(theme.label), \(layout.label)\(off ? ", plan limits off" : "")"

        if model.limitsOff != off { problems.append("\(name): the model says plan limits off is \(model.limitsOff)") }

        var asked: [String] = []
        var actions = AppActions.none
        actions.refresh = { asked.append("Refresh now") }
        actions.hideForAnHour = { asked.append("Hide for 1 hour") }
        actions.openWindow = { section, _ in asked.append(section == .week ? "Open week calendar" : "window") }
        actions.openSettings = { _ in asked.append("Settings…") }
        actions.signIn = { asked.append("Sign in…") }
        actions.quit = { asked.append("Quit Tidemark") }

        let host = NSHostingView(rootView: view(model, actions))
        let size = host.fittingSize
        let window = FloatingPanel(shadow: false)
        window.setFrame(NSRect(x: -20000, y: -20000, width: max(size.width, 60), height: max(size.height, 30)), display: false)
        window.contentView = host
        window.orderFrontRegardless()
        defer { window.orderOut(nil) }
        settle()

        /// The menu as it is now: each title, its check mark and its submenu's.
        func menu() -> NSMenu? {
            // The notch's glass is in its window's corner; everything else fills its window.
            let at = notch ? NSPoint(x: host.bounds.maxX - 60, y: host.bounds.maxY - 17) : NSPoint(x: host.bounds.midX - 20, y: host.bounds.midY)
            guard let event = NSEvent.mouseEvent(with: .rightMouseDown, location: at, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                 windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) else { return nil }
            let menu = (host.hitTest(at) ?? host).menu(for: event) ?? host.menu(for: event)
            menu.map(fill)
            return menu
        }
        func expected() -> [WidgetMenuModel.Entry] {
            WidgetMenu.entries(signedIn: model.signedIn, calendar: model.week != nil, settings: settings,
                               surface: notch ? .notch(limitsOff: off) : vertical ? .strip(limitsOff: off) : .bar(limitsOff: off))
        }
        func matches(_ menu: NSMenu, _ entries: [WidgetMenuModel.Entry], _ path: String) {
            let shown = menu.items.map { $0.isSeparatorItem ? "-" : "\($0.state == .on ? "✓" : "")\($0.title)" }
            let wanted = entries.map { entry in entry.title.map { (entry.checked ? "✓" : "") + $0 } ?? "-" }
            if shown != wanted { problems.append("\(name)\(path): shows \(shown), expected \(wanted)") }
            for (item, entry) in zip(menu.items, entries) where !entry.children.isEmpty {
                if let sub = item.submenu { matches(sub, entry.children, "\(path) → \(entry.title ?? "")") }
                else { problems.append("\(name)\(path): \(entry.title ?? "") has no submenu") }
            }
        }
        /// Clicks the item at `path`, then compares the menu opened again with the settings behind it.
        func click(_ path: [String]) {
            guard var list = menu() else { problems.append("\(name): no menu"); return }
            for step in path.dropLast() { guard let sub = list.items.first(where: { $0.title == step })?.submenu else { return }; list = sub }
            guard let i = list.items.firstIndex(where: { $0.title == path.last }) else { problems.append("\(name): \(path) isn't there"); return }
            list.performActionForItem(at: i)
            clicked += 1
            settle()
        }

        guard let first = menu() else { problems.append("\(name): no menu opens"); return }
        matches(first, expected(), "")
        for title in expected().filter({ $0.children.isEmpty }).compactMap(\.title) {
            asked = []
            let weekBefore = settings.showWeekBand
            click([title])
            if title == "Show the week" {
                if settings.showWeekBand == weekBefore { problems.append("\(name): Show the week changes nothing") }
            } else if asked != [title] { problems.append("\(name): \(title) asked for \(asked)") }
            if let again = menu() { matches(again, expected(), " after \(title)") }
        }
        // Every choice of every submenu, ending on the one it started with.
        for parent in expected() where !parent.children.isEmpty {
            guard let title = parent.title, let start = parent.children.first(where: \.checked)?.title else { problems.append("\(name): nothing checked in \(parent.title ?? "")"); continue }
            for choice in parent.children.compactMap(\.title).filter({ $0 != start }) + [start] {
                // Water shows is called Level shows on a scene: the title is the current one.
                click([title, choice])
                let now = expected().first { $0.title == title }
                if now?.children.first(where: \.checked)?.title != choice { problems.append("\(name): \(title) → \(choice) didn't take") }
                if let again = menu() { matches(again, expected(), " after \(choice)") }
            }
        }
        if settings.widgetTheme != theme || settings.cardLayout != layout { problems.append("\(name): ended on another look") }
    }

    private static func settle() { RunLoop.main.run(until: Date().addingTimeInterval(0.01)) }

    /// SwiftUI fills a menu as it opens.
    private static func fill(_ menu: NSMenu) {
        menu.delegate?.menuNeedsUpdate?(menu)
        menu.update()
        menu.items.compactMap(\.submenu).forEach(fill)
    }
}
