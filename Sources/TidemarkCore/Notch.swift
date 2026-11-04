import CoreGraphics
import Foundation

/// Where the notch sits: under the menu bar at the right edge, or in the bottom-right corner.
public enum NotchPlace: String, Codable, CaseIterable, Sendable { case topRight, bottomRight }

/// How the notch looks: flush to the edges with flared corners, or a pill floating off them.
public enum NotchLook: String, Codable, CaseIterable, Sendable { case hardware, island }

/// How big the notch opens on hover: the widget's M or L glance.
public enum NotchOpenSize: String, Codable, CaseIterable, Sendable { case m, l }

/// The notch's sizes, in points at text size 1 (multiplied by the text scale on screen).
public enum NotchSizing {
    public static let restHeight = 38.0
    /// Open, the notch is the widget's water cards on black: 10 pt of padding round full-height cards.
    public static let openPadding = 10.0
    public static let openHeight = WaterLayout.stripCardHeight(compact: false) + 2 * openPadding
    /// The content's side padding at rest.
    static let padding = 28.0
    /// Each plan's slot at rest, the smallest and largest: the glass (11), its gap (5) and a three-digit % (about 32).
    static let slotMin = 48.0, slotMax = 120.0
    /// Each open card's width, by Opens to: Medium and Large.
    static let openCardM = 120.0, openCardL = 160.0

    /// No plans counts as one.
    public static func restRange(orgs: Int) -> ClosedRange<Double> {
        let n = Double(max(orgs, 1))
        return (padding + n * slotMin)...(padding + n * slotMax)
    }

    public static func clampRest(_ width: Double, orgs: Int) -> Double {
        let range = restRange(orgs: orgs)
        return min(max(width, range.lowerBound), range.upperBound)
    }

    public static func openCardWidth(_ size: NotchOpenSize) -> Double { size == .m ? openCardM : openCardL }

    /// The open width: one card per plan with the widget's 8 pt between, and the padding. No plans counts as one.
    public static func openWidth(orgs: Int, size: NotchOpenSize) -> Double {
        let n = Double(max(orgs, 1))
        return 2 * openPadding + n * openCardWidth(size) + (n - 1) * WaterLayout.gap
    }

    /// With plan limits off: Claude Code's status card, and the week's card when one is shown.
    public static func openWidth(limitsOff: Bool, weekCard: Bool) -> Double {
        2 * openPadding + LimitsOffCards.statusWidth + (weekCard ? WaterLayout.gap + LimitsOffCards.weekWidth : 0)
    }

    /// The open width, but never narrower than the notch is at rest.
    public static func openWidth(orgs: Int, size: NotchOpenSize, restWidth: Double) -> Double {
        max(openWidth(orgs: orgs, size: size), restWidth)
    }

    public static func openWidth(limitsOff: Bool, weekCard: Bool, restWidth: Double) -> Double {
        max(openWidth(limitsOff: limitsOff, weekCard: weekCard), restWidth)
    }
}

/// The notch at rest: a tiny glass of water per plan, and that plan's big number beside it.
public enum NotchTank {
    public static let width = 11.0, height = 15.0
    /// The rim's inset: the water sits inside it.
    static let rim = 1.5

    /// The water's surface from the glass's top at `used` % (0...100): at the rim when full, on the floor when empty.
    public static func surface(used: Double) -> Double {
        let level = min(max(used / 100, 0), 1)
        return rim + (1 - level) * (height - 2 * rim)
    }

    /// The number beside the glass: the big number's limit as a whole %, or "Out" when it is the 5 hours and the week
    /// is out (as the card reads).
    public static func text(big: WidgetLimit, five: Double, week: Double) -> String {
        if WaterLayout.bigReadsOut(big: big, weekOut: week >= 100) { return "Out" }
        return "\(Int((big == .week ? week : five).rounded()))%"
    }
}

/// The two cards of the widget with plan limits off, in points at text size 1: Claude Code's status, and the week.
public enum LimitsOffCards {
    public static let statusWidth = 92.0, weekWidth = 148.0, height = 82.0
}

/// The notch's glass (where it draws) and its window (the glass plus room for the hardware
/// notch's flares or the island's shadow), in screen coordinates.
public struct NotchFrames: Equatable, Sendable {
    public var glass: CGRect
    public var window: CGRect
}

public enum NotchPlacement {
    /// The hardware notch's flared corners where it meets the screen's edges.
    public static let flare = 14.0
    /// The island's gap from the right and bottom edges, and below the menu bar.
    static let islandInset = 8.0
    static let islandBelowMenuBar = 6.0
    /// Room around the island for its shadow (radius 12 at a 8 offset, so about 20 is drawn).
    public static let shadowMargin = 24.0

    /// The notch at `size` (on screen): flush to the visible frame's right edge, under the menu
    /// bar or at the bottom of the screen; the island a few points off those edges. Rest and open
    /// share the anchored corner, so the notch grows leftward and away from its edge. `scale`
    /// is the text scale `size` was multiplied by: it scales the flare and the shadow margin.
    public static func frames(size: CGSize, place: NotchPlace, look: NotchLook,
                              screen: CGRect, visible: CGRect, scale: Double = 1) -> NotchFrames {
        let w = size.width, h = size.height
        let flare = flare * scale, shadowMargin = shadowMargin * scale
        switch (look, place) {
        case (.hardware, .topRight):
            let glass = CGRect(x: visible.maxX - w, y: visible.maxY - h, width: w, height: h)
            return NotchFrames(glass: glass, window: CGRect(x: glass.minX - flare, y: glass.minY - flare,
                                                            width: w + flare, height: h + flare))
        case (.hardware, .bottomRight):
            let glass = CGRect(x: visible.maxX - w, y: screen.minY, width: w, height: h)
            return NotchFrames(glass: glass, window: CGRect(x: glass.minX - flare, y: glass.minY,
                                                            width: w + flare, height: h + flare))
        case (.island, .topRight):
            let glass = CGRect(x: visible.maxX - islandInset - w, y: visible.maxY - islandBelowMenuBar - h, width: w, height: h)
            return NotchFrames(glass: glass, window: glass.insetBy(dx: -shadowMargin, dy: -shadowMargin))
        case (.island, .bottomRight):
            let glass = CGRect(x: visible.maxX - islandInset - w, y: screen.minY + islandInset, width: w, height: h)
            return NotchFrames(glass: glass, window: glass.insetBy(dx: -shadowMargin, dy: -shadowMargin))
        }
    }
}
