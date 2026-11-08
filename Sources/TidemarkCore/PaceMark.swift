import Foundation

/// How the water card shows the even pace: where the water would stand now if the limit were used evenly from
/// reset to reset. One setting, picked from the right-click menu or Settings → Widget.
public enum PaceMark: String, CaseIterable, Sendable {
    /// A pointer on each side edge at the pace's height.
    case edges
    /// A dotted line across, stepping around the words.
    case line
    /// A dotted wave in the water's own shape; water above it glows warm.
    case ghost
    case off

    public var label: String {
        switch self {
        case .edges: "Edges"
        case .line: "Dotted line"
        case .ghost: "Ghost tide"
        case .off: "Off"
        }
    }
}

/// The pace mark's geometry and words, in card points at text size 1.
public enum PaceMarkLayout {
    /// The 5-hour window's length.
    public static let fiveHourWindow: TimeInterval = 5 * 3600

    /// The share (0...100) of the water's window gone at `now`: the week's (reset `weekReset`) or the 5 hours'
    /// (reset `fiveReset`). Nil without a reset, or when it is not after `now`. A reset further off than one
    /// window clamps to 0.
    public static func evenPace(shows: WidgetLimit, weekReset: Date?, fiveReset: Date?, now: Date) -> Double? {
        let (reset, window) = shows == .week ? (weekReset, Pace.window) : (fiveReset, fiveHourWindow)
        guard let reset, reset > now else { return nil }
        let left = reset.timeIntervalSince(now)
        return min(max((1 - left / window) * 100, 0), 100)
    }

    /// Whether a card draws the mark: not Off, a pace known, a fresh reading, and water that does not brim (full or out).
    public static func visible(style: PaceMark, level: Double, old: Bool, evenPace: Double?) -> Bool {
        style != .off && evenPace != nil && !old && level < 99.5
    }

    /// The mark's height from the card's top: where the same % of water would put its surface.
    public static func y(height: Double, evenPace: Double) -> Double {
        WaterLayout.surface(height: height, used: evenPace)
    }

    /// How far in the card's edge is at height `y`: the rounded corner curves in near the top and the foot.
    public static func edgeInset(y: Double, height: Double, radius: Double) -> Double {
        guard radius > 0 else { return 0 }
        let d = min(max(min(y, height - y), 0), radius)
        guard d < radius else { return 0 }
        return radius - (radius * radius - (radius - d) * (radius - d)).squareRoot()
    }

    /// The card's sentence for VoiceOver, appended to its label while a mark shows.
    public static func words(evenPace: Double) -> String { "Even pace: \(Int(evenPace.rounded()))% by now." }
}
