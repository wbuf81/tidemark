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
    /// The words and numbers about the month shown.
    @Published private(set) var facts: MonthFacts

    private var calendar: Calendar { .current }
    private var gate = LoadGate()

    private func key() -> String { "\(store.revision)|\(LoadGate.day(now()))|\(shown.timeIntervalSinceReferenceDate)|\(settings.weekStart.rawValue)" }

    init(store: CalendarStoring, settings: Settings, now: @escaping () -> Date) {
        self.store = store
        self.settings = settings
        self.now = now
        let cal = Calendar.current
        let start = cal.dateInterval(of: .month, for: now())?.start ?? now()
        shown = start
        let model = store.month(containing: start, weekStart: settings.weekStart, now: now())
        month = model
        facts = Self.facts(model, store: store, settings: settings, now: now())
        _ = gate.needsLoad(key())
    }

    func reload() {
        let at = now()
        month = store.month(containing: shown, weekStart: settings.weekStart, now: at)
        facts = Self.facts(month, store: store, settings: settings, now: at)
        _ = gate.needsLoad(key())
    }

    /// Loads only when the store's data, the day, the month shown or the week start is not what the last load used.
    func reloadIfNeeded() { if gate.needsLoad(key()) { load() } }

    private func load() {
        let at = now()
        month = store.month(containing: shown, weekStart: settings.weekStart, now: at)
        facts = Self.facts(month, store: store, settings: settings, now: at)
    }

    private static func facts(_ month: MonthModel, store: CalendarStoring, settings: Settings, now: Date) -> MonthFacts {
        let weekStart = settings.weekStart
        return MonthFacts.make(month: month, now: now, calendar: .current) { start in
            store.usualWeek(before: start, weekStart: weekStart, now: now)
        }
    }

    func previous() { move(-1) }
    func next() { move(1) }
    func today() { shown = now(); reloadIfNeeded() }

    private func move(_ months: Int) {
        shown = calendar.date(byAdding: .month, value: months, to: shown) ?? shown
        reloadIfNeeded()
    }
}
