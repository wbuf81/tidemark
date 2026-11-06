import Foundation
import Testing
@testable import TidemarkCore

/// Trends' words, from the round 22 mockup's own sample (eight weeks to Wed 21 Oct 2026, the last one still going).
@Suite struct TrendInsightsTests {
    static let sample: [(String, [Double])] = [
        ("tide-tables", [12, 10.5, 11, 12, 7, 8, 11.5, 11.33]), ("lighthouse-api", [3, 3, 3, 3, 3, 4, 5.5, 4.92]),
        ("Daily briefs", [2, 2, 2, 2, 2, 2, 3, 1.25]), ("field-notes", [1, 1, 1, 1, 1, 3, 4, 1.83]),
        ("harbor-site", [0, 0, 0, 0, 0, 3, 3, 0]),
    ]
    static let byHour: [Int: Double] = [7: 1, 8: 6, 9: 22, 10: 24, 11: 21, 12: 12, 13: 18, 14: 17, 15: 14, 16: 9, 17: 6, 18: 4, 19: 1.5, 20: 0.5]
    static let now = local(2026, 10, 21, 11, 32)

    static func model(_ data: [(String, [Double])] = sample, partial: Bool = true, hours: [Int: Double] = byHour) -> TrendModel {
        let n = data.first?.1.count ?? 0
        let weeks = (0..<n).map { local(2026, 8, 31 + 7 * ($0 - n + 8)) }
        let rows = TrendRow.ranked(data.map { TrendRow(name: $0.0, seconds: $0.1.map { $0 * 3600 }, total: $0.1.reduce(0, +) * 3600) })
        let totals = (0..<n).map { i in data.reduce(0.0) { $0 + $1.1[i] } * 3600 }
        let byHour = (0..<24).map { (hours[$0] ?? 0) * 3600 }
        return TrendModel(weeks: weeks, rows: rows, lastIsPartial: partial, totals: totals, byHour: byHour)
    }

    static func insights(_ m: TrendModel = model()) -> TrendInsights { TrendInsights(model: m, now: now, calendar: newYork) }

    private var t: TrendInsights { Self.insights() }

    // MARK: The usual week

    @Test func theUsualWeekIsTheMeanOfTheFullWeeks() {
        #expect(t.usualWeek == 18.5 * 3600)
        #expect(t.usualWeekCount == 7)
        #expect(t.bigLabel == "a usual week")
        #expect(t.averageSentence == "Your average over the last 7 full weeks.")
    }

    @Test func thePartialWeekIsComparedWithIt() throws {
        let s = try #require(t.partialSentence)
        #expect(s.before == "This week is at ")
        #expect(s.hours == "19h 20m")
        #expect(s.after == " by Wednesday, already past it.")
        var low = Self.sample
        low[0].1[7] = 1
        let below = try #require(Self.insights(Self.model(low)).partialSentence)
        #expect(below.after == " by Wednesday.")
    }

    @Test func twoFullWeeksWithTimeAreNeeded() {
        let few = Self.insights(Self.model([("tide-tables", [0, 0, 0, 0, 0, 0, 5, 3])]))
        #expect(few.usualWeek == nil)
        #expect(few.bigSeconds == 8 * 3600)
        #expect(few.bigLabel == "in these 8 weeks")
        #expect(few.averageSentence == "Not enough full weeks yet for a usual week.")
        #expect(few.biggestWeek == nil)
        let first = Self.insights(Self.model([("a", [0, 0, 0, 0, 0, 0, 5, 3]), ("b", [0, 0, 0, 0, 0, 0, 2, 1])]))
        #expect(first.word(for: first.model.rows[1]) == nil)   // everything is new: nothing to be new against
        #expect(few.rising == nil)
        #expect(few.steady == nil)
    }

    @Test func aPeriodWithoutTimeSaysSo() {
        let none = Self.insights(Self.model([("x", [0, 0, 0, 0, 0, 0, 0, 0])], hours: [:]))
        #expect(none.isEmpty)
        #expect(none.averageSentence == "No sessions in these 8 weeks.")
        #expect(none.biggestWeek == nil)
        #expect(none.workSentence == nil)
    }

    @Test func aFinishedLastWeekCountsAsFull() {
        let done = Self.insights(Self.model(partial: false))
        #expect(done.fullWeekCount == 8)
        #expect(done.partialSentence == nil)
        #expect(done.partialPill() == nil)
    }

    // MARK: Biggest, quiet, pills

    @Test func theBiggestAndTheQuietWeek() {
        #expect(t.biggestWeek == 6)
        #expect(t.quietWeek == 4)
        #expect(t.biggestWeekPill() == "Biggest week · 27h")
        #expect(t.quietWeekPill() == "Quiet week · 13h")
        #expect(t.partialPill() == "So far · 19h 20m")
        #expect(t.usualPill() == "usual week · 18h 30m")
    }

    @Test func noQuietWeekWhenNothingIsQuiet() {
        let flat = Self.insights(Self.model([("a", [10, 10, 10, 10, 10, 10, 10, 4])]))
        #expect(flat.quietWeek == nil)
        let three = Self.insights(Self.model([("a", [10, 2, 10, 4])]))   // three full weeks: the quiet one counts
        #expect(three.quietWeek == 1)
        let two = Self.insights(Self.model([("a", [10, 2, 4])]))   // two full weeks: too few
        #expect(two.quietWeek == nil)
    }

    @Test func weekLabelsAndLayers() {
        #expect(t.weekLabel(0) == "31 Aug")
        #expect(t.weekLabel(6) == "12 Oct")
        #expect(t.weekLabel(7) == "This week")
        #expect(t.layers.map(\.name) == ["tide-tables", "lighthouse-api", "Daily briefs", "field-notes", "harbor-site"])
        #expect(t.layers.map(\.colorIndex) == [0, 1, 2, 3, 4])
    }

    @Test func rowsPastTheSixthMergeIntoOther() {
        let data = (0..<8).map { ("row\($0)", [Double](repeating: Double(10 - $0), count: 4)) }
        let i = Self.insights(Self.model(data))
        #expect(i.layers.count == 7)
        #expect(i.layers.last?.name == "Other")
        #expect(i.layers.last?.colorIndex == 6)
        #expect(i.layers.last?.seconds.first == 25200.0)   // rows 6 and 7: 4 h and 3 h
        #expect(i.stackTops == i.model.totals)
    }

    @Test func theScaleAndTheGridlines() {
        #expect(abs(t.chartScaleHours - 27 * 1.18) < 0.001)
        #expect(t.gridHours == [10, 20, 30])
        let small = Self.insights(Self.model([("a", [4, 5, 6, 3])]))
        #expect(small.gridHours == [5])
        #expect(small.chartScaleHours < 25)
    }

    // MARK: Hover

    @Test func hoveringAWeek() throws {
        let w = try #require(t.hover(week: 6))
        #expect(w.title == "Week of 12 Oct: 27h")
        #expect(w.lines.map(\.name) == ["tide-tables", "lighthouse-api", "Daily briefs", "field-notes", "harbor-site"])
        #expect(w.lines.map(\.hours) == ["11h 30m", "5h 30m", "3h", "4h", "3h"])
        let now = try #require(t.hover(week: 7))
        #expect(now.title == "This week so far: 19h 20m")
        #expect(now.lines.count == 4)
        #expect(t.hover(week: 9) == nil)
    }

    @Test func hoveringAnHour() {
        #expect(t.hover(hour: 9) == "9 AM: 22h over 8 weeks")
        #expect(t.hover(hour: 12) == "12 PM: 12h over 8 weeks")
        #expect(t.hover(hour: 0) == "12 AM: 0m over 8 weeks")
    }

    // MARK: The cards

    @Test func theRisingRow() throws {
        let r = try #require(t.rising)
        #expect(r.row.name == "field-notes")
        #expect(r.eyebrow == "Rising")
        #expect(r.sentence == "About 1h a week until 28 Sep, about 2h 40m a week since. Your fastest grower.")
    }

    @Test func risingNeedsRealGrowth() {
        let slow = Self.insights(Self.model([("a", [3, 3, 3, 3, 3, 4, 4, 1]), ("b", [1, 1, 1, 1, 1, 1, 1, 1])]))
        #expect(slow.rising == nil)
        let tiny = Self.insights(Self.model([("a", [0.1, 0.1, 0.1, 0.1, 0.5, 0.5, 0.5, 1]), ("b", [9, 9, 9, 9, 9, 9, 9, 1])]))
        #expect(tiny.rising == nil)   // recent is under an hour
        let once = Self.insights(Self.model([("a", [1, 1, 1, 1, 0, 0, 6, 1]), ("b", [9, 9, 9, 9, 9, 9, 9, 1])]))
        #expect(once.rising == nil)   // time in only one of the last three weeks
    }

    @Test func theSteadyRow() throws {
        let s = try #require(t.steady)
        #expect(s.row.name == "Daily briefs")
        #expect(s.sentence == "About 2h every single week. The tide you can set a clock by.")
    }

    @Test func steadyNeedsTimeEveryWeekAndLittleSpread() {
        let gap = Self.insights(Self.model([("a", [2, 2, 0, 2, 2, 2, 2, 1])]))
        #expect(gap.steady == nil)
        let wild = Self.insights(Self.model([("a", [1, 6, 1, 6, 1, 6, 1, 1])]))
        #expect(wild.steady == nil)
        let short = Self.insights(Self.model([("a", [0.4, 0.4, 0.4, 0.4, 0.4, 0.4, 0.4, 1])]))
        #expect(short.steady == nil)   // under 30 minutes a week
    }

    @Test func aSingleRowHasNoShareCard() {
        #expect(Self.insights(Self.model([("a", [5, 5, 5, 5])])).share == nil)
    }

    @Test func theBiggestShare() throws {
        let s = try #require(t.share)
        #expect(s.row.name == "tide-tables")
        #expect(s.sentence == "56% of all your hours: 83h of 149h. More than the other four together.")
    }

    @Test func shareWordsForTheRest() throws {
        let one = Self.insights(Self.model([("a", [6, 6, 6, 6]), ("b", [1, 1, 1, 1])]))
        #expect(try #require(one.share).sentence.hasSuffix("More than the other one."))
        let split = Self.insights(Self.model([("a", [4, 4, 4, 4]), ("b", [3, 3, 3, 3]), ("c", [3, 3, 3, 3])]))
        #expect(try #require(split.share).sentence == "40% of all your hours: 16h of 40h.")
        let data = [("big", [Double](repeating: 20, count: 4))] + (0..<11).map { ("r\($0)", [Double](repeating: 1, count: 4)) }
        #expect(try #require(Self.insights(Self.model(data)).share).sentence.hasSuffix("More than the other 11 together."))
    }

    @Test func theCardsInOrder() {
        #expect(t.insights.map(\.kind) == [.rising, .steady, .share])
    }

    // MARK: Row words

    @Test func eachRowGetsItsWord() {
        let words = t.model.rows.map { t.word(for: $0)?.text }
        #expect(words == ["Main tide", "Busier lately", "Steady", "Rising", "New · since 5 Oct"])
    }

    @Test func quieterAndGoneQuiet() {
        let m = Self.model([("main", [9, 9, 9, 9, 9, 9, 9, 9]), ("fading", [6, 6, 6, 6, 3, 3, 3, 1]),
                            ("left", [4, 4, 4, 4, 0, 0, 0, 0]), ("odd", [1, 3, 1, 4, 1, 3, 1, 0])])
        let i = Self.insights(m)
        func word(_ name: String) -> String? { i.word(for: m.rows.first { $0.name == name }!)?.text }
        #expect(word("fading") == "Quieter lately")
        #expect(word("left") == "Gone quiet")
        #expect(word("odd") == nil)
    }

    @Test func sharesAreWholePercents() {
        #expect(t.model.rows.map { t.sharePercent($0) } == [56, 20, 11, 9, 4])
    }

    // MARK: When you work

    @Test func theMockupsSentence() throws {
        let s = try #require(t.workSentence)
        #expect(s.headline == "A morning person.")
        #expect(s.detail == "62% of your hours land between 9 AM and 2 PM; 7% run on into sunset, and you almost never work at night.")
    }

    @Test func otherPeopleOtherHours() throws {
        func sentence(_ hours: [Int: Double]) throws -> TrendInsights.WorkSentence {
            try #require(Self.insights(Self.model(hours: hours)).workSentence)
        }
        #expect(try sentence([13: 5, 14: 6, 15: 6, 16: 5, 17: 2]).headline == "An afternoon person.")
        #expect(try sentence([17: 5, 18: 6, 19: 6, 20: 5]).headline == "An evening person.")
        let owl = try sentence([22: 5, 23: 6, 0: 6, 1: 5, 2: 3])
        #expect(owl.headline == "A night owl.")
        #expect(owl.detail.contains("between 10 PM and 3 AM"))
        #expect(owl.detail.hasSuffix("and 100% at night."))
        let spread = try sentence([6: 3, 9: 3, 12: 3, 15: 3, 18: 3, 21: 3])
        #expect(spread.headline == "Spread across the day.")
    }

    @Test func noonAndMidnightAreWords() throws {
        let s = try #require(Self.insights(Self.model(hours: [10: 4, 11: 6, 12: 6, 13: 5, 14: 3, 19: 3, 20: 2])).workSentence)
        #expect(s.detail.contains("between 10 AM and 3 PM"))
        let n = try #require(Self.insights(Self.model(hours: [0: 4, 1: 6, 2: 6, 3: 5, 4: 3])).workSentence)
        #expect(n.detail.contains("between midnight and 5 AM"))
        #expect(TrendInsights.phrase(12) == "noon")
        #expect(TrendInsights.phrase(24) == "midnight")
    }

    // MARK: VoiceOver and the detail

    @Test func theChartInWords() {
        #expect(t.chartSummary == "Hours per week for 8 weeks: biggest week 12 Oct, 27 hours; usual week 18 hours 30 minutes; this week so far 19 hours 20 minutes")
        #expect(t.stripSummary.hasPrefix("Hours by hour of day over 8 weeks: busiest from 9 AM to 2 PM. A morning person."))
    }

    @Test func oneRowOpened() throws {
        let tide = try #require(t.model.rows.first)
        #expect(t.detailSentence(tide) == "About 10h 25m in a usual week; its biggest week was 31 Aug (12h).")
        #expect(t.overWords == "over 8 weeks")
        let harbor = try #require(t.model.rows.last)
        #expect(t.detailSentence(harbor) == "About 3h in a usual week; its biggest week was 5 Oct (3h).")
    }

    @Test func theTableWords() {
        #expect(TrendInsights.tableTitle(.project, weeks: 8) == "Projects · 8 weeks")
        #expect(TrendInsights.tableTitle(.tag, weeks: 13) == "Tags · this quarter")
        #expect(TrendInsights.tableFooter(.project) == "Click a project for its own tide and the weeks that made it.")
        #expect(TrendInsights.tableFooter(.tag) == "Click a tag for its own tide and the weeks that made it.")
    }
}
