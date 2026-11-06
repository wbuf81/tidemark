import Foundation

/// The words on the Names & tags page under the sky (round 24): the band's number and sentence, the three explainer
/// cards and the table's heads. Pure, so tests can pin each sentence.
public enum NamesCopy {
    /// What the Rename card shows: a title and the name it became.
    public struct Rename: Equatable, Sendable {
        public var from: String
        public var to: String
    }

    /// What the Hide titles card shows: a project and whether it is a real one of the user's.
    public struct Hidden: Equatable, Sendable {
        public var name: String
    }

    public static let columnHeads = ["Name", "Tags", "In project", "Hide titles", "Hours · 26 weeks"]

    /// The bold words beside the big number: "projects in the last 26 weeks" (singular at 1).
    public static func countLabel(_ kind: NameKind, count: Int) -> String {
        let noun: String
        switch kind {
        case .sessions: noun = count == 1 ? "session" : "sessions"
        case .projects: noun = count == 1 ? "project" : "projects"
        case .folders: noun = count == 1 ? "Cowork folder" : "Cowork folders"
        }
        return "\(noun) in the last 26 weeks"
    }

    /// The sentence under it.
    public static func sentence(_ kind: NameKind) -> String {
        switch kind {
        case .projects:
            return "Name them the way you’d say them, tag them, move sessions between them, or hide a project’s titles. Every change shows up in Week, Month, Trends and your reports."
        case .sessions:
            return "Give a session a name you’d say out loud, tag it, or move it to another project. A “starts with” rule names every session that begins the same way. Every change shows up in Week, Month, Trends and your reports."
        case .folders:
            return "Name a Cowork folder the way you’d say it, tag it, or move it to a project. Every change shows up in Week, Month, Trends and your reports."
        }
    }

    // MARK: The three cards

    /// The Rename card's example: a row the user really renamed, else the mockup's.
    public static func renameExample(_ rows: [NameRow]) -> Rename {
        for row in rows {
            if let name = row.entry.name, !name.isEmpty, row.ruleKey == nil, name != row.key { return Rename(from: row.key, to: name) }
        }
        return Rename(from: "tide-tables-v2-main", to: "tide-tables")
    }

    public static func renameBody(_ kind: NameKind) -> String {
        switch kind {
        case .projects, .sessions:
            return "Folders and session titles become the names you use. A “starts with” rule catches every session like it."
        case .folders:
            return "A Cowork folder’s name becomes the name you use, in Week, Month and your reports."
        }
    }

    /// The tags in use, most used first, up to three; "feature", "bug", "docs" when none are.
    public static func tagExamples(_ rows: [NameRow]) -> [String] {
        var counts: [String: Int] = [:]
        var order: [String] = []
        for tag in rows.flatMap({ $0.entry.tags ?? [] }) {
            if counts[tag] == nil { order.append(tag) }
            counts[tag, default: 0] += 1
        }
        guard !order.isEmpty else { return ["feature", "bug", "docs"] }
        let ranked = order.enumerated().sorted { a, b in
            let (ca, cb) = (counts[a.element] ?? 0, counts[b.element] ?? 0)
            return ca != cb ? ca > cb : a.offset < b.offset
        }
        return ranked.prefix(3).map(\.element)
    }

    public static func tagBody(_ kind: NameKind) -> String {
        "Trends adds hours up by tag, so you can see how much of the month went to bugs."
    }

    /// The Hide titles card's example: a project whose titles are hidden, else the mockup's "Side projects".
    public static func hiddenExample(_ rows: [NameRow]) -> Hidden {
        for row in rows where row.kind == .projects && row.entry.hideTitles == true {
            return Hidden(name: PanesCopy.displayTitle(row))
        }
        return Hidden(name: "Side projects")
    }

    public static func hideBody(_ kind: NameKind) -> String {
        "The hours still count; the titles stay off your calendar pictures and reports."
    }

    // MARK: The table

    /// A project's colour number by its hours in the last 26 weeks: the biggest is 0 … the sixth 5, every other 6.
    /// `projectRows` are the Projects tab's rows; ties keep their order.
    public static func projectRanks(_ projectRows: [NameRow]) -> [String: Int] {
        let ordered = projectRows.enumerated().sorted { a, b in
            a.element.seconds != b.element.seconds ? a.element.seconds > b.element.seconds : a.offset < b.offset
        }
        var out: [String: Int] = [:]
        for (rank, item) in ordered.enumerated() where out[item.element.key] == nil { out[item.element.key] = min(rank, 6) }
        return out
    }

    /// The colour number of a row: a project by its own rank, a session or folder by the project it sits in (6 when unknown).
    public static func colourIndex(_ row: NameRow, ranks: [String: Int]) -> Int {
        ranks[row.kind == .projects ? row.key : row.currentProject] ?? 6
    }

    /// The column heads: without "Hide titles" where the tab has no such switch.
    public static func heads(_ kind: NameKind) -> [String] {
        kind == .projects ? columnHeads : columnHeads.filter { $0 != "Hide titles" }
    }

    /// How full a row's water bar is, to scale of the longest row (0 to 1).
    public static func barFraction(_ seconds: TimeInterval, longest: TimeInterval) -> Double {
        guard longest > 0, seconds > 0 else { return 0 }
        return min(seconds / longest, 1)
    }

    /// The table's footer line.
    public static let footer = "Rename by title or by a “starts with” rule, tag, move sessions between projects, and hide a project’s titles."
}
