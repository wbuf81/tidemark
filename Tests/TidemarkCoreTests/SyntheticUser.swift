import Foundation
@testable import TidemarkCore

/// A heavy user built in memory (sample names only), for the speed benchmark and the tests that compare fast paths with slow ones.
enum SyntheticUser {
    struct Lcg {
        var state: UInt64
        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state >> 33
        }
        mutating func below(_ n: Int) -> Int { Int(next() % UInt64(n)) }
    }

    static let now = local(2026, 10, 21, 11, 32)
    static let projects = (1...10).map { "/Users/you/code/project-\($0)" }
    static let tags = (1...15).map { "tag-\($0)" }
    static let folders = (1...4).map { "/Users/you/Documents/Folder-\($0)" }

    /// `weeks` weeks of history before `now`'s week, `perWeek` sessions a week, `spans` blocks each.
    static func sessions(weeks: Int = 52, perWeek: Int = 80, spans: Int = 6) -> [CalendarSession] {
        var rng = Lcg(state: 42)
        let monday = WeekDays.midnights(containing: now, weekStart: .monday, calendar: newYork)[0]
        var out: [CalendarSession] = []
        var n = 0
        for w in 0...weeks {
            let weekStart = newYork.date(byAdding: .day, value: -7 * w, to: monday)!
            for _ in 0..<perWeek {
                n += 1
                let day = rng.below(w == 0 ? 3 : 7)
                var t = newYork.date(byAdding: .day, value: day, to: weekStart)!.addingTimeInterval(Double(7 * 3600 + rng.below(12 * 3600)))
                var blocks: [Block] = []
                for _ in 0..<spans {
                    let length = Double(600 + rng.below(3000))
                    blocks.append(Block(start: t, end: t.addingTimeInterval(length)))
                    t = t.addingTimeInterval(length + Double(2400 + rng.below(3600)))
                }
                let cowork = rng.below(5) == 0
                let root = cowork ? "Cowork" : projects[rng.below(projects.count)]
                let commits = cowork ? [] : (0..<rng.below(3)).map { i in
                    Commit(sha: "c\(n)-\(i)", time: blocks[min(i, blocks.count - 1)].end.addingTimeInterval(60), repo: root,
                           subject: "Change \(n) part \(i)", files: ["Sources/A.swift"])
                }
                out.append(CalendarSession(id: "sess-\(n)", origin: cowork ? .cowork : .claudeCode, title: "Session \(n % 400)",
                                           root: root, folders: cowork ? [folders[rng.below(folders.count)]] : [], isGit: !cowork,
                                           blocks: blocks, commits: commits, lastActivity: blocks.last!.end))
            }
        }
        return out
    }

    static func names() -> NameBook {
        var book = NameBook()
        for (i, root) in projects.enumerated() {
            let name = root.split(separator: "/").last.map(String.init) ?? root
            book.projects[name] = NameEntry(tags: [tags[i % tags.count], tags[(i * 7 + 3) % tags.count]])
        }
        return book
    }

    static func computer(weeks: Int = 52, perWeek: Int = 80, spans: Int = 6) -> WeekComputer {
        WeekComputer(sessions: sessions(weeks: weeks, perWeek: perWeek, spans: spans), names: names(), reports: [], calendar: newYork,
                     retentionDays: 400, problems: [])
    }
}
