import Foundation
import Testing
@testable import TidemarkCore

/// Round 25: the fast paths give the answers the slow ones did, and the store says when its answers may have changed.
@Suite struct SpeedPathsTests {
    private func store(_ sessions: [CalendarSession] = []) throws -> CalendarStore {
        let s = CalendarStore(folder: tempDir(), home: fakeHome(), environment: [:], runner: NoRunner(), calendar: newYork)
        if !sessions.isEmpty { try s.absorb(sessions, throwing: true) }
        return s
    }

    private func session(_ id: String, _ start: Date, _ minutes: Double = 60) -> CalendarSession {
        storeSession(id, start: start, minutes: minutes)
    }

    // MARK: Revision

    @Test func revisionMovesWhenTheAnswersMayHaveChanged() throws {
        let s = try store()
        let r0 = s.revision
        try s.absorb([session("sess-a", local(2026, 10, 6, 9))], throwing: true)
        let r1 = s.revision
        #expect(r1 != r0)
        try s.replaceNames({ var b = NameBook(); b.sessions["x"] = NameEntry(name: "Y"); return b }())
        let r2 = s.revision
        #expect(r2 != r1)
        try s.save(WeekReport(weekStart: "2026-10-05", lines: ["A line."], days: [:], author: .claudeCode, written: local(2026, 10, 12)))
        let r3 = s.revision
        #expect(r3 != r2)
        try s.deleteAll()
        #expect(s.revision != r3)
    }

    @Test func revisionStaysPutForQueries() throws {
        let s = try store([session("sess-a", local(2026, 10, 6, 9))])
        let r = s.revision
        let now = local(2026, 10, 21, 11, 32)
        _ = s.week(containing: now, weekStart: .monday, now: now)
        _ = s.month(containing: now, weekStart: .monday, now: now)
        _ = s.trends(endingWith: now, count: 8, grouping: .project, weekStart: .monday, now: now)
        _ = s.nameRows(.sessions, now: now)
        _ = s.usualWeek(before: now, weekStart: .monday, now: now)
        #expect(s.revision == r)
    }

    @Test func aSwitchedCalendarHasAnotherRevision() {
        let a = SwitchableCalendar(EmptyCalendarStore())
        let before = a.revision
        a.target = DemoCalendar.store()
        #expect(a.revision != before)
        let demo = a.revision
        a.target = EmptyCalendarStore()
        #expect(a.revision != demo)
    }

    // MARK: The usual week without building weeks

    @Test func theFastUsualWeekEqualsTheSlowOneOnTheDemo() {
        let demo = DemoCalendar.store()
        let now = DemoCalendar.now
        for start in [WeekStart.monday, .sunday] {
            for back in [0, 7, 14, 35] {
                let day = Calendar.current.date(byAdding: .day, value: -back, to: now)!
                let slow = demo.slowUsualWeek(before: day, weekStart: start, now: now)
                #expect(demo.usualWeek(before: day, weekStart: start, now: now) == slow)
            }
        }
    }

    @Test func theFastUsualWeekEqualsTheSlowOneOnAHeavyUser() throws {
        let s = try store(SyntheticUser.sessions(weeks: 20, perWeek: 30, spans: 4))
        let now = SyntheticUser.now
        for start in [WeekStart.monday, .sunday] {
            for back in [0, 7, 21, 70] {
                let day = newYork.date(byAdding: .day, value: -back, to: now)!
                for count in [1, 7, 12] {
                    let slow = s.slowUsualWeek(before: day, count: count, weekStart: start, now: now)
                    let fast = s.usualWeek(before: day, count: count, weekStart: start, now: now)
                    #expect(fast == slow)
                }
            }
        }
    }

    @Test func aWeeksTotalIsWorkedOutOnceUntilTheDataChanges() throws {
        let s = try store(SyntheticUser.sessions(weeks: 12, perWeek: 10, spans: 3))
        let now = SyntheticUser.now
        _ = s.usualWeek(before: now, weekStart: .monday, now: now)
        #expect(s.weekTotalsComputed == 7)
        _ = s.usualWeek(before: now, weekStart: .monday, now: now)
        #expect(s.weekTotalsComputed == 7)
        // The week before reuses six of them.
        let earlier = newYork.date(byAdding: .day, value: -7, to: now)!
        _ = s.usualWeek(before: earlier, weekStart: .monday, now: now)
        #expect(s.weekTotalsComputed == 8)
        try s.absorb([session("sess-new", local(2026, 10, 14, 9))], throwing: true)
        _ = s.usualWeek(before: now, weekStart: .monday, now: now)
        #expect(s.weekTotalsComputed == 7)   // a new computer starts its own count
    }
}
