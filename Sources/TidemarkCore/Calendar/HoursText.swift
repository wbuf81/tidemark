import Foundation

/// Hours and minutes the way the calendar writes them: "9h 05m".
public enum HoursText {
    /// Minutes are rounded half to even, as the old calendar did (90.5 min → 90, 91.5 → 92).
    public static func format(_ seconds: TimeInterval) -> String {
        let minutes = Int((max(seconds, 0) / 60).rounded(.toNearestOrEven))
        return "\(minutes / 60)h " + String(format: "%02dm", minutes % 60)
    }

    /// The big-number way: "19h 20m", "18h" on the hour, "45m" under an hour, "0m" for nothing.
    public static func short(_ seconds: TimeInterval) -> String {
        parts(seconds).map { $0.value + $0.unit }.joined(separator: " ")
    }

    /// `short` split for display: [("19", "h"), ("20", "m")], so the units can be set small beside the digits.
    public static func parts(_ seconds: TimeInterval) -> [(value: String, unit: String)] {
        let minutes = Int((max(seconds, 0) / 60).rounded(.toNearestOrEven))
        let h = minutes / 60, m = minutes % 60
        if h == 0 { return [(String(m), "m")] }
        return m == 0 ? [(String(h), "h")] : [(String(h), "h"), (String(format: "%02d", m), "m")]
    }

    /// For VoiceOver: "19 hours 20 minutes", "1 hour", "45 minutes", "0 minutes".
    public static func spoken(_ seconds: TimeInterval) -> String {
        let minutes = Int((max(seconds, 0) / 60).rounded(.toNearestOrEven))
        let h = minutes / 60, m = minutes % 60
        func unit(_ n: Int, _ word: String) -> String { "\(n) \(word)\(n == 1 ? "" : "s")" }
        if h == 0 { return unit(m, "minute") }
        return m == 0 ? unit(h, "hour") : unit(h, "hour") + " " + unit(m, "minute")
    }
}
