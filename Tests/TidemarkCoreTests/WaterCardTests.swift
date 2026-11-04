import Foundation
import Testing
@testable import TidemarkCore

/// The water card's rules: how cards share the width, what a height keeps, the week's reset line and the motion maths.
@Suite struct WaterLayoutTests {
    @Test func cardsSplitTheWidthWithEightPointGaps() {
        #expect(WaterLayout.cardWidth(total: 248, count: 2) == 120)
        #expect(WaterLayout.cardWidth(total: 248, count: 1) == 248)
        #expect(WaterLayout.cardWidth(total: 700, count: 3) == (700 - 16) / 3)
        #expect(WaterLayout.cardWidth(total: 300, count: 0) == 300)
    }

    @Test func underAHundredPointsIsCompact() {
        #expect(WaterLayout.isCompact(cardWidth: 99.9))
        #expect(!WaterLayout.isCompact(cardWidth: 100))
    }

    /// A card too narrow for a few letters of the name shows its first letter alone, not "P…".
    @Test func aVeryNarrowCardShowsTheInitialOnly() {
        #expect(WaterLayout.nameInitialOnly(cardWidth: 58))
        #expect(WaterLayout.nameInitialOnly(cardWidth: 72.9))
        #expect(!WaterLayout.nameInitialOnly(cardWidth: 73))
        #expect(!WaterLayout.nameInitialOnly(cardWidth: 120))
    }

    @Test func theFullCardAtTodaysHeight() {
        let fit = WaterLayout.fit(room: 82, compact: false)
        #expect(fit.weekRow && fit.fiveReset && fit.fiveLine)
        #expect(fit.bandTop == 62)
        #expect(fit.water(room: 82) == 20)
        #expect(fit.bigSize == 24)
    }

    @Test func shorterDropsTheWeekRowFirstThenTheFiveHourReset() {
        let a = WaterLayout.fit(room: 71, compact: false)
        #expect(!a.weekRow && a.fiveReset)
        let b = WaterLayout.fit(room: 52, compact: false)
        #expect(!b.weekRow && !b.fiveReset)
        // The water takes what is left, down to none.
        #expect(b.water(room: 52) > 0)
        #expect(WaterLayout.fit(room: 30, compact: false).water(room: 30) == 0)
    }

    @Test func theDocksRooms() {
        // 64 pt icons (73.5), 72 pt icons (70.7) and an auto-hiding Dock (66.7) keep everything but the week row at the last two.
        #expect(WaterLayout.fit(room: 73.5, compact: false).weekRow)
        #expect(!WaterLayout.fit(room: 70.7, compact: false).weekRow)
        #expect(WaterLayout.fit(room: 66.7, compact: false).fiveReset)
    }

    @Test func contentNeverTouchesTheWater() {
        for room in stride(from: 40.0, through: 130, by: 1) {
            for compact in [false, true] {
                let fit = WaterLayout.fit(room: room, compact: compact)
                #expect(fit.water(room: room) >= 0)
                #expect(fit.bandTop >= fit.contentHeight(compact: compact))
            }
        }
    }

    @Test func compactCardsHaveNoResetsAndDropTheFiveHourLineWhenShort() {
        let tall = WaterLayout.fit(room: 82, compact: true)
        #expect(!tall.weekRow && !tall.fiveReset && tall.fiveLine)
        #expect(!WaterLayout.fit(room: 55, compact: true).fiveLine)
    }

    @Test func theSurfaceFollowsTheWeek() {
        #expect(WaterLayout.surface(bandTop: 62, height: 82, used: 0) == 82)
        #expect(WaterLayout.surface(bandTop: 62, height: 82, used: 100) == 62)
        #expect(WaterLayout.surface(bandTop: 62, height: 82, used: 50) == 72)
        #expect(WaterLayout.surface(bandTop: 62, height: 82, used: 140) == 62)
    }

    @Test func raysFollowTheCardWidthAndDepth() {
        #expect(WaterLayout.rayCount(width: 120, depth: 20) == 2)
        #expect(WaterLayout.rayCount(width: 248, depth: 20) == 3)
        #expect(WaterLayout.rayCount(width: 248, depth: 50) == 5)
        #expect(WaterLayout.rayCount(width: 30, depth: 20) == 2)
    }

    @Test func theWeekResetLine() {
        let reset = local(2026, 10, 9, 4)
        #expect(WaterLayout.weekResetLine(reset: reset, now: designNow, formatting: fmt) == "7d ↺ Fri 4 AM")
        #expect(WaterLayout.weekResetLine(reset: nil, now: designNow, formatting: fmt) == nil)
    }
}

@Suite struct WaterMotionTests {
    @Test func onlyAChangedWholePercentIsAChange() {
        #expect(!WaterMotion.changed(from: 58, to: 58.2))
        #expect(WaterMotion.changed(from: 58, to: 59))
        #expect(WaterMotion.changed(from: 81, to: 0))
        #expect(WaterMotion.changed(from: nil, to: 0))
    }

    @Test func theCountEasesOutThroughEveryValue() {
        #expect(WaterMotion.count(from: 10, to: 20, elapsed: 0) == 10)
        #expect(WaterMotion.count(from: 10, to: 20, elapsed: WaterMotion.countDuration) == 20)
        #expect(WaterMotion.count(from: 10, to: 20, elapsed: 99) == 20)
        // Fast then slowing: more than half way at half the time.
        #expect(WaterMotion.count(from: 0, to: 100, elapsed: WaterMotion.countDuration / 2) > 50)
        var last = 0
        for i in 0...24 {
            let v = WaterMotion.count(from: 0, to: 100, elapsed: Double(i) * WaterMotion.countDuration / 24)
            #expect(v >= last); last = v
        }
        // Down counts too.
        #expect(WaterMotion.count(from: 81, to: 0, elapsed: 0.3) < 81)
        #expect(WaterMotion.count(from: 81, to: 0, elapsed: 99) == 0)
    }

    @Test func theSpringOvershootsAndSettles() {
        #expect(WaterMotion.spring(0) == 0)
        let samples = stride(from: 0.0, through: WaterMotion.springResponse, by: 0.02).map { WaterMotion.spring($0) }
        #expect(samples.max()! > 1.02)
        #expect(abs(WaterMotion.spring(WaterMotion.sloshDuration + 1) - 1) < 0.01)
    }

    @Test func theSloshStartsBigAndDecaysToOne() {
        #expect(abs(WaterMotion.slosh(0) - WaterMotion.sloshPeak) < 1e-9)
        #expect(abs(WaterMotion.slosh(WaterMotion.sloshDuration) - 1) < 0.05)
        #expect(WaterMotion.slosh(50) == 1)
    }

    @Test func aWaveNeverRisesAboveTheBand() {
        for ys in stride(from: 62.0, through: 82, by: 0.5) {
            for mult in [1.0, 2.6] {
                for (amp, lift) in [(2.0, 3.4), (2.3, 0.0)] {
                    let w = WaterMotion.wave(amp: amp, lift: lift, multiplier: mult, surface: ys, bandTop: 62)
                    #expect(ys - w.lift - w.amp / 2 >= 62 - 1e-9)
                    #expect(w.amp >= 0 && w.lift >= 0)
                }
            }
        }
        // Plenty of room: the amplitude is the base times the multiplier.
        #expect(WaterMotion.wave(amp: 2, lift: 3.4, multiplier: 2.6, surface: 90, bandTop: 62).amp == 5.2)
    }

    @Test func driftEasesInAndOutOverHalfASecond() {
        let e = WaterMotion.easeDuration
        // Still stays put.
        #expect(WaterMotion.driftClock(base: 3, startRate: 0, active: false, elapsed: 10) == 3)
        // Starting from rest, after the ease it runs at full speed.
        let a = WaterMotion.driftClock(base: 0, startRate: 0, active: true, elapsed: e)
        #expect(abs(a - e / 2) < 1e-9)
        #expect(abs(WaterMotion.driftClock(base: 0, startRate: 0, active: true, elapsed: e + 1) - (e / 2 + 1)) < 1e-9)
        // Stopping from full speed coasts to a halt and then holds.
        let s = WaterMotion.driftClock(base: 0, startRate: 1, active: false, elapsed: e)
        #expect(abs(s - e / 2) < 1e-9)
        #expect(WaterMotion.driftClock(base: 0, startRate: 1, active: false, elapsed: 9) == s)
        #expect(WaterMotion.rate(startRate: 0, active: true, elapsed: e) == 1)
        #expect(WaterMotion.rate(startRate: 1, active: false, elapsed: e) == 0)
        #expect(abs(WaterMotion.rate(startRate: 0, active: true, elapsed: e / 2) - 0.5) < 1e-9)
    }
}
