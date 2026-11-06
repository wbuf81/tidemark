import Foundation

/// Where the "slack water" note goes on the month's tide: over the middle of a trough, lifted so the whole note clears the
/// water under it, and never over another label. Plain numbers (points, y down), so a test can pin it.
public enum TideNotePlacement {
    public struct Rect: Equatable, Sendable {
        public var x, y, width, height: Double
        public init(x: Double, y: Double, width: Double, height: Double) {
            self.x = x; self.y = y; self.width = width; self.height = height
        }
        func intersects(_ o: Rect) -> Bool {
            x < o.x + o.width && o.x < x + width && y < o.y + o.height && o.y < y + height
        }
    }

    /// The first candidate that fits, as the note's box; nil when none does.
    /// - surface: the water's top edge through the chart (x increasing, y down).
    /// - candidates: x of each trough's middle, in the order to try them.
    /// - gap: the least space between the note's bottom and the water.
    public static func place(surface: [(x: Double, y: Double)], candidates: [Double], size: (width: Double, height: Double),
                             chartWidth: Double, avoid: [Rect], gap: Double = 4) -> Rect? {
        for cx in candidates {
            let left = cx - size.width / 2, right = cx + size.width / 2
            guard left >= 0, right <= chartWidth, !surface.isEmpty else { continue }
            // The highest water under the box's width: both ends of every curve segment that overlaps it (the curve between
            // two points stays within their heights, so this is never too low).
            var top = Double.infinity
            for i in 0..<max(surface.count - 1, 0) {
                let a = surface[i], b = surface[i + 1]
                if a.x <= right && b.x >= left { top = min(top, a.y, b.y) }
            }
            if top == .infinity { top = surface[0].y }
            let bottom = top - gap
            let box = Rect(x: left, y: bottom - size.height, width: size.width, height: size.height)
            if box.y < 0 { continue }
            if avoid.contains(where: { box.intersects($0) }) { continue }
            return box
        }
        return nil
    }
}
