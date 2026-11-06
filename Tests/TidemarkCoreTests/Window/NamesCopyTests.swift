import Foundation
import Testing
@testable import TidemarkCore

@Suite struct NamesCopyTests {
    private func row(_ key: String, kind: NameKind = .projects, name: String? = nil, tags: [String]? = nil,
                     hide: Bool? = nil, rule: String? = nil, seconds: TimeInterval = 3600) -> NameRow {
        NameRow(id: key, kind: kind, key: key, entry: NameEntry(name: name, tags: tags, project: nil, hideTitles: hide),
                ruleKey: rule, seconds: seconds, currentProject: key)
    }

    @Test func countLabelNamesTheTabAndIsSingularAtOne() {
        #expect(NamesCopy.countLabel(.projects, count: 6) == "projects in the last 26 weeks")
        #expect(NamesCopy.countLabel(.projects, count: 1) == "project in the last 26 weeks")
        #expect(NamesCopy.countLabel(.sessions, count: 12) == "sessions in the last 26 weeks")
        #expect(NamesCopy.countLabel(.sessions, count: 1) == "session in the last 26 weeks")
        #expect(NamesCopy.countLabel(.folders, count: 3) == "Cowork folders in the last 26 weeks")
        #expect(NamesCopy.countLabel(.folders, count: 1) == "Cowork folder in the last 26 weeks")
    }

    @Test func eachTabHasItsOwnSentence() {
        #expect(NamesCopy.sentence(.projects).hasPrefix("Name them the way you’d say them"))
        #expect(NamesCopy.sentence(.sessions).contains("starts with"))
        #expect(NamesCopy.sentence(.folders).contains("Cowork folder"))
        #expect(NamesCopy.sentence(.sessions) != NamesCopy.sentence(.folders))
    }

    @Test func renameExampleIsARealRenameElseTheMockups() {
        let real = [row("a"), row("tide-tables-v2-main", name: "tide-tables"), row("b", name: "b")]
        #expect(NamesCopy.renameExample(real) == NamesCopy.Rename(from: "tide-tables-v2-main", to: "tide-tables"))
        let own = [row("Email Brief Daily*", kind: .sessions, name: "Daily brief", rule: "Email Brief Daily*"), row("x", name: "x")]
        #expect(NamesCopy.renameExample(own) == NamesCopy.Rename(from: "tide-tables-v2-main", to: "tide-tables"))
        let mine = [row("harbor-labs-web", name: "harbor-site")]
        #expect(NamesCopy.renameExample(mine) == NamesCopy.Rename(from: "harbor-labs-web", to: "harbor-site"))
    }

    @Test func tagExamplesAreTheTagsInUseMostUsedFirstUpToThree() {
        #expect(NamesCopy.tagExamples([]) == ["feature", "bug", "docs"])
        #expect(NamesCopy.tagExamples([row("a"), row("b", tags: [])]) == ["feature", "bug", "docs"])
        let rows = [row("a", tags: ["x", "y"]), row("b", tags: ["y"]), row("c", tags: ["z", "w", "y", "x"])]
        #expect(NamesCopy.tagExamples(rows) == ["y", "x", "z"])
        #expect(NamesCopy.tagExamples([row("a", tags: ["only"])]) == ["only"])
    }

    @Test func hiddenExampleIsAHiddenProjectElseTheMockups() {
        #expect(NamesCopy.hiddenExample([row("a")]).name == "Side projects")
        #expect(NamesCopy.hiddenExample([row("a"), row("secret", name: "Quiet", hide: true)]).name == "Quiet")
        #expect(NamesCopy.hiddenExample([row("t", kind: .sessions, hide: true)]).name == "Side projects")
        #expect(NamesCopy.hiddenExample([row("p", hide: false)]).name == "Side projects")
    }

    @Test func barFractionIsToScaleOfTheLongestRow() {
        #expect(NamesCopy.barFraction(50, longest: 100) == 0.5)
        #expect(NamesCopy.barFraction(100, longest: 100) == 1)
        #expect(NamesCopy.barFraction(0, longest: 100) == 0)
        #expect(NamesCopy.barFraction(10, longest: 0) == 0)
        #expect(NamesCopy.barFraction(200, longest: 100) == 1)
    }

    @Test func tableHeadsAndCardWordsAreTheMockups() {
        #expect(NamesCopy.columnHeads == ["Name", "Tags", "In project", "Hide titles", "Hours · 26 weeks"])
        #expect(NamesCopy.tagBody(.projects).hasPrefix("Trends adds hours up by tag"))
        #expect(NamesCopy.hideBody(.projects) == "The hours still count; the titles stay off your calendar pictures and reports.")
        #expect(NamesCopy.renameBody(.projects).hasPrefix("Folders and session titles become the names you use."))
        #expect(NamesCopy.renameBody(.folders).contains("Cowork folder"))
    }

    @Test func projectsAreColouredByTheirRankInHours() {
        var rows = [row("small", seconds: 10), row("big", seconds: 500), row("mid", seconds: 100)]
        for i in 0..<5 { rows.append(row("p\(i)", seconds: Double(5 - i))) }
        let ranks = NamesCopy.projectRanks(rows)
        #expect(ranks["big"] == 0)
        #expect(ranks["mid"] == 1)
        #expect(ranks["small"] == 2)
        #expect(ranks["p0"] == 3)
        #expect(ranks["p2"] == 5)
        #expect(ranks["p3"] == 6)
        #expect(ranks["p4"] == 6)
    }

    @Test func sessionsAndFoldersTakeTheirProjectsColour() {
        let ranks = NamesCopy.projectRanks([row("a", seconds: 5), row("tide-tables", seconds: 50)])
        #expect(NamesCopy.colourIndex(row("tide-tables"), ranks: ranks) == 0)
        var session = row("Fix it", kind: .sessions)
        session.currentProject = "tide-tables"
        #expect(NamesCopy.colourIndex(session, ranks: ranks) == 0)
        session.currentProject = "a"
        #expect(NamesCopy.colourIndex(session, ranks: ranks) == 1)
        session.currentProject = "unknown"
        #expect(NamesCopy.colourIndex(session, ranks: ranks) == 6)
    }

    @Test func headsDropHideTitlesOffTheProjectsTab() {
        #expect(NamesCopy.heads(.projects).count == 5)
        #expect(NamesCopy.heads(.sessions) == ["Name", "Tags", "In project", "Hours · 26 weeks"])
        #expect(NamesCopy.heads(.folders).contains("Hide titles") == false)
    }
}
