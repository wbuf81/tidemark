import Foundation

/// The widget's and the notch's right-click menu as plain data: what it lists, which check marks are on and
/// what each choice asks for. The app builds the menu from this each time it is drawn, from the settings and the
/// model as they are then, so no mark can outlive the choice behind it.
public enum WidgetMenuModel {
    /// What a menu item asks the app to do.
    public enum Command: Equatable, Sendable {
        case refresh, hideForAnHour, openWeekCalendar, openSettings, signIn, quit
        case setShowWeek(Bool)
        case setBigNumber(WidgetLimit)
        case setWaterShows(WidgetLimit)
        case setPaceMark(PaceMark)
        case setTheme(WidgetTheme)
        case setCardLayout(CardLayout)
    }

    /// One entry: an item, a divider when `title` is nil, or a submenu when it has `children`.
    public struct Entry: Equatable, Sendable {
        public var title: String?
        public var command: Command?
        public var checked = false
        public var children: [Entry] = []

        /// Drawn with a check mark when on, even outside a submenu.
        public var isToggle: Bool { if case .setShowWeek = command { true } else { false } }

        public static let divider = Entry(title: nil)
    }

    /// Where the menu opens: each surface lists only what changes what it draws.
    public enum Surface: Equatable, Sendable {
        /// The horizontal widget: plan cards (Theme, Card, Big number, Water shows, Pace mark), or with plan limits off Claude Code's
        /// status card and the week card.
        case bar(limitsOff: Bool)
        /// The side strip: the same as the bar.
        case strip(limitsOff: Bool)
        /// The notch: the same cards as the bar, on black.
        case notch(limitsOff: Bool)

        var limitsOff: Bool {
            switch self {
            case .bar(let off), .strip(let off), .notch(let off): off
            }
        }
    }

    /// The entries in order. Open week calendar needs a week to open (`calendar`). Show the week appears only where
    /// a week card is drawn: with plan limits off. Theme is everywhere, since every card is drawn in it.
    /// Card is the plan cards'; week first is always about the week, so Big number and Water shows go with it. Big number and Water shows are the water cards'
    /// (the bar, the strip and the notch with plan limits on). Sign in… shows only while signed out.
    /// Each choice shows its check mark from the setting it sets.
    public static func entries(signedIn: Bool, calendar: Bool, showWeek: Bool,
                               surface: Surface = .bar(limitsOff: false),
                               bigNumber: WidgetLimit = .fiveHours, waterShows: WidgetLimit = .week,
                               paceMark: PaceMark = .edges,
                               theme: WidgetTheme = .water, layout: CardLayout = .classic) -> [Entry] {
        var items = [Entry(title: "Refresh now", command: .refresh), Entry(title: "Hide for 1 hour", command: .hideForAnHour)]
        if calendar { items.append(Entry(title: "Open week calendar", command: .openWeekCalendar)) }
        items.append(Entry(title: "Theme", children: WidgetTheme.allCases.map { choice in
            Entry(title: choice.label, command: .setTheme(choice), checked: choice == theme)
        }))
        switch surface {
        case .bar(limitsOff: false), .strip(limitsOff: false), .notch(limitsOff: false):
            items.append(Entry(title: "Card", children: CardLayout.allCases.map { choice in
                Entry(title: choice.label, command: .setCardLayout(choice), checked: choice == layout)
            }))
            if layout == .classic {
                items.append(Entry(title: "Big number", children: WidgetLimit.allCases.map { limit in
                    Entry(title: limit.label, command: .setBigNumber(limit), checked: limit == bigNumber)
                }))
                items.append(Entry(title: theme.levelTitle, children: WidgetLimit.allCases.map { limit in
                    Entry(title: limit.label, command: .setWaterShows(limit), checked: limit == waterShows)
                }))
            }
            items.append(Entry(title: "Pace mark", children: PaceMark.allCases.map { mark in
                Entry(title: mark.label, command: .setPaceMark(mark), checked: mark == paceMark)
            }))
        case .bar(limitsOff: true), .strip(limitsOff: true), .notch(limitsOff: true):
            if calendar { items.append(Entry(title: "Show the week", command: .setShowWeek(!showWeek), checked: showWeek)) }
        }
        items += [.divider, Entry(title: "Settings…", command: .openSettings)]
        if !signedIn { items.append(Entry(title: "Sign in…", command: .signIn)) }
        items += [.divider, Entry(title: "Quit Tidemark", command: .quit)]
        return items
    }
}
