import Foundation
import Testing
@testable import TidemarkCore

@Suite struct InUseTests {
    /// This 5-hour window's and this week's reset times.
    let windowReset = designNow.addingTimeInterval(3 * 3600)
    let weekReset = designNow.addingTimeInterval(50 * 3600)

    func r(session: Double, sessionResetsAt: Date?, week: Double = 40, ago: TimeInterval = 0) -> Reading {
        reading(week: week, weekResetsAt: weekReset, session: session, sessionResetsAt: sessionResetsAt,
                at: designNow.addingTimeInterval(-ago))
    }

    func inUse(latest: Reading? = nil, previous: Reading? = nil, claudeCodeOrg: String? = nil,
               activeAgo: TimeInterval? = nil, mood: CodeMood? = nil, stale: Bool = false, now: Date = designNow) -> Bool {
        InUse.isInUse(org: "personal", latest: latest, previous: previous, claudeCodeOrg: claudeCodeOrg,
                      claudeCodeActiveAt: activeAgo.map { now.addingTimeInterval(-$0) }, mood: mood, stale: stale, now: now)
    }

    /// Claude Code's own status counts, as it does for the menu-bar battery: thinking or working on this plan is in use
    /// even when no transcript write has been seen (the owner's live check: the battery bubbled, the water stayed still).
    @Test func claudeCodeThinkingOrWorkingOnThisOrgCounts() {
        #expect(inUse(claudeCodeOrg: "personal", mood: .thinking))
        #expect(inUse(claudeCodeOrg: "personal", mood: .tool))
        #expect(!inUse(claudeCodeOrg: "personal", mood: .idle))
        #expect(!inUse(claudeCodeOrg: "personal", mood: .permission))
        #expect(!inUse(claudeCodeOrg: "personal", mood: .done))
        #expect(!inUse(claudeCodeOrg: "harbor", mood: .tool))
        #expect(!inUse(claudeCodeOrg: "personal", mood: .tool, stale: true))
    }

    @Test func claudeCodeWorkingOnThisOrg() {
        #expect(inUse(claudeCodeOrg: "personal", activeAgo: 59))
        #expect(!inUse(claudeCodeOrg: "personal", activeAgo: 61))
        #expect(!inUse(claudeCodeOrg: "harbor", activeAgo: 5))
        #expect(!inUse(claudeCodeOrg: "personal", activeAgo: nil))
    }

    @Test func usageRoseAtTheNewestReading() {
        let before = r(session: 10, sessionResetsAt: windowReset, ago: 180)
        let after = r(session: 12, sessionResetsAt: windowReset)
        #expect(inUse(latest: after, previous: before))
        #expect(inUse(latest: after, previous: before, now: designNow.addingTimeInterval(239)))
        #expect(!inUse(latest: after, previous: before, now: designNow.addingTimeInterval(241)))
        #expect(!inUse(latest: before, previous: before))
    }

    @Test func weeklyRiseCountsToo() {
        #expect(inUse(latest: r(session: 0, sessionResetsAt: nil, week: 41),
                      previous: r(session: 0, sessionResetsAt: nil, week: 40, ago: 180)))
    }

    @Test func aResetIsNotARiseButNewUseIs() {
        let before = r(session: 85, sessionResetsAt: designNow.addingTimeInterval(-60), ago: 180)
        #expect(!inUse(latest: r(session: 0, sessionResetsAt: nil), previous: before))
        // A window opens on first use, so a new one that already shows use is a rise.
        #expect(inUse(latest: r(session: 2, sessionResetsAt: designNow.addingTimeInterval(5 * 3600)), previous: before))
        #expect(inUse(latest: r(session: 1, sessionResetsAt: windowReset),
                      previous: r(session: 0, sessionResetsAt: nil, ago: 180)))
    }

    @Test func resetTimesASecondApartAreTheSameWindow() {
        #expect(!inUse(latest: r(session: 12, sessionResetsAt: windowReset.addingTimeInterval(1)),
                       previous: r(session: 12, sessionResetsAt: windowReset, ago: 180)))
    }

    @Test func needsTwoReadingsCloseTogether() {
        let after = r(session: 12, sessionResetsAt: windowReset)
        #expect(!inUse(latest: after, previous: nil))
        // The reading before is from hours ago (the app was closed): not "just now".
        #expect(!inUse(latest: after, previous: r(session: 10, sessionResetsAt: windowReset, ago: 2 * 3600)))
    }

    @Test func nothingWhileStale() {
        #expect(!inUse(latest: r(session: 12, sessionResetsAt: windowReset),
                       previous: r(session: 10, sessionResetsAt: windowReset, ago: 180), stale: true))
        #expect(!inUse(claudeCodeOrg: "personal", activeAgo: 5, stale: true))
    }
}
