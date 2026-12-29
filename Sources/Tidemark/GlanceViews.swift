import SwiftUI
import TidemarkCore

extension GlanceLimit {
    /// "84%": a window that hasn't started is a real "0%", never a dash.
    var percentText: String { "\(Int((used ?? 0).rounded()))%" }
}

/// What the widget says when it has no plans to draw: signed out, loading, no plans, or why nothing
/// could be read. Full contrast, never dimmed, with a shape.
struct MessageCard: View {
    let message: GlanceMessage
    let k: CGFloat
    var actions: AppActions
    /// Room kept above and below, in points at text size 1: 12 in the widget's fixed-height bar; none where the
    /// card's own container sizes to it (the notch, the strip).
    var inset: CGFloat = 0
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        // With an inset: when the title takes two lines, the second line under it goes, so the button stays whole.
        ViewThatFits(in: .vertical) {
            stack(detail: true)
            stack(detail: false)
        }
        .padding(.horizontal, 14 * k).padding(.vertical, inset * k)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func stack(detail: Bool) -> some View {
        let p = TidePalette.for(scheme)
        return VStack(alignment: .leading, spacing: 4 * k) {
            HStack(spacing: 6 * k) {
                StateShape(nil, size: 11 * k)
                Text(message.title).font(Theme.font(12.5 * k, .bold)).foregroundStyle(p.fg)
                    .lineLimit(3).fixedSize(horizontal: false, vertical: true)
            }
            if detail, !message.detail.isEmpty {
                Text(message.detail).font(Theme.font(11.5 * k)).foregroundStyle(p.dim)
                    .lineLimit(3).fixedSize(horizontal: false, vertical: true)
            }
            if let action = message.action { ActionChip(title: action, k: k, action: perform).padding(.top, 2 * k) }
        }
    }

    private func perform() {
        switch message.actionKind {
        case .retry: actions.refresh()
        case .signIn: actions.signIn()
        case .signInAnother: actions.signInAnother()
        }
    }
}

/// The strip's message: one word when narrow (the sentence is its tooltip and VoiceOver label), the
/// words and the button when wide. Side padding 8 pt.
struct StripMessage: View {
    let message: GlanceMessage
    let size: StripSize
    let k: CGFloat
    var actions: AppActions
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Group {
            if size == .narrow {
                VStack(spacing: 3 * k) {
                    StateShape(nil, size: 9 * k)
                    Text(message.narrow).font(Theme.font(10 * k, .semibold)).foregroundStyle(WaterPalette.for(scheme).fg)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                .padding(.horizontal, 8 * k)
                    .help(message.sentence)
                    .accessibilityLabel(message.sentence)
            } else {
                MessageCard(message: message, k: k, actions: actions)
                    .padding(.horizontal, -6 * k)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8 * k)
    }
}

/// The context menu of the widget and the notch. It observes the settings and the model it shows, so every
/// check mark and conditional item is drawn from what they hold when the menu opens.
struct WidgetMenu: View {
    @ObservedObject var model: AppModel
    @ObservedObject var settings: Settings
    let actions: AppActions
    /// Where the menu opens, and so which items it lists. nil is the widget (bar or strip, by the model).
    let notch: Bool

    init(model: AppModel, actions: AppActions, notch: Bool = false) {
        self.model = model
        settings = model.settings
        self.actions = actions
        self.notch = notch
    }

    private var surface: WidgetMenuModel.Surface {
        notch ? .notch(limitsOff: model.limitsOff) : model.vertical ? .strip(limitsOff: model.limitsOff) : .bar(limitsOff: model.limitsOff)
    }

    var body: some View {
        let entries = Self.entries(signedIn: model.signedIn, calendar: model.week != nil, settings: settings, surface: surface)
        ForEach(Array(entries.enumerated()), id: \.offset) { _, entry in
            if let title = entry.title {
                if entry.isToggle {
                    Toggle(title, isOn: Binding(get: { entry.checked }, set: { _ in run(entry) }))
                } else if entry.children.isEmpty {
                    Button(title) { run(entry) }
                } else {
                    Menu(title) {
                        ForEach(Array(entry.children.enumerated()), id: \.offset) { _, child in
                            Toggle(child.title ?? "", isOn: Binding(get: { child.checked }, set: { _ in run(child) }))
                        }
                    }
                }
            } else { Divider() }
        }
    }

    /// The entries for these settings and this state; `--render` lists them in menus.md.
    static func entries(signedIn: Bool, calendar: Bool, settings: Settings,
                        surface: WidgetMenuModel.Surface = .bar(limitsOff: false)) -> [WidgetMenuModel.Entry] {
        WidgetMenuModel.entries(signedIn: signedIn, calendar: calendar,
                                showWeek: settings.showWeekBand, surface: surface,
                                bigNumber: settings.bigNumber, waterShows: settings.waterShows,
                                paceMark: settings.paceMark, theme: settings.widgetTheme, layout: settings.cardLayout)
    }

    private func run(_ entry: WidgetMenuModel.Entry) {
        switch entry.command {
        case .refresh: actions.refresh()
        case .hideForAnHour: actions.hideForAnHour()
        case .openWeekCalendar: actions.openWindow(.week, nil)
        case .openSettings: actions.openSettings(.general)
        case .signIn: actions.signIn()
        case .quit: actions.quit()
        case .setShowWeek(let shown): settings.showWeekBand = shown
        case .setBigNumber(let limit): settings.bigNumber = limit
        case .setWaterShows(let limit): settings.waterShows = limit
        case .setPaceMark(let mark): settings.paceMark = mark
        case .setTheme(let theme): settings.widgetTheme = theme
        case .setCardLayout(let layout): settings.cardLayout = layout
        case nil: break
        }
    }
}
