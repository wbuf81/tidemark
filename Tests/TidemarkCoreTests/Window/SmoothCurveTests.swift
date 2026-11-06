import Foundation
import Testing
@testable import TidemarkCore

@Suite struct SmoothCurveTests {
    private func pts(_ ys: [Double]) -> [CurvePoint] { ys.enumerated().map { CurvePoint(Double($0.offset) * 10, $0.element) } }

    @Test func passesThroughEveryPoint() {
        let points = pts([0, 5, 2, 9, 9, 1])
        let segments = SmoothCurve.monotone(points)
        #expect(segments.count == points.count - 1)
        #expect(segments.map(\.end) == Array(points.dropFirst()))
    }

    @Test func controlPointsStayWithinTheirEndpointsHeights() {
        let points = pts([0, 0, 8, 1, 7, 7, 20, 3])
        for (i, s) in SmoothCurve.monotone(points).enumerated() {
            let lo = min(points[i].y, points[i + 1].y), hi = max(points[i].y, points[i + 1].y)
            #expect(s.control1.y >= lo - 1e-9 && s.control1.y <= hi + 1e-9)
            #expect(s.control2.y >= lo - 1e-9 && s.control2.y <= hi + 1e-9)
            #expect(s.control1.x >= points[i].x && s.control2.x <= points[i + 1].x)
        }
    }

    @Test func aStepDoesNotOvershoot() {
        // A sharp rise after a flat run is where a plain spline rings above the top.
        let points = pts([0, 0, 0, 10, 10, 10])
        for s in SmoothCurve.monotone(points) {
            #expect(s.control1.y >= 0 && s.control1.y <= 10)
            #expect(s.control2.y >= 0 && s.control2.y <= 10)
        }
    }

    @Test func flatRunsStayFlat() {
        let segments = SmoothCurve.monotone(pts([3, 3, 3, 8]))
        #expect(segments[0].control1.y == 3 && segments[0].control2.y == 3)
        #expect(segments[1].control1.y == 3 && segments[1].control2.y == 3)
        #expect(segments[2].control1.y == 3)   // the run ends flat, then rises
    }

    @Test func twoPointsAreALine() {
        let segments = SmoothCurve.monotone([CurvePoint(0, 0), CurvePoint(30, 12)])
        #expect(segments.count == 1)
        #expect(segments[0].control1 == CurvePoint(10, 4))
        #expect(segments[0].control2 == CurvePoint(20, 8))
        #expect(segments[0].end == CurvePoint(30, 12))
    }

    @Test func fewerThanTwoPointsMakeNothing() {
        #expect(SmoothCurve.monotone([]).isEmpty)
        #expect(SmoothCurve.monotone([CurvePoint(1, 1)]).isEmpty)
    }
}
