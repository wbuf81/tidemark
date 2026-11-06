import Foundation
import Testing
@testable import TidemarkCore

/// The sky behind the water: which of four bands the clock is in, and the maths of every gentle motion.
@Suite struct SkyTimeTests {
    @Test func dawnIsFiveToEight() {
        #expect(SkyTime.band(hour: 4) == .night)
        #expect(SkyTime.band(hour: 5) == .dawn)
        #expect(SkyTime.band(hour: 7) == .dawn)
        #expect(SkyTime.band(hour: 8) == .day)
    }

    @Test func dayIsEightToFive() {
        #expect(SkyTime.band(hour: 12) == .day)
        #expect(SkyTime.band(hour: 16) == .day)
        #expect(SkyTime.band(hour: 17) == .sunset)
    }

    @Test func sunsetIsFiveToEight() {
        #expect(SkyTime.band(hour: 19) == .sunset)
        #expect(SkyTime.band(hour: 20) == .night)
    }

    @Test func nightRunsThroughMidnight() {
        #expect(SkyTime.band(hour: 23) == .night)
        #expect(SkyTime.band(hour: 0) == .night)
        #expect(SkyTime.band(hour: 3) == .night)
    }

    @Test func anHourOutsideADayWrapsRound() {
        #expect(SkyTime.band(hour: 24) == .night)
        #expect(SkyTime.band(hour: 29) == .dawn)
        #expect(SkyTime.band(hour: -1) == .night)
        #expect(SkyTime.band(hour: -7) == .sunset)
    }

    @Test func everyHourHasABandAndTheDayHasAllFour() {
        let bands = Set((0..<24).map { SkyTime.band(hour: $0) })
        #expect(bands.count == 4)
    }

    @Test func theBandFollowsTheCalendarsHourNotUTC() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 9 * 3600)!
        // 2026-10-21 22:59 UTC is 07:59 at +9 (dawn); a minute later is 08:00 (day).
        let before = Date(timeIntervalSince1970: 1_792_623_540)
        #expect(calendar.component(.hour, from: before) == 7)
        #expect(SkyTime.band(at: before, calendar: calendar) == .dawn)
        #expect(SkyTime.band(at: before.addingTimeInterval(60), calendar: calendar) == .day)
    }

    @Test func starsAtNightAndSunsetOnly() {
        #expect(SkyTime.starCount(.night) == 11)
        #expect(SkyTime.starCount(.sunset) == 3)
        #expect(SkyTime.starCount(.dawn) == 0)
        #expect(SkyTime.starCount(.day) == 0)
    }

    @Test func dawnAndDayAreTheLightBands() {
        #expect(SkyTime.isLight(.dawn))
        #expect(SkyTime.isLight(.day))
        #expect(!SkyTime.isLight(.sunset))
        #expect(!SkyTime.isLight(.night))
    }
}

@Suite struct SkyMotionTests {
    private func near(_ a: Double, _ b: Double, _ tolerance: Double = 1e-9) -> Bool { abs(a - b) < tolerance }

    @Test func swayGoesBetweenItsLimitsSixSecondsEachWay() {
        #expect(near(SkyMotion.sway(time: 0), 0.85))
        #expect(near(SkyMotion.sway(time: 6), 1.3))
        #expect(near(SkyMotion.sway(time: 12), 0.85))
        #expect(near(SkyMotion.sway(time: 3), 1.075))
    }

    @Test func swayStaysInsideItsLimits() {
        for i in 0..<240 {
            let s = SkyMotion.sway(time: Double(i) * 0.37)
            #expect(s >= 0.85 - 1e-9)
            #expect(s <= 1.3 + 1e-9)
        }
    }

    @Test func theHaloBreathesInSizeAndBrightness() {
        let low = SkyMotion.halo(time: 0)
        let high = SkyMotion.halo(time: 6)
        #expect(near(low.scale, 0.92))
        #expect(near(low.opacity, 0.7))
        #expect(near(high.scale, 1.08))
        #expect(near(high.opacity, 1))
    }

    @Test func aStarTwinklesBetweenAQuarterAndFull() {
        #expect(near(SkyMotion.twinkle(time: 0, period: 4, phase: 0), 0.25))
        #expect(near(SkyMotion.twinkle(time: 2, period: 4, phase: 0), 1))
        #expect(near(SkyMotion.twinkle(time: 4, period: 4, phase: 0), 0.25))
    }

    @Test func aStarsPhaseStartsItPartWayThrough() {
        #expect(near(SkyMotion.twinkle(time: 0, period: 4, phase: 0.5), 1))
        #expect(near(SkyMotion.twinkle(time: 0, period: 5, phase: 1), 0.25))
    }

    @Test func aGlitterDashFlickersBetweenATenthAndSevenTenths() {
        #expect(near(SkyMotion.flicker(time: 0, period: 2, phase: 0), 0.1))
        #expect(near(SkyMotion.flicker(time: 1, period: 2, phase: 0), 0.7))
    }

    @Test func theGlintStartsOffTheLeftEdgeInvisible() {
        let g = SkyMotion.glint(time: 0, travel: 134)
        #expect(near(g.x, -12))
        #expect(near(g.opacity, 0))
    }

    @Test func theGlintIsHalfwayAndBrightMidRun() {
        // 0.35 of the 9 s is halfway through its 70% run.
        let g = SkyMotion.glint(time: 0.35 * 9, travel: 134)
        #expect(near(g.x, 61))
        #expect(near(g.opacity, 0.9))
    }

    @Test func theGlintHasFadedAndStoppedAtTheRightEdgeUntilTheNextRun() {
        let g = SkyMotion.glint(time: 0.8 * 9, travel: 134)
        #expect(near(g.x, 134))
        #expect(near(g.opacity, 0))
    }

    @Test func theGlintRunsEveryNineSeconds() {
        let a = SkyMotion.glint(time: 2.5, travel: 134)
        let b = SkyMotion.glint(time: 2.5 + 9, travel: 134)
        #expect(near(a.x, b.x))
        #expect(near(a.opacity, b.opacity))
    }

    @Test func theTopEdgeShimmersAndTheRedGlowBreathes() {
        #expect(near(SkyMotion.brim(time: 0), 0.25))
        #expect(near(SkyMotion.brim(time: 3.2), 0.95))
        #expect(near(SkyMotion.redGlow(time: 0), 0.55))
        #expect(near(SkyMotion.redGlow(time: 4.5), 1))
    }

    @Test func idleWavesDriftOnePeriodPerThirteenAndTwentyOneSeconds() {
        #expect(near(SkyMotion.frontPhase(time: 13), 1))
        #expect(near(SkyMotion.backPhase(time: 21), 1))
        #expect(near(SkyMotion.frontPhase(time: 6.5), 0.5))
    }

    @Test func idleRedrawsAtMostEightTimesASecondAndWorkingFifteen() {
        #expect(near(SkyMotion.frameInterval(working: false), 1.0 / 8))
        #expect(near(SkyMotion.frameInterval(working: true), 1.0 / 15))
    }

    @Test func idleDriftIsMuchSlowerThanWorkingDrift() {
        #expect(SkyMotion.frontPhase(time: 1) < WaterMotion.frontPhase(clock: 1) / 4)
    }

    @Test func idleSwayGivesWayToTheChopAsWorkingEasesIn() {
        #expect(near(SkyMotion.waveHeight(sway: 1.2, chop: 2.0, rate: 0), 1.2))
        #expect(near(SkyMotion.waveHeight(sway: 1.2, chop: 2.0, rate: 1), 2.0))
        #expect(near(SkyMotion.waveHeight(sway: 1.2, chop: 2.0, rate: 0.5), 1.6))
    }

    @Test func aRateOutsideZeroToOneIsHeld() {
        #expect(near(SkyMotion.waveHeight(sway: 1.2, chop: 2.0, rate: 3), 2.0))
        #expect(near(SkyMotion.waveHeight(sway: 1.2, chop: 2.0, rate: -1), 1.2))
    }

    @Test func theCrestGlintWaitsThenRunsEverySevenSeconds() {
        #expect(near(SkyMotion.crestGlint(time: 0).opacity, 0))             // before its first run (1.6 s in)
        #expect(near(SkyMotion.crestGlint(time: 1.6).x, 0))
        let mid = SkyMotion.crestGlint(time: 1.6 + 0.4 * 7)
        #expect(near(mid.opacity, 0.9))
        #expect(mid.x > 0.2 && mid.x < 0.9)
        let end = SkyMotion.crestGlint(time: 1.6 + 0.9 * 7)                 // past 85%: finished and waiting
        #expect(near(end.opacity, 0))
        #expect(near(end.x, 1))
        let again = SkyMotion.crestGlint(time: 1.6 + 7 + 0.4 * 7)
        #expect(near(again.x, mid.x) && near(again.opacity, mid.opacity))
    }

    @Test func theCrestGlintOnlyMovesForward() {
        var last = -1.0
        for i in 0..<60 {
            let x = SkyMotion.crestGlint(time: 1.6 + Double(i) * 0.1).x
            #expect(x >= last - 1e-9)
            last = x
        }
    }

    @Test func aBubbleRisesAndFades() {
        #expect(near(SkyMotion.bubble(time: 0, period: 3, phase: 0).opacity, 0))
        #expect(near(SkyMotion.bubble(time: 0, period: 3, phase: 0).rise, 0))
        #expect(near(SkyMotion.bubble(time: 0.45, period: 3, phase: 0).opacity, 0.75))      // 15%
        #expect(near(SkyMotion.bubble(time: 2.55, period: 3, phase: 0).opacity, 0.5))       // 85%
        let end = SkyMotion.bubble(time: 2.999, period: 3, phase: 0)
        #expect(end.rise > 0.99 && end.opacity < 0.01)
        let mid = SkyMotion.bubble(time: 1.5, period: 3, phase: 0)
        #expect(mid.rise > 0.1 && mid.rise < 0.5)     // speeds up: less than halfway at half the time
    }

    @Test func aBubblePhaseStartsItPartWayUp() {
        let a = SkyMotion.bubble(time: 0, period: 3, phase: 0.5)
        let b = SkyMotion.bubble(time: 1.5, period: 3, phase: 0)
        #expect(near(a.rise, b.rise) && near(a.opacity, b.opacity))
    }

    @Test func theStillFrameCatchesTheGlintMidRun() {
        let g = SkyMotion.glint(time: SkyMotion.stillTime, travel: 134)
        #expect(g.opacity > 0.5)
    }
}

@Suite struct SkyLayoutTests {
    @Test func starsAreAsManyAsAskedAndInsideTheTopOfTheCard() {
        let stars = SkyMotion.stars(plan: "personal", count: 11, width: 120)
        #expect(stars.count == 11)
        for s in stars {
            #expect(s.x >= 6)
            #expect(s.x <= 120 - 28)
            #expect(s.y >= 3)
            #expect(s.y <= 33)
            #expect(s.radius >= 0.45)
            #expect(s.radius <= 1.05)
            #expect(s.period >= 2.5)
            #expect(s.period <= 5.5)
            #expect(s.phase >= 0)
            #expect(s.phase < 1)
        }
    }

    @Test func starsStayWhereTheyAreFromOneDrawToTheNext() {
        let a = SkyMotion.stars(plan: "personal", count: 11, width: 120)
        let b = SkyMotion.stars(plan: "personal", count: 11, width: 120)
        #expect(a == b)
    }

    @Test func eachPlanHasItsOwnStars() {
        let a = SkyMotion.stars(plan: "personal", count: 11, width: 120)
        let b = SkyMotion.stars(plan: "harbor", count: 11, width: 120)
        #expect(a != b)
    }

    @Test func noStarsWhenNoneAreAsked() {
        #expect(SkyMotion.stars(plan: "personal", count: 0, width: 120).isEmpty)
    }

    @Test func theGlitterStartsThreePointsUnderTheWords() {
        // The bar's words reach 59 pt down: the path begins at 62.
        #expect(SkyMotion.glitterTop(wordsBottom: 59) == 62)
    }

    @Test func glitterDashesStayInTheOpenWaterAndBelowTheSurface() {
        let dashes = SkyMotion.glitter(plan: "personal", orbX: 105, top: 62, surface: 34, height: 82)
        #expect(dashes.count > 4)
        for d in dashes {
            #expect(d.y >= 61)
            #expect(d.y <= 82)
        }
    }

    @Test func glitterBeginsBelowTheSurfaceWhenTheWaterIsLow() {
        // Water at 15% of 82 pt: its surface is at 70; the dashes start 3 pt under that.
        let dashes = SkyMotion.glitter(plan: "personal", orbX: 105, top: 62, surface: 70, height: 82)
        for d in dashes { #expect(d.y >= 72) }
    }

    @Test func noGlitterWhenTheWordsReachTheFloor() {
        #expect(SkyMotion.glitter(plan: "personal", orbX: 105, top: 90, surface: 34, height: 82).isEmpty)
    }

    @Test func glitterGetsWiderTheDeeperItIs() {
        let dashes = SkyMotion.glitter(plan: "harbor", orbX: 105, top: 40, surface: 10, height: 140)
        let third = dashes.count / 3
        let shallow = dashes.prefix(third).map(\.width).reduce(0, +) / Double(third)
        let deep = dashes.suffix(third).map(\.width).reduce(0, +) / Double(third)
        #expect(deep > shallow * 1.5)
    }

    @Test func glitterCentresOnTheSunOrMoonWithAJitter() {
        let dashes = SkyMotion.glitter(plan: "personal", orbX: 105, top: 62, surface: 34, height: 82)
        for d in dashes {
            #expect(abs(d.x - 105) <= 3.5)
            #expect(d.period >= 1.2)
            #expect(d.period <= 2.8)
        }
    }

    @Test func glitterIsTheSameEveryDraw() {
        let a = SkyMotion.glitter(plan: "personal", orbX: 105, top: 62, surface: 34, height: 82)
        let b = SkyMotion.glitter(plan: "personal", orbX: 105, top: 62, surface: 34, height: 82)
        #expect(a == b)
    }
}
