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
    @Published var count = 8 { didSet { reload() } }
    @Published var grouping = TrendGrouping.project { didSet { reload() } }
    @Published private(set) var trends: TrendModel
    /// The row whose chart is open.
    @Published var open: String?

    init(store: CalendarStoring, settings: Settings, now: @escaping () -> Date) {
        self.store = store
        self.settings = settings
        self.now = now
        trends = store.trends(endingWith: now(), count: 8, grouping: .project, weekStart: settings.weekStart, now: now())
    }

    func reload() {
        trends = store.trends(endingWith: now(), count: count, grouping: grouping, weekStart: settings.weekStart, now: now())
        if let open, !trends.rows.contains(where: { $0.name == open }) { self.open = nil }
    }

    var openRow: TrendRow? { open.flatMap { name in trends.rows.first { $0.name == name } } }

    /// The tallest week in any row: every row is drawn on this one scale.
    var scale: TimeInterval { max(trends.rows.flatMap(\.seconds).max() ?? 0, 1) }
}
