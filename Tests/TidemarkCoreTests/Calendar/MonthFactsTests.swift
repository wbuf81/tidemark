import Foundation
import Testing
@testable import TidemarkCore

@Suite struct MonthFactsTests {
    private let cal = newYork
    private func item(_ t: String) -> MonthItem { MonthItem(title: t, colorIndex: 0) }

    /// A month grid (Monday start) from `hours[day]` = (hours, titles). `today` is a day of this month, or nil.
    private func grid(_ year: Int, _ month: Int, _ data: [Int: (Double, [String])], today: Date?) -> MonthModel {
        let first = local(year, month, 1)
        let offset = (cal.component(.weekday, from: first) + 5) % 7
        let start = cal.date(byAdding: .day, value: -offset, to: first)!
        let next = cal.date(byAdding: .month, value: 1, to: first)!
        var weeks: [[MonthDay]] = []
        var row = 0
        while cal.date(byAdding: .day, value: row * 7, to: start)! < next {
            weeks.append((0..<7).map { c in
                let date = cal.date(byAdding: .day, value: row * 7 + c, to: start)!
                let inMonth = date >= first && date < next
                let d = cal.component(.day, from: date)
                let entry = inMonth ? data[d] : nil
                return MonthDay(date: date, inMonth: inMonth, isToday: today.map { cal.isDate($0, inSameDayAs: date) } ?? false,
                                seconds: (entry?.0 ?? 0) * 3600, top: (entry?.1 ?? []).map(item))
            })
            row += 1
        }
        return MonthModel(month: first, weeks: weeks)
    }

    /// The mockup's October, up to Wed 21.
    private let october: [Int: (Double, [String])] = [
        1: (6, ["Map tiles", "Daily email brief"]), 2: (5, ["Rate limits", "Daily email brief"]),
        5: (4.5, ["Chart axes"]), 6: (3, ["field-notes outline"]), 7: (6, ["Release 2.2"]), 8: (4, ["Token refresh"]),
        9: (2.5, ["harbor-site"]), 12: (7, ["Offline cache", "Fix sign-in redirect"]), 13: (8, ["Release 2.3"]),
        14: (5, ["field-notes drafts"]), 15: (3.5, ["harbor-site nav"]), 16: (3.5, ["Chart axes"]),
        19: (7 + 10.0 / 60, ["Add chart export"]), 20: (9 + 5.0 / 60, ["Fix sign-in redirect", "Offline mode"]),
        21: (3 + 5.0 / 60, ["Release notes"])]

    private func facts(_ model: MonthModel, now: Date, usual: Double? = 18.5 * 3600) -> MonthFacts {
        MonthFacts.make(month: model, now: now, calendar: cal) { _ in usual.map { UsualWeek(seconds: $0, weeks: 7) } }
    }

    private var now: Date { local(2026, 10, 21, 15) }
    private func octoberFacts(usual: Double? = 18.5 * 3600) -> MonthFacts { facts(grid(2026, 10, october, today: now), now: now, usual: usual) }

    // MARK: This month, the mockup's October

    @Test func totalsStopAtToday() {
        let f = octoberFacts()
        #expect(f.when == .current)
        #expect(HoursText.short(f.total) == "77h 20m")
        #expect(f.workedDays == 15)
        #expect(HoursText.short(f.averagePerWorkedDay) == "5h 09m")
    }

    @Test func sentenceSaysWeekendsOff() {
        #expect(octoberFacts().sentence == "15 working days, about 5h 09m on a day you worked. Weekends off, every one.")
    }

    @Test func theFourFactsInTheMockupsWords() {
        let f = octoberFacts().facts
        #expect(f.map(\.eyebrow) == ["High tide", "Biggest week", "Longest run", "Slack water"])
        #expect(f[0].value == "Tue 20 · 9h 05m")
        #expect(f[0].text == "Your longest day this month: Fix sign-in redirect and Offline mode.")
        #expect(f[1].value == "12 – 18 Oct · 27h")
        #expect(f[1].text == "Half again a usual week. Time on 5 days.")
        #expect(f[2].value == "5 days in a row")
        #expect(f[2].text == "Twice: 5 – 9 Oct and 12 – 16 Oct.")
        #expect(f[3].value == "Every weekend")
        #expect(f[3].text == "The still water between tides. You rested all 6 weekend days.")
    }

    @Test func highTideDayIsReported() {
        #expect(octoberFacts().highTideDay == local(2026, 10, 20))
    }

    @Test func sideTitleByPhase() {
        #expect(octoberFacts().sideTitle(month: local(2026, 10, 1), calendar: cal) == "in October so far")
    }

    // MARK: High tide

    @Test func tiesGoToTheEarlierDay() {
        let m = grid(2026, 10, [6: (5, ["A"]), 7: (5, ["B"])], today: nil)
        let f = facts(m, now: local(2026, 11, 3))
        #expect(f.highTideDay == local(2026, 10, 6))
        #expect(f.facts[0].value == "Tue 6 · 5h")
    }

    @Test func oneItemNamesJustIt() {
        let m = grid(2026, 10, [6: (5, ["Only thing"])], today: nil)
        #expect(facts(m, now: local(2026, 11, 3)).facts[0].text == "Your longest day that month: Only thing.")
    }

    // MARK: Biggest week

    @Test func biggestWeekWordsByRatio() {
        let cases: [(Double, String)] = [(2.0, "About twice a usual week."), (1.5, "Half again a usual week."),
                                         (1.2, "A bit more than a usual week."), (1.0, "About a usual week."),
                                         (0.5, "Less than a usual week.")]
        for (ratio, words) in cases {
            let m = grid(2026, 10, [6: (10, ["A"])], today: nil)
            let f = facts(m, now: local(2026, 11, 3), usual: 10 * 3600 / ratio)
            #expect(f.facts[1].text == words + " Time on 1 day.")
        }
    }

    @Test func biggestWeekWithoutAUsualWeek() {
        let m = grid(2026, 10, [6: (10, ["A"]), 7: (2, ["B"])], today: nil)
        let f = facts(m, now: local(2026, 11, 3), usual: nil)
        #expect(f.facts[1].text == "Your busiest week this month. Time on 2 days.")
    }

    @Test func biggestWeekIsClippedToTheMonth() {
        // Thu 1 and Fri 2 Oct sit in the week that began Mon 28 Sep.
        let m = grid(2026, 10, [1: (6, ["A"]), 2: (5, ["B"])], today: nil)
        #expect(facts(m, now: local(2026, 11, 3)).facts[1].value == "1 – 4 Oct · 11h")
    }

    // MARK: Longest run

    @Test func aRunCanCrossAWeekend() {
        let m = grid(2026, 10, [8: (1, ["A"]), 9: (1, ["A"]), 10: (1, ["A"]), 11: (1, ["A"]), 12: (1, ["A"])], today: nil)
        let f = facts(m, now: local(2026, 11, 3))
        #expect(f.facts[2].value == "5 days in a row")
        #expect(f.facts[2].text == "8 – 12 Oct.")
    }

    @Test func threeRunsOfTheSameLength() {
        let m = grid(2026, 10, [1: (1, ["A"]), 2: (1, ["A"]), 6: (1, ["A"]), 7: (1, ["A"]), 13: (1, ["A"]), 14: (1, ["A"])], today: nil)
        #expect(facts(m, now: local(2026, 11, 3)).facts[2].text == "3 times: 1 – 2 Oct, 6 – 7 Oct and 13 – 14 Oct.")
    }

    @Test func noTwoDaysInARow() {
        let m = grid(2026, 10, [1: (1, ["A"]), 5: (1, ["A"])], today: nil)
        let f = facts(m, now: local(2026, 11, 3))
        #expect(f.facts[2].value == "1 day at a time")
        #expect(f.facts[2].text == "No two days in a row yet.")
    }

    // MARK: Slack water, weekends

    @Test func restDaysWhenWeekendsWereWorked() {
        // Sat 3 and Sun 4 worked; Thu 1 Fri 2 Mon 5 Tue 6 rested, today is Wed 7 (not yet a rest day).
        let m = grid(2026, 10, [3: (2, ["A"]), 4: (1, ["A"]), 7: (1, ["A"])], today: local(2026, 10, 7, 9))
        let f = facts(m, now: local(2026, 10, 7, 9))
        #expect(f.sentence.hasSuffix("You worked 2 weekend days."))
        #expect(f.facts[3].value == "4 rest days")
        #expect(f.facts[3].text == "The still water between tides: 4 days with no sessions.")
    }

    @Test func oneWeekendDayWorkedAndOneRestDay() {
        let m = grid(2026, 10, [1: (1, ["A"]), 3: (1, ["A"])], today: local(2026, 10, 4, 9))
        let f = facts(m, now: local(2026, 10, 4, 9))
        #expect(f.sentence.hasSuffix("You worked 1 weekend day."))
        #expect(f.facts[3].value == "1 rest day")
    }

    @Test func noRestDays() {
        let data = Dictionary(uniqueKeysWithValues: (1...5).map { ($0, (1.0, ["A"])) })
        let m = grid(2026, 10, data, today: local(2026, 10, 5, 9))
        let f = facts(m, now: local(2026, 10, 5, 9))
        // Fri 2 had time, Sat 3 and Sun 4 too, so every counted day had a session.
        #expect(f.facts[3].value == "No rest days")
        #expect(f.facts[3].text == "Every day had a session. Slack water is the still moment between tides.")
        #expect(!f.sentence.contains("Weekends off"))
    }

    // MARK: A past month and empty months

    @Test func aPastMonthCountsEveryDay() {
        let m = grid(2026, 9, [1: (4, ["A"]), 2: (2, ["B"]), 9: (6, ["C"])], today: nil)
        let f = facts(m, now: local(2026, 10, 21, 15))
        #expect(f.when == .past)
        #expect(f.workedDays == 3)
        #expect(f.sentence == "3 working days, about 4h on a day you worked. Weekends off, every one.")
        #expect(f.facts[0].text == "Your longest day that month: C.")
        #expect(f.facts[3].value == "Every weekend")
        #expect(f.facts[3].text == "The still water between tides. You rested all 8 weekend days.")
        #expect(f.sideTitle(month: local(2026, 9, 1), calendar: cal) == "in September")
    }

    @Test func aFutureMonthIsEmpty() {
        let f = facts(grid(2026, 12, [:], today: nil), now: local(2026, 10, 21, 15))
        #expect(f.when == .future)
        #expect(f.total == 0)
        #expect(f.sentence == "Nothing yet.")
        #expect(f.facts.isEmpty)
        #expect(f.highTideDay == nil)
        #expect(f.sideTitle(month: local(2026, 12, 1), calendar: cal) == "in December")
    }

    @Test func aPastMonthWithNoSessions() {
        let f = facts(grid(2026, 8, [:], today: nil), now: local(2026, 10, 21, 15))
        #expect(f.sentence == "No sessions that month.")
        #expect(f.facts.isEmpty)
    }

    @Test func thisMonthBeforeAnythingHappened() {
        let f = facts(grid(2026, 10, [:], today: local(2026, 10, 1, 8)), now: local(2026, 10, 1, 8))
        #expect(f.sentence == "Nothing yet.")
    }
}
