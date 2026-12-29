import Testing
import Foundation
@testable import TidemarkCore

/// The Usage page under the sky: the used series and even pace, the chart's words, the one-line verdicts, the tide
/// explainer, the Pace card and the Busiest hours card.
@Suite struct UsageTideSuite {
    static let now = local(2026, 10, 7, 11, 32)
    static let reset = local(2026, 10, 11, 9)

    /// Harbor Labs: 81% used on Wednesday morning, empties Thursday evening, back Sunday 9 AM.
    static var harbor: (reading: Reading, history: [Reading], forecast: WeekForecast?) {
        let r = reading(org: "harbor", week: 81, weekResetsAt: reset, at: now)
        let history = [reading(org: "harbor", week: 40, weekResetsAt: reset, at: local(2026, 10, 4, 10))]
        return (r, history, Pace.forecast(r, history: history, now: now, calendar: newYork))
    }

    /// Personal: 40% used with half the week gone: it lasts, with about 20% spare.
    static var personal: (reading: Reading, history: [Reading], forecast: WeekForecast?) {
        let reset = now.addingTimeInterval(84 * 3600)
        let r = reading(week: 40, weekResetsAt: reset, at: now)
        return (r, [], Pace.forecast(r, history: [], now: now, calendar: newYork))
    }

    static func harborSeries() throws -> TideSeries {
        let h = harbor
        let chart = try #require(LeftChart.make(reading: h.reading, history: h.history, now: now, calendar: newYork))
        return TideSeries.make(chart: chart, formatting: fmt)
    }

    // MARK: The series

    @Test func theWaterIsWhatIsUsedNotWhatIsLeft() throws {
        let h = Self.harbor
        let chart = try #require(LeftChart.make(reading: h.reading, history: h.history, now: Self.now, calendar: newYork))
        let series = TideSeries.make(chart: chart, formatting: fmt)
        #expect(series.used.count == chart.left.count)
        #expect(series.used.first == ChartPoint(x: 0, y: 0))
        for (used, left) in zip(series.used, chart.left) {
            #expect(near(used.x, left.x, 1e-9))
            #expect(near(used.y, 1 - left.y, 1e-9))
        }
        let nowPoint = try #require(series.now)
        #expect(near(nowPoint.y, 0.81, 1e-9))
        #expect(series.used.last == nowPoint)
    }

    @Test func aWeekThatRunsOutForecastsToFullAndLocks() throws {
        let series = try Self.harborSeries()
        let end = try #require(series.forecastEnd)
        #expect(end.y == 1)
        #expect(series.lockedFrom == end.x)
        let hoursIn = Self.reset.addingTimeInterval(-59.4 * 3600).timeIntervalSince(series.start) / 3600
        #expect(near(end.x * 168, hoursIn, 0.3))
    }

    @Test func aWeekThatLastsForecastsToTheResetAndDoesNotLock() throws {
        let p = Self.personal
        let chart = try #require(LeftChart.make(reading: p.reading, history: p.history, now: Self.now, calendar: newYork))
        let series = TideSeries.make(chart: chart, formatting: fmt)
        let end = try #require(series.forecastEnd)
        #expect(end.x == 1)
        #expect(near(end.y, 0.8, 0.01))
        #expect(series.lockedFrom == nil)
    }

    @Test func theEvenPaceIsADiagonalFromNothingToAllAtTheReset() throws {
        let series = try Self.harborSeries()
        let even = try #require(series.evenPace)
        #expect(even.from == ChartPoint(x: 0, y: 0))
        #expect(even.to == ChartPoint(x: 1, y: 1))
    }

    @Test func marksAreTheWeeksMidnightsWithTodayNamed() throws {
        let series = try Self.harborSeries()
        #expect(series.marks.map(\.label) == ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"])
        #expect(series.marks.first?.x == 0)
        #expect(near(series.marks[1].x, 15.0 / 168, 1e-9))
        #expect(series.marks.filter(\.isToday).map(\.label) == ["Wed"])
    }

    @Test func aForecastSaysWhetherItFillsBeforeTheReset() {
        #expect(Self.harbor.forecast?.fillsBeforeReset == true)
        #expect(Self.personal.forecast?.fillsBeforeReset == false)
    }

    @Test func aWeekStartingLateInTheDayDoesNotCrowdItsFirstTwoLabels() {
        // Thu 9 PM to Thu 9 PM: Friday's midnight is 3 hours in, so "Thu" and "Fri" would print on top of each other.
        let start = local(2026, 10, 15, 21)
        let marks = TideSeries.dayMarks(start: start, reset: start.addingTimeInterval(168 * 3600), now: nil, formatting: fmt)
        #expect(marks.map(\.label) == ["Fri", "Sat", "Sun", "Mon", "Tue", "Wed", "Thu"])
        #expect(marks.first?.x ?? 0 > 0)
    }

    @Test func lastWeekHasNoNowNoForecastButTheSameDiagonal() throws {
        let h = Self.harbor
        let prior = Self.reset.addingTimeInterval(-Pace.window)
        let history = [reading(org: "harbor", week: 30, weekResetsAt: prior, at: prior.addingTimeInterval(-3 * 86_400)),
                       reading(org: "harbor", week: 70, weekResetsAt: prior, at: prior.addingTimeInterval(-3600))]
        let chart = try #require(LeftChart.lastWeek(reading: h.reading, history: history, calendar: newYork))
        let series = TideSeries.make(chart: chart, formatting: fmt)
        #expect(series.now == nil)
        #expect(series.forecastEnd == nil)
        #expect(series.evenPace != nil)
        #expect(series.marks.filter(\.isToday).isEmpty)
    }

    @Test func aModelLimitIsACapSoItHasNoEvenPace() throws {
        let h = Self.harbor
        let r = reading(org: "harbor", week: 81, weekResetsAt: Self.reset, at: Self.now, scoped: ["Fable": 31])
        let detail = try #require(LimitDetails.make(LimitID(org: "harbor", kind: .model("Fable")), reading: r, history: h.history,
                                                    now: Self.now, calendar: newYork))
        let series = TideSeries.make(detail: detail, now: Self.now, formatting: fmt)
        #expect(series.evenPace == nil)
        #expect(near(try #require(series.now).y, 0.31, 1e-9))
        #expect(series.marks.count == 8)
    }

    @Test func aFiveHourWindowMarksItsHours() throws {
        let r = reading(week: 10, weekResetsAt: Self.reset, session: 62, sessionResetsAt: local(2026, 10, 7, 14, 20), at: Self.now)
        let detail = try #require(LimitDetails.make(LimitID(org: "personal", kind: .session), reading: r, history: [],
                                                    now: Self.now, calendar: newYork))
        let series = TideSeries.make(detail: detail, now: Self.now, formatting: fmt)
        #expect(series.evenPace == nil)
        #expect(series.marks.map(\.label) == ["10 AM", "11 AM", "12 PM", "1 PM", "2 PM"])
        #expect(series.marks.allSatisfy { !$0.isToday })
    }

    // MARK: The chart's words

    @Test func labelsNameNowTheFullTimeAndTheLock() throws {
        let series = try Self.harborSeries()
        let labels = TideLabels.make(series, name: "Harbor Labs", window: "this week", now: Self.now, formatting: fmt)
        #expect(labels.now == "Now · 81% used")
        #expect(labels.end == "Full Thu 9:36 PM")
        #expect(labels.endIsFull)
        #expect(labels.lockedHours == "59 h")
        #expect(labels.voiceOver == "Harbor Labs this week: 81% used now, full Thursday 9:36 PM if the pace holds, locked 59 h until Sunday 9 AM.")
    }

    @Test func labelsForAWeekThatLastsSayHowMuchIsSpare() throws {
        let p = Self.personal
        let chart = try #require(LeftChart.make(reading: p.reading, history: p.history, now: Self.now, calendar: newYork))
        let labels = TideLabels.make(TideSeries.make(chart: chart, formatting: fmt), name: "Personal", window: "this week",
                                     now: Self.now, formatting: fmt)
        #expect(labels.end == "~20% spare")
        #expect(!labels.endIsFull)
        #expect(labels.lockedHours == nil)
        #expect(labels.voiceOver.hasPrefix("Personal this week: 40% used now, about 20% spare at the reset"))
    }

    // MARK: One-line verdicts

    @Test func theEarlyVerdictNamesTheFullTimeAndHowEarly() {
        let h = Self.harbor
        let v = PlanVerdict.short(reading: h.reading, forecast: h.forecast, state: .runsOutEarly, readAt: Self.now, stale: false,
                                  now: Self.now, formatting: fmt)
        #expect(v.head == "Full Thu 9:36 PM")
        #expect(v.tail == ", 59 h early")
        #expect(v.tone == .alert)
        #expect(v.text == "Full Thu 9:36 PM, 59 h early")
    }

    @Test func theFineVerdictSaysWhereItLastsAndTheSpare() {
        let p = Self.personal
        let v = PlanVerdict.short(reading: p.reading, forecast: p.forecast, state: .fine, readAt: Self.now, stale: false,
                                  now: Self.now, formatting: fmt)
        #expect(v.head == "Lasts to Sat 11:32 PM")
        #expect(v.tail == ", 20% spare")
        #expect(v.tone == .plain)
    }

    @Test func aFineWeekThatUsesItAllHasNoSpare() {
        let reset = Self.now.addingTimeInterval(84 * 3600)
        let r = reading(week: 50, weekResetsAt: reset, at: Self.now)
        let f = Pace.forecast(r, history: [], now: Self.now, calendar: newYork)
        let v = PlanVerdict.short(reading: r, forecast: f, state: .fine, readAt: Self.now, stale: false, now: Self.now, formatting: fmt)
        #expect(v.text == "Lasts to Sat 11:32 PM, no spare")
    }

    @Test func aWeekThatIsOutSaysUntilWhen() {
        let r = reading(org: "harbor", week: 100, weekResetsAt: Self.reset, at: Self.now)
        let v = PlanVerdict.short(reading: r, forecast: nil, state: .out, readAt: Self.now, stale: false, now: Self.now, formatting: fmt)
        #expect(v.text == "Out until Sun 9 AM")
        #expect(v.head == "Out until Sun 9 AM")
        #expect(v.tone == .alert)
    }

    @Test func nearlyOutKeepsTheNumber() {
        let r = reading(org: "harbor", week: 97, weekResetsAt: Self.reset, at: Self.now)
        let v = PlanVerdict.short(reading: r, forecast: nil, state: .out, readAt: Self.now, stale: false, now: Self.now, formatting: fmt)
        #expect(v.head == "Nearly out")
        #expect(v.tail == ", 3% left")
    }

    @Test func aFreshWeekSaysSoAndAnOldReadingSaysAsOf() {
        let reset = Self.now.addingTimeInterval(160 * 3600)
        let r = reading(week: 2, weekResetsAt: reset, at: Self.now)
        let f = Pace.forecast(r, history: [], now: Self.now, calendar: newYork)
        let fresh = PlanVerdict.short(reading: r, forecast: f, state: .fine, readAt: Self.now, stale: false, now: Self.now, formatting: fmt)
        #expect(fresh.text == "New week, 98% left")
        let old = PlanVerdict.short(reading: r, forecast: f, state: .fine, readAt: Self.now.addingTimeInterval(-3600), stale: true,
                                    now: Self.now, formatting: fmt)
        #expect(old.text == "As of 10:32 AM")
        #expect(old.tone == .quiet)
    }

    // MARK: The explainer

    @Test func explainerForAFastWeekThatFillsEarly() {
        let pace = PaceReading.make(reading: Self.harbor.reading, now: Self.now)
        let runs = UsageCopy.tideExplainer(kind: .week, name: "Harbor Labs", pace: pace, runsOutEarly: true, isOut: false, hasWeek: true)
        #expect(runs.map(\.text).joined() == "The water is what you’ve used. The dashed diagonal is even pace: stay under it and the week lasts. Harbor Labs is well above it, so it fills early.")
        #expect(runs.filter(\.bold).map(\.text) == ["The dashed diagonal is even pace"])
    }

    @Test func explainerForOtherPaces() throws {
        func say(_ week: Double, early: Bool = false) throws -> String {
            let reset = Self.now.addingTimeInterval(84 * 3600)
            let r = reading(week: week, weekResetsAt: reset, at: Self.now)
            let pace = PaceReading.make(reading: r, now: Self.now)
            return UsageCopy.tideExplainer(kind: .week, name: "Personal", pace: pace, runsOutEarly: early, isOut: false, hasWeek: true)
                .map(\.text).joined()
        }
        #expect(try say(30).hasSuffix("Personal is under it, so the week lasts."))
        #expect(try say(50).hasSuffix("Personal is right on it, so it lasts about to the reset."))
        #expect(try say(70).hasSuffix("Personal is above it, but it still lasts."))
    }

    @Test func explainerWhenOutNotStartedAndForOtherLimits() {
        let out = UsageCopy.tideExplainer(kind: .week, name: "Harbor Labs", pace: nil, runsOutEarly: false, isOut: true, hasWeek: true)
        #expect(out.map(\.text).joined().hasSuffix("Harbor Labs used it all, so it is locked until the reset."))
        let fresh = UsageCopy.tideExplainer(kind: .week, name: "Harbor Labs", pace: nil, runsOutEarly: false, isOut: false, hasWeek: false)
        #expect(fresh.map(\.text).joined() == "The week starts when you next use Harbor Labs.")
        let model = UsageCopy.tideExplainer(kind: .model("Fable"), name: "Harbor Labs", pace: nil, runsOutEarly: false, isOut: false, hasWeek: true)
        #expect(model.map(\.text).joined() == "The water is what you’ve used of Harbor Labs’s Fable limit. It is a cap to stay under, not something to use up.")
        let session = UsageCopy.tideExplainer(kind: .session, name: "Harbor Labs", pace: nil, runsOutEarly: false, isOut: false, hasWeek: true)
        #expect(session.map(\.text).joined() == "The water is what you’ve used in this 5-hour window. When it is full you wait for the window to end.")
    }

    // MARK: Pace

    @Test func paceCardSaysFasterAndShowsTwoBars() throws {
        let h = Self.harbor
        let card = try #require(PaceCard.make(reading: h.reading, forecast: h.forecast, now: Self.now, formatting: fmt))
        #expect(card.big == "1.8")
        #expect(card.words == "faster than even")
        #expect(card.detail == "81% used in 44% of the week")
        #expect(near(card.used, 0.81, 1e-9))
        #expect(near(card.weekGone, 0.4435, 0.001))
    }

    @Test func paceCardEaseOffAndRunsEarlySentences() throws {
        let h = Self.harbor
        let card = try #require(PaceCard.make(reading: h.reading, forecast: h.forecast, now: Self.now, formatting: fmt))
        let ease = card.ease.map(\.text).joined()
        #expect(ease.hasPrefix("To last until Sun 9 AM, ease off to about "))
        #expect(ease.hasSuffix(" a day."))
        #expect(card.ease.filter(\.bold).count == 1)
        let warning = try #require(card.warning)
        #expect(warning.hasPrefix("At your recent ~"))
        #expect(warning.hasSuffix(" a day it fills Thu 9:36 PM, 59 h early."))
        #expect(card.warningIsAlert)
    }

    @Test func paceCardWordsForSlowAndEvenWeeks() throws {
        let p = Self.personal
        let slow = try #require(PaceCard.make(reading: reading(week: 30, weekResetsAt: p.reading.weekResetsAt, at: Self.now),
                                              forecast: p.forecast, now: Self.now, formatting: fmt))
        #expect(slow.words == "slower than even")
        let even = try #require(PaceCard.make(reading: reading(week: 50, weekResetsAt: p.reading.weekResetsAt, at: Self.now),
                                              forecast: p.forecast, now: Self.now, formatting: fmt))
        #expect(even.words == "about even")
        #expect(even.big == "1.0")
        #expect(!even.warningIsAlert)
    }

    @Test func paceCardBeforeTheWeekIsTwoPercentOldHasNoBigNumber() throws {
        let reset = Self.now.addingTimeInterval(167 * 3600)
        let r = reading(week: 1, weekResetsAt: reset, at: Self.now)
        let card = try #require(PaceCard.make(reading: r, forecast: nil, now: Self.now, formatting: fmt))
        #expect(card.big == nil)
        #expect(card.words == "too early to tell")
        #expect(PaceCard.make(reading: reading(week: 0, weekResetsAt: nil), forecast: nil, now: Self.now, formatting: fmt) == nil)
    }

    // MARK: Busiest hours

    /// One Sunday morning (9 to noon) holds 62.6%, a few afternoon hours the rest.
    static func sundayMorning() -> [HourUse] {
        let sunday = local(2026, 10, 4)
        func hour(_ h: Int, _ used: Double, day: Date = sunday) -> HourUse {
            HourUse(start: newYork.date(bySettingHour: h, minute: 0, second: 0, of: day)!, used: used)
        }
        let monday = local(2026, 10, 5)
        return [hour(9, 15.4), hour(10, 30.8), hour(11, 16.4), hour(13, 1.5, day: monday), hour(14, 2.4, day: monday), hour(15, 2.1, day: monday)]
    }

    @Test func oneBigMorningIsNamedWithItsShare() {
        let card = BusiestCard.make(hours: Self.sundayMorning(), formatting: fmt)
        #expect(card.sentence.map(\.text).joined() == "One Sunday morning did most of it: 63% of the week between 9 AM and noon.")
        #expect(card.sentence.filter(\.bold).map(\.text) == ["One Sunday morning did most of it:"])
    }

    @Test func spreadOutUseSaysHowMuchTheBusiestHourHeld() {
        let days = (0..<5).map { local(2026, 10, 4 + $0) }
        let hours = days.flatMap { day in
            [9, 13, 17].map { HourUse(start: newYork.date(bySettingHour: $0, minute: 0, second: 0, of: day)!, used: 2 + Double($0) / 10) }
        }
        let card = BusiestCard.make(hours: hours, formatting: fmt)
        #expect(card.sentence.map(\.text).joined() == "Spread out: your busiest hour held 4% of the week.")
    }

    @Test func clockHourTotalsAddEveryDay() {
        let card = BusiestCard.make(hours: Self.sundayMorning(), formatting: fmt)
        #expect(card.byClockHour.count == 24)
        #expect(near(card.byClockHour[10], 30.8, 1e-9))
        #expect(near(card.byClockHour[14], 2.4, 1e-9))
        #expect(card.byClockHour[3] == 0)
        let both = BusiestCard.make(hours: Self.sundayMorning() + [HourUse(start: local(2026, 10, 6, 10), used: 4)], formatting: fmt)
        #expect(near(both.byClockHour[10], 34.8, 1e-9))
    }

    @Test func busiestRowsAreTheTopThreeAndNoHoursSaysSo() {
        let card = BusiestCard.make(hours: Self.sundayMorning(), formatting: fmt)
        #expect(card.rows.map(\.used) == ["30.8%", "16.4%", "15.4%"])
        #expect(card.rows.first?.range == "Sun 10–11 AM")
        let none = BusiestCard.make(hours: [], formatting: fmt)
        #expect(none.sentence.map(\.text).joined() == "No busy hours yet this week.")
        #expect(none.byClockHour == Array(repeating: 0, count: 24))
        #expect(none.rows.isEmpty)
    }

    @Test func stripSummaryNamesTheBusiestSpan() {
        let card = BusiestCard.make(hours: Self.sundayMorning(), formatting: fmt)
        #expect(card.voiceOver == "Use by hour of day this week: busiest from 9 AM to noon. One Sunday morning did most of it: 63% of the week between 9 AM and noon.")
    }

    // MARK: Small words

    @Test func claudeCodeHeadingFollowsItsMood() {
        func say(_ mood: CodeMood?) -> String { UsageCopy.codeHeading(mood: mood, plan: "Harbor Labs").map(\.text).joined() }
        #expect(say(.tool) == "Working on Harbor Labs")
        #expect(say(.thinking) == "Working on Harbor Labs")
        #expect(say(.permission) == "Needs you in Harbor Labs")
        #expect(say(.done) == "Done in Harbor Labs")
        #expect(say(.idle) == "Idle on Harbor Labs")
        #expect(say(nil) == "On Harbor Labs")
        #expect(UsageCopy.codeHeading(mood: .tool, plan: "Harbor Labs").filter(\.bold).map(\.text) == ["Harbor Labs"])
    }

    @Test func tideEyebrowNamesTheLimitAndThePlan() {
        #expect(UsageCopy.tideEyebrow(kind: .week, org: "Harbor Labs", lastWeek: false) == "This week’s tide · Harbor Labs")
        #expect(UsageCopy.tideEyebrow(kind: .week, org: "Harbor Labs", lastWeek: true) == "Last week’s tide · Harbor Labs")
        #expect(UsageCopy.tideEyebrow(kind: .model("Fable"), org: "Harbor Labs", lastWeek: false) == "Fable limit · Harbor Labs")
        #expect(UsageCopy.tideEyebrow(kind: .session, org: "Harbor Labs", lastWeek: false) == "5-hour window · Harbor Labs")
    }

    @Test func resetLabelUnderTheChart() {
        #expect(UsageCopy.tideResetLabel(kind: .week, reset: Self.reset, past: false, now: Self.now, formatting: fmt) == "resets Sun 9 AM")
        #expect(UsageCopy.tideResetLabel(kind: .week, reset: Self.reset, past: true, now: Self.now, formatting: fmt) == "reset Sun 9 AM")
        #expect(UsageCopy.tideResetLabel(kind: .session, reset: local(2026, 10, 7, 14, 20), past: false, now: Self.now, formatting: fmt) == "ends 2:20 PM")
    }

    @Test func anOldReadingPastItsResetIsOldNotUnstarted() {
        let r = reading(week: 0, weekResetsAt: nil, at: Self.now.addingTimeInterval(-9 * 3600))
        func words(stale: Bool) -> String {
            PlanVerdict.short(reading: r, forecast: nil, state: .fine, readAt: r.time, stale: stale, now: Self.now, formatting: fmt).text
        }
        #expect(words(stale: true).hasPrefix("As of "))
        #expect(words(stale: false) == "Not started")
    }
}
