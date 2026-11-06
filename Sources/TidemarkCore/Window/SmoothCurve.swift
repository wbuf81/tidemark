import Foundation

public struct CurvePoint: Equatable, Sendable {
    public var x: Double, y: Double
    public init(_ x: Double, _ y: Double) { self.x = x; self.y = y }
}

/// One cubic piece of a curve: from the previous point (or the first), through two control points, to `end`.
public struct CurveSegment: Equatable, Sendable {
    public var control1: CurvePoint, control2: CurvePoint, end: CurvePoint
    public init(control1: CurvePoint, control2: CurvePoint, end: CurvePoint) {
        self.control1 = control1; self.control2 = control2; self.end = end
    }
}

public enum SmoothCurve {
    /// A smooth curve through `points` (x increasing) that never overshoots them, so layers stacked from it don't cross.
    /// Fritsch–Carlson: the slope at each point is the mean of its two neighbouring slopes (0 at a turn or a flat run),
    /// eased down where it would overshoot. Returns one segment per gap between points.
    public static func monotone(_ points: [CurvePoint]) -> [CurveSegment] {
        let n = points.count
        guard n >= 2 else { return [] }
        let d = (0..<(n - 1)).map { i -> Double in
            let dx = points[i + 1].x - points[i].x
            return dx > 0 ? (points[i + 1].y - points[i].y) / dx : 0
        }
        var m = [Double](repeating: 0, count: n)
        m[0] = d[0]
        m[n - 1] = d[n - 2]
        if n > 2 {
            for i in 1..<(n - 1) { m[i] = d[i - 1] * d[i] > 0 ? (d[i - 1] + d[i]) / 2 : 0 }
        }
        for i in 0..<(n - 1) {
            if d[i] == 0 {
                m[i] = 0
                m[i + 1] = 0
            } else {
                let a = m[i] / d[i], b = m[i + 1] / d[i]
                let s = a * a + b * b
                if s > 9 {
                    let t = 3 / s.squareRoot()
                    m[i] = t * a * d[i]
                    m[i + 1] = t * b * d[i]
                }
            }
        }
        return (0..<(n - 1)).map { i in
            let h = points[i + 1].x - points[i].x
            return CurveSegment(control1: CurvePoint(points[i].x + h / 3, points[i].y + m[i] * h / 3),
                                control2: CurvePoint(points[i + 1].x - h / 3, points[i + 1].y - m[i + 1] * h / 3),
                                end: points[i + 1])
        }
    }
}
