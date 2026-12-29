import Foundation
import Testing
@testable import TidemarkCore

@Suite struct WidgetThemeTests {
    private static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "America/New_York")!; return c
    }()
    private let formatting = Formatting(calendar: calendar, twentyFourHour: false)
    /// Wednesday 21 Oct 2026, 4 PM.
    private let now = calendar.date(from: DateComponents(year: 2026, month: 10, day: 21, hour: 16))!
    private func after(_ hours: Double) -> Date { now.addingTimeInterval(hours * 3600) }

    private func card(week: Double, five: Double = 20, weekReset: Date?, fiveReset: Date? = nil, runsOut: Date? = nil, old: Bool = false) -> WeekFirstCard {
        WeekFirstCard.make(week: week, five: five, weekReset: weekReset, fiveReset: fiveReset, runsOut: runsOut, hotFrom: 80,
                           old: old, now: now, formatting: formatting)
    }

    @Test func rawValuesAreWhatSettingsSave() {
        #expect(WidgetTheme.allCases.map(\.rawValue) == ["water", "tokyo", "orbit", "nebula", "drive", "blocks"])
        #expect(WidgetTheme.allCases.map(\.label) == ["Water", "Tokyo 99", "Low orbit", "Nebula", "Night drive", "Falling blocks"])
        #expect(CardLayout.allCases.map(\.rawValue) == ["classic", "weekFirst"])
    }

    @Test func weekFirstIsAlwaysAboutTheWeek() {
        let first = CardLayout.weekFirst.limits(big: .fiveHours, shows: .fiveHours)
        #expect(first.big == .week && first.shows == .week)
        let classic = CardLayout.classic.limits(big: .fiveHours, shows: .week)
        #expect(classic.big == .fiveHours && classic.shows == .week)
    }

    @Test func theVerdictIsTheGapToEvenPace() {
        // Half the week gone.
        #expect(card(week: 30, weekReset: after(84)).verdict == "20% spare")
        #expect(card(week: 30, weekReset: after(84)).tone == .good)
        #expect(card(week: 65, weekReset: after(84)).verdict == "15% over")
        #expect(card(week: 50.2, weekReset: after(84)).verdict == "On pace")
        #expect(card(week: 0, weekReset: nil).verdict == "Not started")
        #expect(card(week: 0, weekReset: nil).when == nil)
    }

    @Test func aWeekThatWontLastSaysWhenItRunsOut() {
        let c = card(week: 81, weekReset: after(89), runsOut: after(18))
        #expect(c.when == "Out Thu 10am" && c.whenTone == .warn && c.tone == .warn)
        #expect(card(week: 81, weekReset: after(36)).when == "↺ Fri 4am")
    }

    @Test func aWeekThatIsOutSaysWhenItIsBack() {
        let c = card(week: 100, five: 90, weekReset: after(89))
        #expect(c.isOut && c.big == "Out" && c.verdict == "Week gone" && c.back == "Back Sun 9am" && c.five == nil)
    }

    @Test func theFiveHoursShowTheirResetOnceNearlyFull() {
        #expect(card(week: 40, five: 79, weekReset: after(84), fiveReset: after(2)).five == .init(fraction: 0.79, text: "79%", hot: false))
        #expect(card(week: 40, five: 80, weekReset: after(84), fiveReset: after(2)).five == .init(fraction: 0.8, text: "↺ 6pm", hot: true))
        #expect(card(week: 40, five: 100, weekReset: after(84), fiveReset: nil).five?.text == "100%")
    }

    @Test func anOldReadingGivesNoVerdict() {
        let c = card(week: 81, five: 90, weekReset: after(36), fiveReset: after(1), runsOut: after(10), old: true)
        #expect(c.verdict == nil && c.when == "↺ Fri 4am" && c.whenTone == .plain && c.five?.hot == false)
    }

    @Test func cardTimesStayShort() {
        #expect(formatting.cardTime(after(2.0 + 5.0 / 60), now: now) == "6:05pm")
        #expect(formatting.cardTime(after(36), now: now) == "Fri 4am")
        #expect(formatting.cardTime(after(24 * 6), now: now) == "27 Oct")
        #expect([2.0, 36.0, 144.0].map { formatting.cardDay(after($0), now: now) } == ["6pm", "Fri", "27 Oct"])
        #expect(Formatting(calendar: Self.calendar, twentyFourHour: true).cardTime(after(36), now: now) == "Fri 04:00")
    }

    @Test func theTagFollowsTheAdvice() {
        func tag(_ org: String, plans: Int = 2, on: String? = "a", advised: String? = nil, best: String? = nil) -> CardTag? {
            CardTag.of(org: org, plans: plans, claudeCodeOrg: on, advised: advised, best: best)
        }
        #expect(tag("b", advised: "b", best: "b") == .switchTo && tag("a", advised: "b", best: "b") == nil)
        #expect(tag("a", best: "a") == .using && tag("b", best: "a") == nil)
        // The other plan is better but the advice is still being held back: neither card claims anything.
        #expect(tag("a", best: "b") == nil && tag("b", best: "b") == nil)
        #expect(tag("a", best: nil) == nil)
        #expect(tag("a", plans: 1, best: "a") == nil && tag("a", on: nil, best: "a") == nil)
    }

    @Test func aShortCardDropsTheFiveHourRow() {
        #expect(WeekFirstCard.fit(room: 82) == .init(fiveRow: true, bigSize: 25))
        #expect(WeekFirstCard.fit(room: 60) == .init(fiveRow: false, bigSize: 24))
        #expect(WeekFirstCard.fit(room: 44) == .init(fiveRow: false, bigSize: 18))
    }

    @Test func workingRunsASceneFasterWithoutAJump() {
        let rest = SceneMotion.phase(time: 1000, clock: 0, idle: true)
        #expect(rest == 1000)
        #expect(SceneMotion.phase(time: 1001, clock: 1, idle: true) - rest == SceneMotion.workingSpeed)
        #expect(SceneMotion.phase(time: 1001, clock: 1, idle: false) - SceneMotion.stillPhase == SceneMotion.workingSpeed)
        #expect(SceneMotion.phase(time: nil, clock: 0, idle: true) == SceneMotion.stillPhase)
        #expect(SceneMotion.phase(time: 86_400 * 9000 + 5, clock: 0, idle: true) == 5)
    }

    @Test func aScenesLevelAgreesWithThePaceMark() {
        for height in [44.0, 74, 82, 132] {
            for used in [0.0, 38, 81, 100] {
                let y = SceneMotion.level(cardHeight: height, used: used) * height / SceneMotion.height
                #expect(abs(y - PaceMarkLayout.y(height: height, evenPace: used)) < 1e-9)
            }
        }
    }

    @Test func noiseStaysInRangeAndRepeats() {
        for i in 0..<500 {
            let n = SceneMotion.noise(Double(i) * 1.7)
            #expect(n >= 0 && n < 1 && n == SceneMotion.noise(Double(i) * 1.7))
        }
    }
}
