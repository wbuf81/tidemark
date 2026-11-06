import Foundation
import Testing
@testable import TidemarkCore

private let h: TimeInterval = 3600

@Suite struct WeekInsightsTests {
    // Monday 19 Oct 2026 starts the week.
    private func day(_ i: Int) -> Date { local(2026, 10, 19 + i) }
    private func span(_ d: Int, _ from: Double, _ to: Double) -> DateInterval {
        let base = newYork.date(byAdding: .day, value: d, to: day(0))!
        return DateInterval(start: base.addingTimeInterval(from * 3600), end: base.addingTimeInterval(to * 3600))
    }
    private func item(_ d: Int, _ spans: [DateInterval], _ id: String = "s") -> WeekItem {
        WeekItem(id: "\(id)|\(d)", sessionID: id, day: d, title: "T", project: "p", colorIndex: 0, spans: spans,
                 seconds: spans.reduce(0) { $0 + $1.duration })
    }
    private func week(perDay: [TimeInterval], total: TimeInterval? = nil, sessions: Int = 0, commits: Int = 0, projects: Int = 0,
                      start: Date? = nil) -> WeekModel {
        let first = start ?? day(0)
        let days = (0...7).map { newYork.date(byAdding: .day, value: $0, to: first)! }
        let projs = (0..<projects).map { ProjectTotal(name: "p\($0)", seconds: 1, sessions: 1, commits: 0, colorIndex: $0) }
        return WeekModel(start: first, days: days, total: total ?? perDay.reduce(0, +), sessions: sessions, commits: commits,
                         perDay: perDay, projects: projs)
    }


    // MARK: Sky split

    @Test func aSpanAcross5PMSplitsBetweenDayAndSunset() {
        let split = WeekInsights.skySplit([item(0, [span(0, 16, 18.5)])], calendar: newYork)
        #expect(split.seconds(.day) == 1 * h)
        #expect(split.seconds(.sunset) == 1.5 * h)
        #expect(split.days(.sunset) == [0])
        #expect(split.days(.night) == [])
    }

    @Test func overlappingSessionsCountOnce() {
        let split = WeekInsights.skySplit([item(1, [span(1, 9, 11)], "a"), item(1, [span(1, 10, 12)], "b")], calendar: newYork)
        #expect(split.seconds(.day) == 3 * h)
        #expect(split.total == 3 * h)
    }

    @Test func aSpanPastMidnightFallsUnderNightOnBothDays() {
        let late = [item(2, [span(2, 19, 24)], "a"), item(3, [span(3, 0, 1)], "a")]
        let split = WeekInsights.skySplit(late, calendar: newYork)
        #expect(split.seconds(.sunset) == 1 * h)
        #expect(split.seconds(.night) == 5 * h)
        #expect(split.days(.night) == [2, 3])
    }

    @Test func dawnRunsFiveToEight() {
        let split = WeekInsights.skySplit([item(4, [span(4, 4.5, 8.5)])], calendar: newYork)
        #expect(split.seconds(.night) == 0.5 * h)
        #expect(split.seconds(.dawn) == 3 * h)
        #expect(split.seconds(.day) == 0.5 * h)
    }

    @Test func theDayTheClocksGoBackStillSplitsAtTheClock() {
        // Sunday 1 Nov 2026 is 25 hours long in New York; a span from 0:00 to 9:00 on the clock is 10 real hours.
        let sunday = local(2026, 11, 1)
        let end = local(2026, 11, 1, 9)
        let one = WeekItem(id: "d|6", sessionID: "d", day: 6, title: "T", project: "p", colorIndex: 0,
                           spans: [DateInterval(start: sunday, end: end)], seconds: end.timeIntervalSince(sunday))
        let split = WeekInsights.skySplit([one], calendar: newYork)
        #expect(split.seconds(.night) == 6 * h)
        #expect(split.seconds(.dawn) == 3 * h)
        #expect(split.seconds(.day) == 1 * h)
        #expect(split.total == 10 * h)
    }

    // MARK: High tide, stats

    @Test func highTideIsTheBusiestDayAndTiesGoToTheEarlier() {
        #expect(WeekInsights.highTide([1 * h, 9 * h, 2 * h, 0, 0, 0, 0]) == 1)
        #expect(WeekInsights.highTide([3 * h, 0, 3 * h, 0, 0, 0, 0]) == 0)
        #expect(WeekInsights.highTide([0, 0, 0, 0, 0, 0, 0]) == nil)
    }

    @Test func statsLine() {
        let w = week(perDay: [7 * h, 9 * h + 300, 3 * h, 0, 0, 0, 0], sessions: 15, commits: 127, projects: 4)
        #expect(WeekInsights.stats(w, calendar: newYork) == "15 sessions · 127 commits · 4 projects · high tide Tue, 9h 05m")
    }

    @Test func statsLineSingularsAndLeavesOutWhatIsMissing() {
        let one = week(perDay: [h, 0, 0, 0, 0, 0, 0], sessions: 1, commits: 1, projects: 1)
        #expect(WeekInsights.stats(one, calendar: newYork) == "1 session · 1 commit · 1 project · high tide Mon, 1h 00m")
        let none = week(perDay: [0, 0, 0, 0, 0, 0, 0], sessions: 2, commits: 0, projects: 2)
        #expect(WeekInsights.stats(none, calendar: newYork) == "2 sessions · 2 projects")
    }

    // MARK: Pace

    private let usual = UsualWeek(seconds: 18 * h + 1800, weeks: 6)

    @Test func thisWeekPastAUsualWeekNamesTheDay() {
        let w = week(perDay: [h], total: 20 * h)
        #expect(WeekInsights.pace(w, usual: usual, now: local(2026, 10, 21, 12), calendar: newYork)
                == "Already past a usual week (18h 30m), and it’s only Wednesday.")
        #expect(WeekInsights.pace(w, usual: usual, now: local(2026, 10, 25, 12), calendar: newYork) == "Past a usual week (18h 30m).")
    }

    @Test func thisWeekUnderAUsualWeekCountsWhatIsToGo() {
        let w = week(perDay: [h], total: 12 * h + 1200)
        #expect(WeekInsights.pace(w, usual: usual, now: local(2026, 10, 21, 12), calendar: newYork)
                == "A usual week is 18h 30m; 6h 10m to go.")
    }

    @Test func otherWeeksCompareWithinTenPercent() {
        let now = local(2026, 11, 3)
        #expect(WeekInsights.pace(week(perDay: [h], total: 19 * h), usual: usual, now: now, calendar: newYork) == "About a usual week (18h 30m).")
        #expect(WeekInsights.pace(week(perDay: [h], total: 24 * h + 3600 * 2 / 3), usual: usual, now: now, calendar: newYork)
                == "6h 10m more than a usual week (18h 30m).")
        #expect(WeekInsights.pace(week(perDay: [h], total: 12 * h + 1200), usual: usual, now: now, calendar: newYork)
                == "6h 10m less than a usual week (18h 30m).")
    }

    @Test func noUsualWeekNoLine() {
        #expect(WeekInsights.pace(week(perDay: [h]), usual: nil, now: local(2026, 10, 21), calendar: newYork) == nil)
    }

    // MARK: Sentences

    private func plain(_ parts: [TextPart]) -> String { parts.map(\.text).joined() }

    @Test func whereSentenceByShare() {
        #expect(plain(WeekInsights.whereSentence(project: "tide-tables", share: 1)) == "All of it went to tide-tables.")
        #expect(plain(WeekInsights.whereSentence(project: "tide-tables", share: 0.82)) == "tide-tables took most of your week (82%).")
        #expect(plain(WeekInsights.whereSentence(project: "tide-tables", share: 0.75)) == "tide-tables took most of your week (75%).")
        #expect(plain(WeekInsights.whereSentence(project: "tide-tables", share: 0.59)) == "tide-tables took more than half your week (59%).")
        #expect(plain(WeekInsights.whereSentence(project: "tide-tables", share: 0.41)) == "tide-tables took the biggest share (41%).")
        #expect(plain(WeekInsights.whereSentence(project: "tide-tables", share: 0.28)) == "A mixed week: tide-tables led with 28%.")
        #expect(WeekInsights.whereSentence(project: "tide-tables", share: 0.28)[1] == TextPart("tide-tables", bold: true))
    }

    private let mon = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    private func sentence(_ s: SkySplit) -> [TextPart] { WeekInsights.skySentence(s, dayNames: mon) }

    private func split(_ s: [SkyBand: Double], _ d: [SkyBand: [Int]] = [:]) -> SkySplit {
        SkySplit(seconds: s.mapValues { $0 * h }, days: d)
    }

    @Test func skySentenceMatchesTheMockupSample() {
        let sample = split([.dawn: 0.41, .day: 17, .sunset: 2.5], [.dawn: [2], .day: [0, 1, 2], .sunset: [0, 1]])
        let parts = sentence(sample)
        #expect(plain(parts) == "Mostly daylight. You worked into sunset twice (Mon and Tue) and started at dawn once.")
        #expect(parts.filter(\.bold).map(\.text) == ["into sunset twice", "at dawn"])
    }

    @Test func skySentenceAllInDaylightStops() {
        #expect(plain(sentence(split([.day: 8], [.day: [0]]))) == "All in daylight.")
    }

    @Test func skySentenceNamesTheLargestBandOrSaysSpread() {
        #expect(plain(sentence(split([.night: 5, .day: 3], [.night: [3], .day: [3]])))
                == "Mostly after dark. You worked into the night on Thu.")
        #expect(plain(sentence(split([.sunset: 5, .day: 3], [.sunset: [0, 1, 4], .day: [0]])))
                == "Mostly at sunset. You worked into sunset on 3 days (Mon, Tue and Fri).")
        #expect(plain(sentence(split([.dawn: 6, .day: 3], [.dawn: [0, 1, 2, 3], .day: [0]])))
                == "Mostly at dawn. You started at dawn on 4 days.")
        #expect(plain(sentence(split([.dawn: 3, .day: 3, .sunset: 3, .night: 3],
                                                    [.dawn: [0], .day: [0], .sunset: [1], .night: [2]])))
                == "Spread across the day. You worked into sunset once, started at dawn once and worked into the night on Wed.")
    }

    @Test func dayNamesFollowTheWeeksFirstDay() {
        let sundayWeek = week(perDay: [], start: local(2026, 10, 18))
        let names = WeekInsights.dayNames(sundayWeek, calendar: newYork)
        #expect(names == ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"])
        let parts = WeekInsights.skySentence(split([.dawn: 6, .day: 3], [.dawn: [0, 1], .day: [0]]), dayNames: names)
        #expect(plain(parts) == "Mostly at dawn. You started at dawn twice (Sun and Mon).")
    }

    @Test func skySentenceOfNothingIsEmpty() {
        #expect(sentence(SkySplit()).isEmpty)
    }

    // MARK: Words

    @Test func longRange() {
        #expect(WeekInsights.longRange(week(perDay: []), calendar: newYork) == "19 – 25 October")
        #expect(WeekInsights.longRange(week(perDay: [], start: local(2026, 9, 28)), calendar: newYork) == "28 September – 4 October")
    }

    @Test func tankVoiceOver() {
        let w = week(perDay: [h, 9 * h + 300, 3 * h, 0, 0, 0, 0])
        let now = local(2026, 10, 21, 12)
        #expect(WeekInsights.tankVoiceOver(w, day: 1, now: now, calendar: newYork) == "Tuesday 20 October: 9 hours 5 minutes, the busiest day")
        #expect(WeekInsights.tankVoiceOver(w, day: 0, now: now, calendar: newYork) == "Monday 19 October: 1 hour")
        #expect(WeekInsights.tankVoiceOver(w, day: 4, now: now, calendar: newYork) == "Friday 23 October: nothing yet")
    }
}
