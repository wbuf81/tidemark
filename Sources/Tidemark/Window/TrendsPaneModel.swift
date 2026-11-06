import AppKit
import Combine
import SwiftUI
import TidemarkCore

/// Trends: the weeks and rows shown, and the row whose chart is open.
@MainActor
final class TrendsPaneModel: ObservableObject {
    let store: CalendarStoring
    let settings: Settings
    let now: () -> Date

    /// 8 weeks or 13 (a quarter).
    @Published var count = 8 { didSet { if oldValue != count { reloadIfNeeded() } } }
    @Published var grouping = TrendGrouping.project { didSet { if oldValue != grouping { reloadIfNeeded() } } }
    @Published private(set) var trends: TrendModel
    /// What the pane says about the weeks shown: worked out when they load, not on every redraw (a hover redraws a lot).
    @Published private(set) var insights: TrendInsights
    /// The row whose chart is open.
    @Published var open: String?

    init(store: CalendarStoring, settings: Settings, now: @escaping () -> Date) {
        self.store = store
        self.settings = settings
        self.now = now
        let made = store.trends(endingWith: now(), count: 8, grouping: .project, weekStart: settings.weekStart, now: now())
        trends = made
        insights = TrendInsights(model: made, now: now(), calendar: Calendar.current)
        _ = gate.needsLoad(key())
    }

    /// For renders: a pane on a trend model made by hand; `reload` leaves it be.
    init(fixed trends: TrendModel, store: CalendarStoring, settings: Settings, now: @escaping () -> Date) {
        self.store = store
        self.settings = settings
        self.now = now
        self.trends = trends
        insights = TrendInsights(model: trends, now: now(), calendar: Calendar.current)
        count = trends.weeks.count
        fixed = true
    }

    private var fixed = false
    private var gate = LoadGate()

    private func key() -> String {
        "\(store.revision)|\(LoadGate.day(now()))|\(count)|\(grouping.rawValue)|\(settings.weekStart.rawValue)"
    }

    func reload() {
        if fixed { return }
        load()
        _ = gate.needsLoad(key())
    }

    /// Loads only when the store's data, the day, the period, the grouping or the week start is not what the last load used.
    func reloadIfNeeded() {
        if fixed { return }
        if gate.needsLoad(key()) { load() }
    }

    private func load() {
        let at = now()
        let made = store.trends(endingWith: at, count: count, grouping: grouping, weekStart: settings.weekStart, now: at)
        trends = made
        insights = TrendInsights(model: made, now: at, calendar: Calendar.current)
        if let open, !made.rows.contains(where: { $0.name == open }) { self.open = nil }
    }

    var openRow: TrendRow? { open.flatMap { name in trends.rows.first { $0.name == name } } }

    /// The water rises again when the period or grouping changes.
    var riseKey: String { "\(count)-\(grouping.rawValue)" }
}
