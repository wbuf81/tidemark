import Foundation
import Testing
@testable import TidemarkCore

@Suite struct TideNotePlacementTests {
    private typealias P = TideNotePlacement
    private let size = (width: 80.0, height: 16.0)

    @Test func liftsTheNoteAboveTheHighestWaterUnderIt() {
        // A trough at x 100 with water rising to y 60 within the note's width.
        let surface: [(x: Double, y: Double)] = [(0, 100), (70, 100), (100, 116), (130, 60), (300, 100)]
        let box = P.place(surface: surface, candidates: [100], size: size, chartWidth: 300, avoid: [])
        #expect(box == P.Rect(x: 60, y: 60 - 4 - 16, width: 80, height: 16))
    }

    @Test func skipsATroughThatRunsOffTheEdge() {
        let surface: [(x: Double, y: Double)] = [(0, 100), (300, 100)]
        let box = P.place(surface: surface, candidates: [20, 150], size: size, chartWidth: 300, avoid: [])
        #expect(box?.x == 110)
    }

    @Test func neverOverlapsAnotherLabel() {
        let surface: [(x: Double, y: Double)] = [(0, 100), (300, 100)]
        let pill = P.Rect(x: 90, y: 60, width: 100, height: 26)
        let box = P.place(surface: surface, candidates: [150, 250], size: size, chartWidth: 300, avoid: [pill])
        #expect(box?.x == 210)
    }

    @Test func leavesTheNoteOutWhenNothingFits() {
        let surface: [(x: Double, y: Double)] = [(0, 10), (300, 10)]
        #expect(P.place(surface: surface, candidates: [150], size: size, chartWidth: 300, avoid: []) == nil)
    }
}
