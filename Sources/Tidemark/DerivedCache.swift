import Foundation
import TidemarkCore

/// Results worked out from the history and the newest readings (forecasts, glances, the Usage page's rows and charts), kept
/// for as long as nothing they were made from has changed: the history, the readings, the minute and the thresholds. Choosing a
/// plan, a tab or "Last week" on the Usage page changes none of these, so the page redraws from what it already worked out
/// instead of reading the whole history again. The first request of a kind after a change works it out; the stamp keeps one
/// moment, so the cache never grows.
@MainActor
final class DerivedCache {
    struct Stamp: Equatable {
        var history: Int
        var latest: Int
        /// The clock, in whole minutes.
        var minute: Double
        var thresholds: Thresholds
    }

    private final class Box<T> {
        let value: T
        init(_ value: T) { self.value = value }
    }

    private var stamp: Stamp?
    private var values: [String: Any] = [:]

    func value<T>(_ key: String, _ stamp: Stamp, _ make: () -> T) -> T {
        if self.stamp != stamp {
            self.stamp = stamp
            values.removeAll(keepingCapacity: true)
        }
        if let kept = values[key] as? Box<T> { return kept.value }
        let made = make()
        values[key] = Box(made)
        return made
    }
}
