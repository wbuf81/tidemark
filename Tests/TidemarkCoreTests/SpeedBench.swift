import Foundation
import Testing
@testable import TidemarkCore

/// Round 25's benchmark: opt in with TIDEMARK_BENCH=1 (never on CI). Prints a table of milliseconds (median of 5) for what the
/// window computes, on a heavy synthetic user made in memory.
@Suite(.enabled(if: ProcessInfo.processInfo.environment["TIDEMARK_BENCH"] == "1")) struct SpeedBench {
    private func ms(_ runs: Int = 5, _ body: () -> Void) -> Double {
        var times: [Double] = []
        for _ in 0..<runs {
            let clock = ContinuousClock()
            let d = clock.measure(body)
            times.append(Double(d.components.seconds) * 1000 + Double(d.components.attoseconds) / 1e15)
        }
        return times.sorted()[times.count / 2]
    }

    /// What one evaluation of the Trends body reads from the insights (every hover move did this too).
    static func touch(_ i: TrendInsights) {
        _ = i.averageSentence; _ = i.partialSentence; _ = i.bigSeconds; _ = i.layers; _ = i.stackTops; _ = i.gridHours
        _ = i.insights; _ = i.workSentence; _ = i.chartSummary; _ = i.stripSummary; _ = i.usualPill()
        for index in 0..<i.model.weeks.count { _ = i.weekLabel(index) }
        for row in i.model.rows { _ = i.word(for: row); _ = i.sharePercent(row); _ = i.detailSentence(row) }
    }

    @Test func table() {
        let now = SyntheticUser.now
        let sessions = SyntheticUser.sessions()
        let names = SyntheticUser.names()
        var rows: [(String, Double)] = []
        let build = ms(3) { _ = WeekComputer(sessions: sessions, names: names, reports: [], calendar: newYork, retentionDays: 400, problems: []) }
        rows.append(("computer build (once per data change)", build))
        let c = WeekComputer(sessions: sessions, names: names, reports: [], calendar: newYork, retentionDays: 400, problems: [])
        let store = CalendarStore(folder: tempDir(), home: fakeHome(), environment: [:], runner: NoRunner(), calendar: newYork)
        try? store.absorb(sessions, throwing: true)
        try? store.replaceNames(names)
        _ = store.computer()
        let week = store.week(containing: now, weekStart: .monday, now: now)
        rows.append(("week", ms { _ = c.week(containing: now, weekStart: .monday, now: now) }))
        rows.append(("month", ms { _ = c.month(containing: now, weekStart: .monday, now: now) }))
        rows.append(("trends(8)", ms { _ = c.trends(endingWith: now, count: 8, grouping: .project, weekStart: .monday, now: now) }))
        rows.append(("trends(13)", ms { _ = c.trends(endingWith: now, count: 13, grouping: .project, weekStart: .monday, now: now) }))
        for kind in NameKind.allCases {
            rows.append(("nameRows(\(kind.rawValue))", ms { _ = c.nameRows(kind, now: now) }))
        }
        let month = c.month(containing: now, weekStart: .monday, now: now)
        rows.append(("usualWeek, old way (7 full weeks)", ms { _ = store.slowUsualWeek(before: week.start, weekStart: .monday, now: now) }))
        let fresh = WeekComputer(sessions: sessions, names: names, reports: [], calendar: newYork, retentionDays: 400, problems: [])
        rows.append(("usualWeek, new way, cold", ms(1) { _ = fresh.usualWeek(before: week.start, count: 7, weekStart: .monday) }))
        rows.append(("usualWeek, new way, cached", ms { _ = store.usualWeek(before: week.start, weekStart: .monday, now: now) }))
        rows.append(("MonthFacts.make, old usual week", ms {
            _ = MonthFacts.make(month: month, now: now, calendar: newYork) { store.slowUsualWeek(before: $0, weekStart: .monday, now: now) }
        }))
        let fresh2 = WeekComputer(sessions: sessions, names: names, reports: [], calendar: newYork, retentionDays: 400, problems: [])
        rows.append(("MonthFacts.make, new usual week, cold", ms(1) {
            _ = MonthFacts.make(month: month, now: now, calendar: newYork) { fresh2.usualWeek(before: $0, count: 7, weekStart: .monday) }
        }))
        let trends8 = c.trends(endingWith: now, count: 8, grouping: .project, weekStart: .monday, now: now)
        rows.append(("TrendInsights(8), one body", ms { Self.touch(TrendInsights(model: trends8, now: now, calendar: newYork)) }))
        let trends13 = c.trends(endingWith: now, count: 13, grouping: .project, weekStart: .monday, now: now)
        rows.append(("TrendInsights(13), one body", ms { Self.touch(TrendInsights(model: trends13, now: now, calendar: newYork)) }))

        // What one sidebar click did before round 25: reloadAll (week, month, month pane + facts, trends, names pane) on the main thread.
        rows.append(("sidebar click, before (reloadAll)", ms {
            _ = store.week(containing: now, weekStart: .monday, now: now)
            _ = store.month(containing: now, weekStart: .monday, now: now)
            let m = store.month(containing: now, weekStart: .monday, now: now)
            _ = MonthFacts.make(month: m, now: now, calendar: newYork) { store.slowUsualWeek(before: $0, weekStart: .monday, now: now) }
            _ = store.trends(endingWith: now, count: 8, grouping: .project, weekStart: .monday, now: now)
            _ = store.nameRows(.sessions, now: now)
            _ = store.nameRows(.projects, now: now); _ = store.nameRows(.projects, now: now)
            // ...and the pane just shown loaded itself again when it appeared (Trends here).
            _ = store.trends(endingWith: now, count: 8, grouping: .project, weekStart: .monday, now: now)
        }))
        // Now: nothing changed, so a click loads nothing (the store's revision and a key are compared); a pane's first show loads
        // just that pane. Names reads the project rows once instead of three times.
        rows.append(("sidebar click, now, data unchanged", ms { _ = "\(store.revision)|\(now.timeIntervalSinceReferenceDate)|8|project|monday" }))
        rows.append(("first show: Week", ms { _ = store.week(containing: now, weekStart: .monday, now: now) }))
        rows.append(("first show: Month", ms {
            let m = store.month(containing: now, weekStart: .monday, now: now)
            _ = MonthFacts.make(month: m, now: now, calendar: newYork) { store.usualWeek(before: $0, weekStart: .monday, now: now) }
        }))
        rows.append(("first show: Trends", ms { _ = store.trends(endingWith: now, count: 8, grouping: .project, weekStart: .monday, now: now) }))
        rows.append(("first show: Names & tags", ms {
            _ = store.nameRows(.projects, now: now); _ = store.nameRows(.sessions, now: now)
        }))
        var text = "\n--- Tidemark speed benchmark (52 weeks, 80 sessions a week, 6 spans each, 10 projects, 15 tags; median of 5, ms) ---\n"
        for (name, value) in rows { text += name.padding(toLength: 40, withPad: " ", startingAt: 0) + String(format: "%9.2f\n", value) }
        print(text)
        if let path = ProcessInfo.processInfo.environment["TIDEMARK_BENCH_OUT"] { try? text.write(toFile: path, atomically: true, encoding: .utf8) }
    }
}
