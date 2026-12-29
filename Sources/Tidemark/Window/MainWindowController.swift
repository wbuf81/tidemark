import AppKit
import Combine
import SwiftUI
import TidemarkCore

/// The one main window: an ordinary window that remembers its size and place. Created on first
/// use and kept, so closing and reopening keeps its size and the section it was on. A sidebar of
/// Usage, Week, Month, Trends and Names & tags, then the plans; one pane at a time.
@MainActor
final class MainWindowController: NSObject, NSWindowDelegate {
    private let model: AppModel
    private let calendar: CalendarStoring
    private let actions: AppActions
    private let state = MainState()
    private let viewModel: CalendarViewModel
    private let copy = CopyState()
    private let defaults: UserDefaults
    private var window: NSWindow?
    private var sectionSink: AnyCancellable?
    private var skySink: AnyCancellable?

    var onVisibilityChange: ((Bool) -> Void)?

    init(model: AppModel, calendar: CalendarStoring, actions: AppActions, defaults: UserDefaults = .standard) {
        self.model = model
        self.calendar = calendar
        self.actions = actions
        self.defaults = defaults
        viewModel = CalendarViewModel(store: calendar, settings: model.settings, now: { Date() })
        super.init()
        viewModel.visibleSection = { [weak self] in
            MainActor.assumeIsolated { self.flatMap { $0.isVisible ? $0.state.section : nil } }
        }
        if let saved = defaults.string(forKey: "mainSection").flatMap(MainSection.init(rawValue:)) { state.section = saved }
        sectionSink = state.$section.dropFirst().sink { defaults.set($0.rawValue, forKey: "mainSection") }
        // The window's light or dark follows the sky (dawn and day light, sunset and night dark) on the app's tick, and when
        // the switch changes; with the sky off it follows the system again.
        skySink = model.$now.combineLatest(model.settings.$skyFollowsTime).sink { [weak self] now, follows in
            MainActor.assumeIsolated { self?.window?.appearance = Self.appearance(skyFollows: follows, now: now) }
        }
    }

    /// The appearance the window takes under the sky of `now`: aqua for dawn and day, dark aqua for sunset and night; nil
    /// (the system's own) with the sky off.
    static func appearance(skyFollows: Bool, now: Date) -> NSAppearance? {
        guard let band = SkyBands.current(on: skyFollows, now: now, render: nil) else { return nil }
        return NSAppearance(named: SkyTime.isLight(band) ? .aqua : .darkAqua)
    }

    var isVisible: Bool { window?.isVisible == true }

    /// Shows the window on `section` (the one it was on, when nil), on `plan` where the section has
    /// one, and reads claude.ai first when the reading is old.
    func show(_ section: MainSection? = nil, plan: String? = nil) {
        let window = self.window ?? makeWindow()
        let wasVisible = window.isVisible
        // Kept for as long as the app runs: opened again, it is about now, not the week it was first opened in.
        if !wasVisible, !window.isMiniaturized { viewModel.today() }
        // A window that was closed opens on the headline's row again.
        if !wasVisible { state.plan = nil }
        if let section { state.section = section }
        if let plan { state.plan = plan }
        viewModel.reloadIfNeeded(state.section)   // only the pane being shown, and only when it is out of date
        if !model.settings.demoMode { model.tick() }   // the sky is the clock's, not the last tick's
        window.appearance = Self.appearance(skyFollows: model.settings.skyFollowsTime, now: model.now)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        if !wasVisible { onVisibilityChange?(true) }
        refreshIfStale()
    }

    // MARK: The week (the main menu calls these)

    func previousWeek() { onWeek { $0.previousWeek() } }
    func nextWeek() { onWeek { $0.nextWeek() } }
    func today() { onWeek { $0.today() } }

    /// Puts the shown week on the pasteboard as a picture, without the sidebar.
    func copySummary() {
        onWeek { vm in
            let dark = self.window?.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            // The picture is drawn under the sky of the moment, with the pace line a usual week gives it.
            let sky = SkyBands.current(on: self.model.settings.skyFollowsTime, now: vm.now(), render: nil)
            let usual = vm.store.usualWeek(before: vm.week.start, weekStart: vm.settings.weekStart, now: vm.now())
            self.copy.copy(week: vm.week, now: vm.now(), calendar: .current, dark: dark, sky: sky, usual: usual)
        }
    }

    /// Reloads every pane's data from the store: after a calendar refresh, a demo switch or Delete
    /// all data. (A change of week start reloads by itself.)
    func reload() { viewModel.reloadAll() }

    var sidebarShown: Bool { state.sidebarShown }
    func toggleSidebar() { state.sidebarShown.toggle() }

    private func onWeek(_ act: (CalendarViewModel) -> Void) {
        if state.section != .week || !isVisible { show(.week) }
        act(viewModel)
    }

    // MARK: Window

    private func makeWindow() -> NSWindow {
        let window = Self.frame(model: model, actions: actions, section: state.section, state: state,
                                viewModel: viewModel, copy: copy, onCopy: { [weak self] in self?.copySummary() })
        window.appearance = Self.appearance(skyFollows: model.settings.skyFollowsTime, now: model.now)
        window.setFrameAutosaveName("Main")
        if !window.setFrameUsingName("Main") { window.center() }
        window.delegate = self
        // Edit → Undo reaches the window's own undo manager; name edits register there.
        viewModel.undoManager = window.undoManager
        self.window = window
        return window
    }

    /// A main window at its first size, not yet placed or shown (`--render` draws one offscreen).
    /// Where it goes is remembered by the controller, not here.
    /// `skyBand` is the moment the picture says it is (nil reads the Mac's clock, as the app does); renders draw still.
    static func frame(model: AppModel, actions: AppActions, section: MainSection,
                      calendar: CalendarStoring = EmptyCalendarStore(), now: @escaping () -> Date = { Date() },
                      shownDay: Date? = nil, skyBand: SkyBand? = nil) -> NSWindow {
        let state = MainState()
        state.section = section
        let viewModel = CalendarViewModel(store: calendar, settings: model.settings, now: now)
        if let shownDay { viewModel.shownDay = shownDay }
        return frame(model: model, actions: actions, section: section, state: state, viewModel: viewModel,
                     copy: CopyState(), onCopy: {}, render: skyBand.map(Build.band) ?? Build.live)
    }

    /// How a window is built: for the app, or for a picture (still, under a given band).
    enum Build {
        case live
        case band(SkyBand)
    }

    private static func frame(model: AppModel, actions: AppActions, section: MainSection, state: MainState,
                              viewModel: CalendarViewModel, copy: CopyState, onCopy: @escaping () -> Void,
                              render: Build = .live) -> NSWindow {
        let root = MainView(state: state, model: model, calendar: viewModel, copy: copy, actions: actions, onCopy: onCopy)
        let view: AnyView
        switch render {
        case .live: view = AnyView(root)
        case .band(let band): view = AnyView(root.environment(\.renderSkyBand, band).environment(\.renderStyle, .showcase))
        }
        let host = NSHostingController(rootView: view)
        host.sizingOptions = []   // the window sets the size, not the content
        let window = NSWindow(contentViewController: host)
        window.title = "Tidemark"
        // The sky runs up under the title bar; the traffic lights sit over it.
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 760, height: 520)
        window.setContentSize(NSSize(width: 1180, height: 760))
        return window
    }

    private func refreshIfStale() {
        guard !model.settings.demoMode else { return }
        if model.lastUpdated.map({ Date().timeIntervalSince($0) > 30 }) ?? true { actions.refresh() }
    }

    // A minimized window is still open: the Dock icon, ⌘Tab and the main menu stay until it is closed.
    func windowWillClose(_ notification: Notification) { onVisibilityChange?(false) }
}
