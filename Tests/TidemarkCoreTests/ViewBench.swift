import AppKit
import Foundation
import SwiftUI
import Testing
@testable import Tidemark
@testable import TidemarkCore

/// Round 26's view benchmark: opt in with TIDEMARK_BENCH=1 (never on CI). Hosts the main window offscreen at 1180 × 760 (as the
/// renders do; nothing is shown or launched) with a heavy user made in memory, and times what SwiftUI spends building, laying out
/// and drawing each pane and redrawing after a change. Median of 5, milliseconds.
@MainActor
@Suite(.enabled(if: ProcessInfo.processInfo.environment["TIDEMARK_BENCH"] == "1")) struct ViewBench {
    // MARK: Heavy users

    static func orgs() -> [Org] { [Org(id: "org-personal", name: "Personal"), Org(id: "org-harbor", name: "Harbor Labs"), Org(id: "org-studio", name: "Studio")] }

    /// 3 plans, a reading a minute for 34 days each, model limits and 5-hour windows.
    static func readings(end: Date, days: Int = 34) -> [Reading] {
        var out: [Reading] = []
        let week: TimeInterval = 7 * 86400
        let anchor = end.addingTimeInterval(-3.2 * 86400)
        for (i, org) in orgs().enumerated() {
            let pace = 0.8 + 0.35 * Double(i)
            let minutes = days * 1440
            for m in stride(from: minutes, through: 0, by: -1) {
                let t = end.addingTimeInterval(-Double(m) * 60)
                let index = floor(t.timeIntervalSince(anchor) / week)
                let start = anchor.addingTimeInterval(index * week)
                let progress = t.timeIntervalSince(start) / week
                let wobble = 1 + 0.15 * sin(Double(m) / 300 + Double(i))
                let used = min(99, progress * 100 * pace * wobble)
                let block = floor(t.timeIntervalSince(anchor) / (5 * 3600))
                let sessionStart = anchor.addingTimeInterval(block * 5 * 3600)
                let within = t.timeIntervalSince(sessionStart) / (5 * 3600)
                out.append(Reading(time: t, org: org.id, session: min(100, within * 70 * wobble),
                                   sessionResetsAt: sessionStart.addingTimeInterval(5 * 3600), week: used,
                                   weekResetsAt: start.addingTimeInterval(week),
                                   scoped: ["Fable": used * 0.5, "Haiku": used * 0.2],
                                   scopedResetsAt: [:]))
            }
        }
        return out
    }

    static func usageModel(settings: Tidemark.Settings) -> AppModel {
        let url = tempDir().appendingPathComponent("history.jsonl")
        let store = HistoryStore(url: url)
        let end = Date()
        let all = readings(end: end)
        try? store.append(all)
        let model = AppModel(settings: settings, store: store)
        let orgs = orgs()
        model.setAvailableOrgs(orgs, claudeCodeOrg: orgs[0].id)
        model.ingest(UsageRound.Outcome(readings: orgs.compactMap { o in all.last { $0.org == o.id } }, failures: []),
                     claudeCodeOrg: orgs[0].id, at: end)
        model.hooksConnected = true
        model.sessionsChanged([LiveSession(pid: getpid(), mood: .thinking, time: Date())])
        return model
    }

    static func settings() -> Tidemark.Settings {
        let defaults = UserDefaults(suiteName: tempDir().appendingPathComponent("settings").path)!
        let settings = Tidemark.Settings(defaults: defaults)
        settings.sourcesChosen = true
        settings.weekStart = .monday
        settings.showModelRows = true
        settings.showSessionRows = true
        return settings
    }

    static func store() -> CalendarStore {
        let store = CalendarStore(folder: tempDir(), home: fakeHome(), environment: [:], runner: NoRunner(), calendar: newYork)
        try? store.absorb(SyntheticUser.sessions(), throwing: true)
        try? store.replaceNames(SyntheticUser.names())
        _ = store.computer()
        return store
    }

    // MARK: Rig

    @MainActor final class Rig {
        let model: AppModel
        let calendar: CalendarViewModel
        let state = MainState()
        let window: NSWindow
        var view: NSView { window.contentView! }

        init(section: MainSection, store: CalendarStoring, model: AppModel, settings: Tidemark.Settings) {
            self.model = model
            calendar = CalendarViewModel(store: store, settings: settings, now: { SyntheticUser.now })
            state.section = section
            let root = MainView(state: state, model: model, calendar: calendar, copy: CopyState(), actions: .none, onCopy: {})
            let host = NSHostingController(rootView: AnyView(root))
            host.sizingOptions = []
            window = NSWindow(contentViewController: host)
            window.title = "Tidemark"
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            window.isReleasedWhenClosed = false
            window.setContentSize(NSSize(width: 1180, height: 760))
            window.appearance = NSAppearance(named: .aqua)
            calendar.visibleSection = { [state] in state.section }
        }

        /// Lets go of the hosted view, so it stops watching the model (every window left alive redraws on every change).
        func dispose() {
            window.contentViewController = nil
            window.close()
        }

        /// What the display cycle does after a change: SwiftUI's update, layout, and drawing.
        func settle() {
            for _ in 0..<3 { RunLoop.main.run(mode: .default, before: Date()) }
            let content = window.contentView!.superview ?? window.contentView!
            content.layoutSubtreeIfNeeded()
            content.displayIfNeeded()
            if let rep = content.bitmapImageRepForCachingDisplay(in: content.bounds) { content.cacheDisplay(in: content.bounds, to: rep) }
            for _ in 0..<2 { RunLoop.main.run(mode: .default, before: Date()) }
            content.layoutSubtreeIfNeeded()
        }
    }

    static func ms(_ runs: Int = 5, _ body: () -> Void) -> Double {
        var times: [Double] = []
        for _ in 0..<runs {
            let d = ContinuousClock().measure(body)
            times.append(Double(d.components.seconds) * 1000 + Double(d.components.attoseconds) / 1e15)
        }
        return times.sorted()[times.count / 2]
    }

    static func counted(_ body: () -> Void) -> String {
        ViewCount.hits = [:]
        body()
        let list = ViewCount.hits.sorted { $0.key < $1.key }.map { "\($0.key)×\($0.value)" }.joined(separator: " ")
        return list.isEmpty ? "none" : list
    }

    @Test func table() {
        var rows: [(String, String)] = []
        let progress = ProcessInfo.processInfo.environment["TIDEMARK_BENCH_OUT"].map { $0 + ".progress" }
        func log(_ name: String, _ value: String) {
            rows.append((name, value))
            if let progress, let data = (name + " " + value + "\n").data(using: .utf8) {
                if let h = FileHandle(forWritingAtPath: progress) { h.seekToEndOfFile(); h.write(data); try? h.close() }
                else { FileManager.default.createFile(atPath: progress, contents: data) }
            }
        }
        func add(_ name: String, _ ms: Double) { log(name, String(format: "%9.2f", ms)) }
        let only = ProcessInfo.processInfo.environment["TIDEMARK_BENCH_ONLY"]
        func want(_ part: String) -> Bool { only == nil || only == part }
        let settings = Self.settings()
        let model = Self.usageModel(settings: settings)
        let store = Self.store()
        func rig(_ section: MainSection) -> Rig { Rig(section: section, store: store, model: model, settings: settings) }

        // The first layout and draw of each pane: a window already open on another pane, then the click.
        func firstShow(_ name: String, _ section: MainSection, from: MainSection, prepare: ((Rig) -> Void)? = nil) {
            var times: [Double] = []
            for _ in 0..<5 {
                let r = rig(from)
                r.settle()
                prepare?(r)
                let d = ContinuousClock().measure { r.state.section = section; r.settle() }
                times.append(Double(d.components.seconds) * 1000 + Double(d.components.attoseconds) / 1e15)
                r.dispose()
            }
            add("first show: " + name, times.sorted()[2])
        }
        if want("panes") {
        firstShow("Usage (3 plans)", .usage, from: .week)
        firstShow("Week", .week, from: .usage)
        firstShow("Month", .month, from: .usage)
        firstShow("Trends", .trends, from: .usage)
        }
        if want("names") { firstShow("Names: Sessions", .names, from: .usage)
        firstShow("Names: Projects", .names, from: .usage) { r in r.calendar.namesPane.kind = .projects }
        firstShow("Names: Cowork folders", .names, from: .usage) { r in r.calendar.namesPane.kind = .folders }
        }
        if want("panes") {
        firstShow("Trend detail", .trends, from: .usage) { r in
            r.calendar.trendsPane.open = r.calendar.trendsPane.trends.rows.first?.name
        }
        add("window open on Usage (build + first draw)", Self.ms { let r = rig(.usage); r.settle(); r.dispose() })
        }
        if want("names") {

        // Names: switching tabs on an open pane.
        let names = rig(.names)
        names.settle(); names.settle()
        let nrows = names.calendar.namesPane.rows.count
        log("  (Sessions tab rows)", String(format: "%9d", nrows))
        add("Names: Sessions -> Projects", Self.ms(5) {
            names.calendar.namesPane.kind = .projects; names.settle()
            names.calendar.namesPane.kind = .sessions; names.settle()
        } / 2)
        add("Names: -> Cowork folders", Self.ms(5) {
            names.calendar.namesPane.kind = .folders; names.settle()
            names.calendar.namesPane.kind = .sessions; names.settle()
        } / 2)
        // One name edit (what Return in a name field does): store apply, reload, every row redrawn.
        var n = 0
        add("Names: one rename saved (Sessions)", Self.ms(5) {
            n += 1
            let row = names.calendar.namesPane.rows[3]
            names.calendar.namesPane.setName("Renamed \(n)", row: row)
            names.settle()
        })
        log("  (bodies for one rename)", Self.counted {
            names.calendar.namesPane.setName("Renamed again", row: names.calendar.namesPane.rows[5]); names.settle()
        })

        names.dispose()
        }

        if only == "loop" {
            let r = rig(.usage); r.settle(); r.settle()
            var flip = true
            let end = Date().addingTimeInterval(Double(ProcessInfo.processInfo.environment["TIDEMARK_BENCH_SECONDS"] ?? "12") ?? 12)
            while Date() < end {
                flip.toggle()
                model.sessionsChanged([LiveSession(pid: getpid(), mood: flip ? .thinking : .tool, time: Date())])
                for _ in 0..<3 { RunLoop.main.run(mode: .default, before: Date()) }
                r.window.contentView!.layoutSubtreeIfNeeded()
            }
            r.dispose()
        }
        if want("usage") && only != "loop" {
        // Usage.
        let usage = rig(.usage)
        usage.settle(); usage.settle()
        func chosen() -> UsageSelection? { nil }
        add("Usage: idle settle (noise floor)", Self.ms { usage.settle() })
        add("Usage: another plan card chosen", Self.ms(5) {
            usage.state.plan = ViewBench.orgs()[1].id; usage.settle()
            usage.state.plan = ViewBench.orgs()[0].id; usage.settle()
        } / 2)
        usage.state.plan = ViewBench.orgs()[0].id
        usage.settle()
        if let chosen = UsageSelection.current {
            add("Usage: limit tab Week -> model -> 5 hours", Self.ms(5) {
                chosen.kind = .model("Fable"); usage.settle()
                chosen.kind = .session; usage.settle()
                chosen.kind = .week; usage.settle()
            } / 3)
            add("Usage: Now -> Last week -> Now", Self.ms(5) {
                chosen.lastWeek = true; usage.settle()
                chosen.lastWeek = false; usage.settle()
            } / 2)
        }
        let tides = usage
        _ = tides
        add("Usage: one app tick (now changes)", Self.ms { model.tick(); usage.settle() })
        log("  (bodies for one tick)", Self.counted { model.tick(); usage.settle() })
        var mood = true
        add("Usage: one Claude Code mood change", Self.ms {
            mood.toggle()
            model.sessionsChanged([LiveSession(pid: getpid(), mood: mood ? .thinking : .tool, time: Date())]); usage.settle()
        })
        log("  (bodies for one mood change)", Self.counted {
            mood.toggle()
            model.sessionsChanged([LiveSession(pid: getpid(), mood: mood ? .thinking : .tool, time: Date())]); usage.settle()
        })
        let orgs = Self.orgs()
        var t = Date()
        add("Usage: one poll result arrives", Self.ms {
            t = t.addingTimeInterval(60)
            let r = orgs.compactMap { o -> Reading? in
                guard var x = model.latest[o.id] else { return nil }
                x.time = t; x.week = min(99, x.week + 0.05); return x
            }
            model.ingest(UsageRound.Outcome(readings: r, failures: []), claudeCodeOrg: orgs[0].id, at: t); usage.settle()
        })
        log("  (bodies for one ambient tick, Usage)", Self.counted { AmbientClock.current?.bump(); usage.settle() })
        add("Usage: one ambient tick", Self.ms { AmbientClock.current?.bump(); usage.settle() })

        usage.dispose()
        // A calendar pane on screen: the app tick, a poll and a mood change reach it too.
        let week = rig(.week)
        week.settle(); week.settle()
        add("Week: idle settle (noise floor)", Self.ms { week.settle() })
        add("Week: one app tick", Self.ms { model.tick(); week.settle() })
        log("  (bodies for one tick, Week)", Self.counted { model.tick(); week.settle() })
        add("Week: one mood change", Self.ms {
            mood.toggle()
            model.sessionsChanged([LiveSession(pid: getpid(), mood: mood ? .thinking : .tool, time: Date())]); week.settle()
        })
        add("Week: one poll result", Self.ms {
            t = t.addingTimeInterval(60)
            let r = orgs.compactMap { o -> Reading? in
                guard var x = model.latest[o.id] else { return nil }
                x.time = t; x.week = min(99, x.week + 0.05); return x
            }
            model.ingest(UsageRound.Outcome(readings: r, failures: []), claudeCodeOrg: orgs[0].id, at: t); week.settle()
        })
        add("Week: one ambient tick", Self.ms { AmbientClock.current?.bump(); week.settle() })
        log("  (bodies for one ambient tick, Week)", Self.counted { AmbientClock.current?.bump(); week.settle() })
        week.dispose()
        let nm = rig(.names); nm.settle(); nm.settle()
        add("Names: one app tick", Self.ms { model.tick(); nm.settle() })
        log("  (bodies for one tick, Names)", Self.counted { model.tick(); nm.settle() })
        add("Names: one mood change", Self.ms {
            mood.toggle()
            model.sessionsChanged([LiveSession(pid: getpid(), mood: mood ? .thinking : .tool, time: Date())]); nm.settle()
        })
        add("Names: one ambient tick", Self.ms { AmbientClock.current?.bump(); nm.settle() })

        nm.dispose()
        }
        var text = "\n--- Tidemark view benchmark (1180 x 760, 3 plans x 34 days of readings, 52 weeks x 80 sessions; median of 5, ms) ---\n"
        for (name, value) in rows { text += name.padding(toLength: 46, withPad: " ", startingAt: 0) + value + "\n" }
        print(text)
        if let path = ProcessInfo.processInfo.environment["TIDEMARK_BENCH_OUT"] { try? text.write(toFile: path, atomically: true, encoding: .utf8) }
    }
}
