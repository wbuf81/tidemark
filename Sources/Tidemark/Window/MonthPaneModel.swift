import AppKit
import Combine
import SwiftUI
import TidemarkCore

/// Month: the month shown and its days.
@MainActor
final class MonthPaneModel: ObservableObject {
    let store: CalendarStoring
    let settings: Settings
    let now: () -> Date

    /// The first day of the month shown.
    @Published private(set) var shown: Date
    @Published private(set) var month: MonthModel

    private var calendar: Calendar { .current }

    init(store: CalendarStoring, settings: Settings, now: @escaping () -> Date) {
        self.store = store
        self.settings = settings
        self.now = now
        let cal = Calendar.current
        let start = cal.dateInterval(of: .month, for: now())?.start ?? now()
        shown = start
        month = store.month(containing: start, weekStart: settings.weekStart, now: now())
    }

    func reload() {
        month = store.month(containing: shown, weekStart: settings.weekStart, now: now())
    }

    func previous() { move(-1) }
    func next() { move(1) }

    private func move(_ months: Int) {
        shown = calendar.date(byAdding: .month, value: months, to: shown) ?? shown
        reload()
    }
}
