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

    /// The side strip stacks the same cards as wide as itself: the bar's full card from 100 pt, the compact one under.
    @Test func theStripsCardsAreFullFromAHundredPointsAndCompactUnder() {
        #expect(!WaterLayout.isCompact(cardWidth: WidgetSizing.clampStrip(112)))
        #expect(WaterLayout.isCompact(cardWidth: WidgetSizing.clampStrip(64)))
        #expect(WidgetSizing.stripSize(width: 99) == .narrow)
        #expect(WidgetSizing.stripSize(width: 100) == .wide)
        #expect(WaterLayout.stripCardHeight(compact: false) == 82)
        #expect(WaterLayout.stripCardHeight(compact: true) == 74)
        // The strip's cards keep everything their height needs: the full card its bottom row, the compact its other line.
        #expect(WaterLayout.fit(room: WaterLayout.stripCardHeight(compact: false), compact: false).bottomRow)
        #expect(WaterLayout.fit(room: WaterLayout.stripCardHeight(compact: true), compact: true).otherLine)
    }

    @Test func theStripsWeekResetIsTheDayOnly() {
        #expect(!WaterLayout.dayOnly(bigPercent: 34))
        #expect(WaterLayout.dayOnly(bigPercent: 34, strip: true))
        #expect(WaterLayout.dayOnly(bigPercent: 100, strip: false))
    }

    @Test func theFullCardAtTodaysHeight() {
        let fit = WaterLayout.fit(room: 82, compact: false)
        #expect(fit.bottomRow && fit.rightReset && fit.otherLine)
        #expect(fit.bigSize == 24)
    }

    @Test func shorterDropsTheBottomRowFirstThenTheRightBlocksReset() {
        let a = WaterLayout.fit(room: 71, compact: false)
        #expect(!a.bottomRow && a.rightReset)
        let b = WaterLayout.fit(room: 52, compact: false)
        #expect(!b.bottomRow && !b.rightReset)
        #expect(b.bigSize == 20)
    }

    @Test func theDocksRooms() {
        #expect(WaterLayout.fit(room: 73.5, compact: false).bottomRow)
        #expect(!WaterLayout.fit(room: 70.7, compact: false).bottomRow)
        #expect(WaterLayout.fit(room: 66.7, compact: false).rightReset)
    }

    @Test func contentFitsTheCard() {
        for room in stride(from: 50.0, through: 130, by: 1) {
            for compact in [false, true] {
                #expect(WaterLayout.fit(room: room, compact: compact).contentHeight(compact: compact) <= room)
            }
        }
    }

    @Test func compactCardsHaveNoResetsAndDropTheOtherLimitLineWhenShort() {
        let tall = WaterLayout.fit(room: 82, compact: true)
        #expect(!tall.bottomRow && !tall.rightReset && tall.otherLine)
        #expect(!WaterLayout.fit(room: 55, compact: true).otherLine)
    }

    @Test func theSurfaceSpansTheWholeCard() {
        #expect(WaterLayout.surface(height: 82, used: 0) == 82)
        // Full: past the top edge, so no gap shows between the waves.
        #expect(WaterLayout.surface(height: 82, used: 100) == -WaterLayout.fullBleed)
        #expect(WaterLayout.surface(height: 82, used: 140) == -WaterLayout.fullBleed)
        #expect(abs(WaterLayout.surface(height: 80, used: 50) - (40 - WaterLayout.fullBleed / 2)) < 1e-9)
    }

    @Test func theWaterShowsTheChosenLimit() {
        #expect(WaterLayout.waterLevel(shows: .week, five: 34, week: 58) == 58)
        #expect(WaterLayout.waterLevel(shows: .fiveHours, five: 34, week: 58) == 34)
        // A week that is out fills the card whichever limit the water shows.
        #expect(WaterLayout.waterLevel(shows: .fiveHours, five: 34, week: 100) == 100)
        #expect(WaterLayout.waterLevel(shows: .week, five: 34, week: 100) == 100)
    }

    @Test func theLimitChoices() {
        #expect(WidgetLimit.fiveHours.other == .week && WidgetLimit.week.other == .fiveHours)
        #expect(WidgetLimit.allCases.map(\.label) == ["5 hours", "Week"])
        #expect(WidgetLimit.allCases.map(\.rawValue) == ["fiveHours", "week"])
        #expect(WaterLayout.label(.fiveHours) == "5h" && WaterLayout.label(.week) == "7d")
    }

    @Test func threeDigitsDropTheResetToItsDay() {
        #expect(!WaterLayout.dayOnly(bigPercent: 99))
        #expect(WaterLayout.dayOnly(bigPercent: 100))
    }

    @Test func theBigNumberReadsOutOnlyWhenItIsTheFiveHoursAndTheWeekIsOut() {
        #expect(WaterLayout.bigReadsOut(big: .fiveHours, weekOut: true))
        #expect(!WaterLayout.bigReadsOut(big: .week, weekOut: true))
        #expect(!WaterLayout.bigReadsOut(big: .fiveHours, weekOut: false))
    }

    @Test func weekResetLinesAndWhereTheyGo() {
        let reset = local(2026, 10, 9, 4)
        let note = "↺ 4:20pm"
        #expect(WaterLayout.weekReset(reset: reset, now: designNow, formatting: fmt, dayOnly: false) == "↺ Fri 4 AM")
        #expect(WaterLayout.weekReset(reset: reset, now: designNow, formatting: fmt, dayOnly: true) == "↺ Fri")
        #expect(WaterLayout.weekReset(reset: nil, now: designNow, formatting: fmt, dayOnly: false) == nil)
        // Big = 5 hours: the 5-hour reset under, the week's on the right.
        #expect(WaterLayout.bottomRow(big: .fiveHours, weekOut: false, fiveNote: note, weekReset: reset, now: designNow, formatting: fmt) == "5h ↺ 4:20pm")
        #expect(WaterLayout.rightReset(big: .fiveHours, fiveNote: note, weekReset: reset, now: designNow, formatting: fmt, dayOnly: false) == "↺ Fri 4 AM")
        #expect(WaterLayout.rightReset(big: .fiveHours, fiveNote: note, weekReset: reset, now: designNow, formatting: fmt, dayOnly: true) == "↺ Fri")
        // Big = week: the week's reset under, the 5-hour reset on the right.
        #expect(WaterLayout.bottomRow(big: .week, weekOut: false, fiveNote: note, weekReset: reset, now: designNow, formatting: fmt) == "7d ↺ Fri 4 AM")
        #expect(WaterLayout.rightReset(big: .week, fiveNote: note, weekReset: reset, now: designNow, formatting: fmt, dayOnly: true) == note)
        // A week that is out has no bottom row; a week not started has no week reset.
        #expect(WaterLayout.bottomRow(big: .fiveHours, weekOut: true, fiveNote: note, weekReset: reset, now: designNow, formatting: fmt) == nil)
        #expect(WaterLayout.bottomRow(big: .week, weekOut: false, fiveNote: note, weekReset: nil, now: designNow, formatting: fmt) == nil)
    }

    @Test func raysFollowTheCardWidthAndDepth() {
        #expect(WaterLayout.rayCount(width: 120, depth: 20) == 2)
        #expect(WaterLayout.rayCount(width: 248, depth: 20) == 3)
        #expect(WaterLayout.rayCount(width: 248, depth: 50) == 5)
        #expect(WaterLayout.rayCount(width: 30, depth: 20) == 2)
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

    // MARK: Choppy water while Claude Code works

    @Test func theChopSwingsBetweenTheLowAndHighMultiplierEveryCycle() {
        let c = WaterMotion.chopCycle
        #expect(abs(WaterMotion.chop(clock: 0) - 0.9) < 1e-9)
        #expect(abs(WaterMotion.chop(clock: c / 2) - 2.4) < 1e-9)
        #expect(abs(WaterMotion.chop(clock: c) - 0.9) < 1e-9)
        #expect(abs(WaterMotion.chop(clock: 5 * c + c / 2) - 2.4) < 1e-9)
        let samples = stride(from: 0.0, through: 2 * c, by: 0.01).map { WaterMotion.chop(clock: $0) }
        #expect(samples.min()! >= 0.9 - 1e-9)
        #expect(samples.max()! <= 2.4 + 1e-9)
        // Ease in and out: the swing is slow at each end and fastest in the middle.
        let nearEnd = WaterMotion.chop(clock: 0.05) - WaterMotion.chop(clock: 0)
        let middle = WaterMotion.chop(clock: c / 4 + 0.025) - WaterMotion.chop(clock: c / 4 - 0.025)
        #expect(nearEnd < middle / 4)
    }

    @Test func theChopTimingsAreTheBriefs() {
        #expect(WaterMotion.chopCycle == 2.2)
        #expect(WaterMotion.chopLow == 0.9 && WaterMotion.chopHigh == 2.4)
        #expect(WaterMotion.workingFrontPeriod == 2.2)
        #expect(WaterMotion.workingBackPeriod == 3.4)
    }

    @Test func theAmplitudeBlendsFromRestToTheChopWithTheDriftRate() {
        // Still water (rate 0) is exactly today's: no change to the amplitude, whatever the clock says.
        for clock in [0.0, 0.3, 1.1, 7.7] { #expect(WaterMotion.amplitudeFactor(clock: clock, rate: 0) == 1) }
        // Full rate is the chop itself.
        #expect(abs(WaterMotion.amplitudeFactor(clock: 1.1, rate: 1) - 2.4) < 1e-9)
        #expect(abs(WaterMotion.amplitudeFactor(clock: 0, rate: 1) - 0.9) < 1e-9)
        // Half way through the ease it is half way between.
        #expect(abs(WaterMotion.amplitudeFactor(clock: 1.1, rate: 0.5) - 1.7) < 1e-9)
    }

    @Test func theWavesDriftOnePeriodPerWorkingPeriodAtFullSpeed() {
        // The drift clock runs one second per second at full speed.
        #expect(abs(WaterMotion.frontPhase(clock: 2.2) - 1) < 1e-9)
        #expect(abs(WaterMotion.backPhase(clock: 3.4) - 1) < 1e-9)
        #expect(WaterMotion.frontPhase(clock: 0) == 0 && WaterMotion.backPhase(clock: 0) == 0)
        // And the glide is continuous: a held clock holds the phase.
        let held = WaterMotion.driftClock(base: 0, startRate: 1, active: false, elapsed: 9)
        #expect(WaterMotion.frontPhase(clock: held) == WaterMotion.frontPhase(clock: held))
        #expect(abs(WaterMotion.frontPhase(clock: held) - held / 2.2) < 1e-9)
    }

    @Test func theNotchGlassBobsOnePointOnTheSameCycle() {
        #expect(WaterMotion.notchBob(time: 0) == 0)
        #expect(abs(WaterMotion.notchBob(time: WaterMotion.chopCycle / 4) - WaterMotion.notchBobRange) < 1e-9)
        #expect(abs(WaterMotion.notchBob(time: 3 * WaterMotion.chopCycle / 4) + WaterMotion.notchBobRange) < 1e-9)
        #expect(abs(WaterMotion.notchBob(time: WaterMotion.chopCycle)) < 1e-9)
        #expect(WaterMotion.notchBobRange == 1.0)
    }

    // MARK: One still frame of the working motion (for renders)

    @Test func aWorkingFrameBeforeItStartsIsStill() {
        #expect(WaterMotion.workingFrame(elapsed: 0) == .init(clock: 0, rate: 0, time: 0))
        #expect(WaterMotion.workingFrame(elapsed: -2).rate == 0)
    }

    @Test func aWorkingFrameEasesInThenRunsAtFullSpeed() {
        let e = WaterMotion.easeDuration
        let ease = WaterMotion.workingFrame(elapsed: e)
        #expect(ease.rate == 1 && abs(ease.clock - e / 2) < 1e-9)
        let later = WaterMotion.workingFrame(elapsed: e + 1.5)
        #expect(later.rate == 1 && abs(later.clock - (e / 2 + 1.5)) < 1e-9 && later.time == e + 1.5)
        #expect(abs(WaterMotion.workingFrame(elapsed: e / 2).rate - 0.5) < 1e-9)
    }

    @Test func aWorkingFrameAfterItStopsCoastsToAHalt() {
        let e = WaterMotion.easeDuration
        let atStop = WaterMotion.workingFrame(elapsed: 3, stopAfter: 3)
        #expect(atStop.rate == 1)
        let half = WaterMotion.workingFrame(elapsed: 3 + e / 2, stopAfter: 3)
        #expect(abs(half.rate - 0.5) < 1e-9)
        let done = WaterMotion.workingFrame(elapsed: 3 + e + 4, stopAfter: 3)
        #expect(done.rate == 0)
        #expect(abs(done.clock - (atStop.clock + e / 2)) < 1e-9)
        // Still before the stop point behaves as if it never stops.
        #expect(WaterMotion.workingFrame(elapsed: 2, stopAfter: 3) == WaterMotion.workingFrame(elapsed: 2))
    }

    @Test func aStoppedWorkingFramesWavesAreBackToTheirRestingHeight() {
        let done = WaterMotion.workingFrame(elapsed: 10, stopAfter: 3)
        #expect(WaterMotion.amplitudeFactor(clock: done.clock, rate: done.rate) == 1)
    }
}

@Suite struct PaceMarkTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private func after(_ hours: Double) -> Date { now.addingTimeInterval(hours * 3600) }

    @Test func theChoicesAndTheirWords() {
        #expect(PaceMark.allCases.map(\.rawValue) == ["edges", "line", "ghost", "off"])
        #expect(PaceMark.allCases.map(\.label) == ["Edges", "Dotted line", "Ghost tide", "Off"])
    }

    @Test func halfwayThroughTheWeekIsHalfwayUp() {
        let half = PaceMarkLayout.evenPace(shows: .week, weekReset: after(84), fiveReset: nil, now: now)
        #expect(half == 50)
        let late = PaceMarkLayout.evenPace(shows: .week, weekReset: after(42), fiveReset: nil, now: now)
        #expect(late == 75)
    }

    @Test func theFiveHoursWaterUsesTheFiveHourWindow() {
        let pace = PaceMarkLayout.evenPace(shows: .fiveHours, weekReset: after(84), fiveReset: after(1.25), now: now)
        #expect(pace == 75)
        #expect(PaceMarkLayout.evenPace(shows: .fiveHours, weekReset: after(84), fiveReset: nil, now: now) == nil)
        #expect(PaceMarkLayout.evenPace(shows: .week, weekReset: nil, fiveReset: after(1), now: now) == nil)
    }

    @Test func aResetNotAfterNowHasNoPace() {
        #expect(PaceMarkLayout.evenPace(shows: .week, weekReset: now, fiveReset: nil, now: now) == nil)
        #expect(PaceMarkLayout.evenPace(shows: .week, weekReset: after(-3), fiveReset: nil, now: now) == nil)
    }

    @Test func aResetFurtherThanOneWindowClampsToTheFoot() {
        #expect(PaceMarkLayout.evenPace(shows: .week, weekReset: after(300), fiveReset: nil, now: now) == 0)
        #expect(PaceMarkLayout.evenPace(shows: .fiveHours, weekReset: nil, fiveReset: after(9), now: now) == 0)
    }

    @Test func theMarkShowsOnlyForAnOpenStyleOnAFreshReadingWithRoomInTheWater() {
        for style in [PaceMark.edges, .line, .ghost] {
            #expect(PaceMarkLayout.visible(style: style, level: 58, old: false, evenPace: 78))
            #expect(!PaceMarkLayout.visible(style: style, level: 58, old: true, evenPace: 78))
            #expect(!PaceMarkLayout.visible(style: style, level: 58, old: false, evenPace: nil))
            #expect(!PaceMarkLayout.visible(style: style, level: 99.5, old: false, evenPace: 78))
            #expect(!PaceMarkLayout.visible(style: style, level: 100, old: false, evenPace: 78))
            #expect(PaceMarkLayout.visible(style: style, level: 99.4, old: false, evenPace: 78))
        }
        #expect(!PaceMarkLayout.visible(style: .off, level: 58, old: false, evenPace: 78))
    }

    @Test func theMarkSitsWhereTheSameWaterWould() {
        for pace in [0.0, 12, 57, 58, 78, 100] {
            #expect(PaceMarkLayout.y(height: 82, evenPace: pace) == WaterLayout.surface(height: 82, used: pace))
        }
        #expect(abs(PaceMarkLayout.y(height: 80, evenPace: 50) - 38) < 1e-9)
    }

    @Test func theEdgeCurvesInOnlyNearTheRoundedCorners() {
        #expect(PaceMarkLayout.edgeInset(y: 41, height: 82, radius: 16) == 0)
        #expect(PaceMarkLayout.edgeInset(y: 16, height: 82, radius: 16) == 0)
        #expect(PaceMarkLayout.edgeInset(y: 66, height: 82, radius: 16) == 0)
        #expect(PaceMarkLayout.edgeInset(y: 0, height: 82, radius: 16) == 16)
        #expect(PaceMarkLayout.edgeInset(y: 82, height: 82, radius: 16) == 16)
        let near = PaceMarkLayout.edgeInset(y: 4, height: 82, radius: 16)
        #expect(abs(near - 5.417) < 0.01)
        // The same distance from the foot gives the same inset.
        #expect(PaceMarkLayout.edgeInset(y: 78, height: 82, radius: 16) == near)
        // The details header has no corners.
        #expect(PaceMarkLayout.edgeInset(y: 2, height: 132, radius: 0) == 0)
    }

    @Test func theCardSaysTheEvenPaceInWords() {
        #expect(PaceMarkLayout.words(evenPace: 78) == "Even pace: 78% by now.")
        #expect(PaceMarkLayout.words(evenPace: 77.6) == "Even pace: 78% by now.")
        #expect(PaceMarkLayout.words(evenPace: 0) == "Even pace: 0% by now.")
    }
}
