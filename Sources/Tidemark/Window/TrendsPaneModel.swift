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
    @Published var count = 8 { didSet { if oldValue != count { reload() } } }
    @Published var grouping = TrendGrouping.project { didSet { if oldValue != grouping { reload() } } }
    @Published private(set) var trends: TrendModel
    /// The row whose chart is open.
    @Published var open: String?

    init(store: CalendarStoring, settings: Settings, now: @escaping () -> Date) {
        self.store = store
        self.settings = settings
        self.now = now
        trends = store.trends(endingWith: now(), count: 8, grouping: .project, weekStart: settings.weekStart, now: now())
    }

    /// For renders: a pane on a trend model made by hand; `reload` leaves it be.
    init(fixed trends: TrendModel, store: CalendarStoring, settings: Settings, now: @escaping () -> Date) {
        self.store = store
        self.settings = settings
        self.now = now
        self.trends = trends
        count = trends.weeks.count
        fixed = true
    }

    private var fixed = false

    func reload() {
        if fixed { return }
        trends = store.trends(endingWith: now(), count: count, grouping: grouping, weekStart: settings.weekStart, now: now())
        if let open, !trends.rows.contains(where: { $0.name == open }) { self.open = nil }
    }

    var openRow: TrendRow? { open.flatMap { name in trends.rows.first { $0.name == name } } }

    /// What the pane says about the weeks shown.
    var insights: TrendInsights { TrendInsights(model: trends, now: now(), calendar: Calendar.current) }

    /// The water rises again when the period or grouping changes.
    var riseKey: String { "\(count)-\(grouping.rawValue)" }
}
