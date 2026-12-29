import AppKit
import SwiftUI
import TidemarkCore

/// The widget and the vertical strip, in every state.
enum WidgetShots: ShotProvider {
    static var section: (title: String, about: String) {
        ("The widget and the strip", "The horizontal widget beside the Dock, on the theme's desktop gradient, 560 points wide unless the state says otherwise (`widget-*`): each plan its own water card with clear desktop between cards (name, the 5-hour used % big, the week's % and its reset small on the right, \"5h ↺\" and the 5-hour reset under; the water fills the whole card behind the words, its level the week's, and the words the water covers turn white; the right-click menu's Big number and Water shows swap the limits: `big-week`, `water-five`); the bar shows no verdicts, Claude Code chip, switch band or week band, so the shots that used to show those (`advice*`, `week-band-*`, `claude-on-hidden-plan`, `two-plans-no-week`, `*-week-off`) now look like `two-plans` and say so. Claude Code working on a plan shows as bubbles in its water (still positions in renders). Image renders draw one still, settled frame. The cards sit under the sky of the time of day (Settings → Widget → Sky follows the time of day): a face from peach dawn, pale blue day, purple-orange sunset or navy night, ink to suit, a sun or moon top right with its halo, stars at sunset and night, the sun or moon's path as short dashes in the open water under the words, and a glint along the front wave's crest; a plan that is out brims, with a shimmering top edge and a red glow from below. Renders catch the render moment, 11:32 AM (day) unless the shot says otherwise: `widget-sky-dawn`, `-day`, `-sunset`, `-night` show three plans (Personal working, Harbor Labs idle, Lighthouse Co out) under each, 376 points wide. Idle cards move gently on screen (waves drifting and swaying, the halo breathing, stars twinkling, dashes flickering), redrawn at most 8 times a second (15 while Claude Code works); stills show one settled moment. With plan limits off the widget is two cards: Claude Code's status, and the week (its hours big, the busiest project and its hours, each day as a small column of water). `strip-*` is the widget as a strip on a side edge: the same water cards stacked with 8 points between, 112 points wide (the full card, the week's reset the day alone) or 64 (the compact card: shape and first letter, the big %, then the other limit); with plan limits off the same two cards stacked.")
    }

    @MainActor static func shots(_ stage: RenderStage) -> [Shot] {
        widgetShots(stage) + stripShots(stage)
    }

    /// Every way a refresh can fail, with its file-name part.
    private static let problems: [(String, RefreshProblem)] = [
        ("offline", .offline), ("blocked", .blocked), ("unreadable", .changedShape(details: "")), ("refused", .refused),
        ("http-503", .http(503)), ("no-weekly-limit", .noWeeklyLimit),
    ]

    private static func widget(_ state: String, _ about: String, width: CGFloat = 560, _ make: @escaping RenderMake) -> Shot {
        Shot(screen: "widget", state: state, about: about) { dark in
            Renderer.picture(RenderWidgetScene(model: make(), width: width), dark: dark)
        }
    }

    /// The widget's and Usage's states before any reading: name, what it shows, how to build it. Plan
    /// limits are on in all of them (they are what the widget has nothing to show for).
    static func unread(_ stage: RenderStage) -> [(String, String, RenderMake)] {
        // Plan limits on, and Claude Code's hooks connected with nothing running: the status shows "Idle".
        func on(_ make: @escaping RenderMake) -> RenderMake {
            { let m = make(); m.settings.planLimits = true; m.hooksConnected = true; return m }
        }
        return [("signed-out", "Signed out of claude.ai: \"Sign in to claude.ai\" and Sign in…", on(stage.signedOut)),
                ("loading", "Signed in, before the first reading: \"Loading usage…\"", on(stage.model)),
                ("no-orgs", "Signed in, but the account has no plans: it says so instead of loading for good",
                 on({ stage.refreshed([], UsageRound.Outcome()) }))]
        + problems.map { name, problem in
            ("cant-read-\(name)", "Nothing could be read: \(GlanceCopy.problem(problem).title)", on({ stage.cantRead(problem) }))
        }
    }

    private static func widgetShots(_ stage: RenderStage) -> [Shot] {
        var shots = unread(stage).map { widget($0.0, $0.1, $0.2) }
        let (personal, harbor, lighthouse) = (DemoData.personal, DemoData.harbor, DemoData.lighthouse)
        shots += [
            widget("limits-off", "Plan limits off: two cards, Claude Code's status and the week (hours big, busiest project, a column of water per day, today's crest brighter, days to come a faint dash)", width: 280) {
                let m = stage.mock([], mood: .tool, week: stage.mockWeek()); m.settings.planLimits = false; return m
            },
            widget("one-plan", "One plan, Personal, as one water card (week 58%, 5-hour 34%), bubbles in the water: Claude Code is using it", width: 320) {
                stage.mock([.personal], mood: .thinking)
            },
            widget("two-plans", "Two plans as two water cards: Personal fine (green dot), Harbor Labs running low (triangle; the old corner glow gives way to the sun); Personal's water has bubbles; words turn white where the water covers them") {
                stage.mock([.personal, .harbor], mood: .thinking, week: stage.mockWeek())
            },
            widget("two-plans-no-week", "The same without a week calendar: identical to two-plans now (the bar has no week band)") { stage.mock([.personal, .harbor], mood: .thinking) },
            widget("two-plans-week-off", "Show the week turned off: identical to two-plans now (the bar has no week band)") {
                let m = stage.mock([.personal, .harbor], mood: .thinking, week: stage.mockWeek()); m.settings.showWeekBand = false; return m
            },
            widget("narrow-badge", "Your width (248 points): two water cards 120 points wide, the round 12 target; compare with the mockup", width: 248) {
                stage.mock([.personal, .harbor], mood: .permission)
            },
            widget("big-week", "Setting Big number = Week (water = Week): the week is the big number, the 5 hours sit small on the right and the week's reset is the row under; your width (248 points)", width: 248) {
                let m = stage.mock([.personal, .harbor], mood: .permission); m.settings.bigNumber = .week; m.settings.waterShows = .week; return m
            },
            widget("water-five", "Setting Water shows = 5 hours (big number = 5 hours): the water is the 5-hour % (full only when the week is out); your width (248 points)", width: 248) {
                let m = stage.mock([.personal, .harbor], mood: .permission); m.settings.bigNumber = .fiveHours; m.settings.waterShows = .fiveHours; return m
            },
            widget("claude-on-hidden-plan", "Claude Code is on a plan that isn't shown: nothing at the start any more, so this looks like two-plans without bubbles", width: 520) {
                stage.mock([.personal, .harbor], mood: .thinking, claudeCode: DemoData.lighthouse)
            },
            widget("three-plans", "Three water cards, Lighthouse Co's 5-hour window at 82% (\"full 12:25pm\")", width: 700) {
                stage.mock([.personal, .harbor, .lighthouse], mood: .tool)
            },
            widget("out", "One plan out: its card is full of water (all words white) that brims, a shimmering top edge and a red glow rising from below, and a square; the big number reads Out, the right block \"7d 100%\" over when it is back, no 5-hour row") {
                stage.mock([.personal, .harborOut], mood: .permission, week: stage.mockWeek())
            },
            widget("not-started", "A week that hasn't started: no water, ordinary words, no week reset", width: 360) {
                stage.mock([.fresh], mood: .idle)
            },
            widget("three-digits", "A plan at 100%: the card is full of water and reads Out; the week's % and reset sit on the right", width: 320) {
                stage.mock([.harborOut], mood: .done)
            },
            widget("org-cant-be-read", "Harbor Labs couldn't be read this round (access refused): its card says so, no water; Personal's reads as normal") {
                let m = stage.mock([.personal, .harbor], mood: .idle, failing: [DemoData.harbor: .refused]); return m
            },
            widget("stale", "Every reading over 10 minutes old: hollow shapes, dimmed numbers, water faint (35%) and still, the words ordinary") {
                stage.mock([.personal, .harbor], mood: .idle, readAge: 50 * 60)
            },
            widget("one-plan-stale", "Harbor Labs's reading went stale while Personal's stayed fresh: only its card is dimmed and hollow") {
                stage.mock([.personal, .harbor], mood: .idle, readAges: [DemoData.harbor: 50 * 60])
            },
            widget("advice", "Switch advice: no band on the bar any more, so this looks like two-plans (Personal's 5-hour at 85%)", width: 600) {
                stage.mock([.personalBusy, .harbor], mood: .tool)
            },
            widget("advice-narrow-band", "Switch advice at 330 points: no band on the bar any more, two cards", width: 330) {
                stage.mock([.personalBusy, .harbor], mood: .tool)
            },
            widget("long-names", "Sixty-character plan names truncate with an ellipsis; the next card stays clear", width: 560) {
                stage.mock([.personal.named("Northern Harbor Maritime Research Laboratories, Lighthouse Division"),
                            .harbor.named("港湾研究所 — 灯台部門 — 潮汐表プロジェクト 🌊 Harbor Labs Extended Edition")], mood: .thinking)
            },
            widget("week-band-stale", "A stale week calendar: no band on the bar any more, so this looks like two-plans") {
                stage.mock([.personal, .harbor], mood: .thinking,
                           week: stage.mockWeek { $0.generated = stage.now.addingTimeInterval(-3 * 86400) })
            },
            widget("week-band-problems", "A week calendar with a problem: no band on the bar any more, so this looks like two-plans") {
                stage.mock([.personal, .harbor], mood: .thinking,
                           week: stage.mockWeek { $0.problems = [.init(title: "The nightly build didn't run")] })
            },
            widget("in-use-effect", "Claude Code works on Personal: bubbles rise in its water (fixed positions in renders); Harbor Labs has none") {
                let m = stage.mock([.personal, .harbor], mood: .tool, working: true); return m
            },
        ]
        _ = (personal, harbor, lighthouse)
        // The sky at each hour of the day: Personal with Claude Code working (choppy, bubbles), Harbor Labs idle, and
        // Lighthouse Co out (full, brimming, a red glow), 376 points wide so the three cards are 120 each.
        let skies: [(SkyBand, String)] = [
            (.dawn, "Dawn (5 to 8 AM): a peach sky, dark ink, a low pale sun and warm water"),
            (.day, "Day (8 AM to 5 PM): a pale blue sky, dark ink, a high sun"),
            (.sunset, "Sunset (5 to 8 PM): a deep purple sky fading to orange, light ink, a large orange sun, three stars"),
            (.night, "Night (8 PM to 5 AM): a navy sky, light ink, a crescent moon, eleven stars"),
        ]
        for (band, about) in skies {
            shots.append(Shot(screen: "widget", state: "sky-\(band.rawValue)",
                              about: "\(about); the sun or moon's path on the water; Personal working, Harbor Labs idle, Lighthouse Co out (376 points)") { dark in
                let model = stage.mock([.personal, .harbor, .lighthouseOut], mood: .thinking)
                return Renderer.picture(RenderWidgetScene(model: model, width: 376)
                    .environment(\.waterRenderMotion, ReadmeShots.choppyPeak)
                    .environment(\.renderSkyBand, band), dark: dark)
            })
        }
        // The pace mark in each style, Personal under its mark (78%) and Harbor Labs over it (57%), by day and by night.
        for band in [SkyBand.day, .night] {
            for mark in [PaceMark.edges, .line, .ghost] {
                let sky = band == .day ? "day sky" : "night sky"
                shots.append(Shot(screen: "widget", state: "pace-\(band == .day ? "" : "night-")\(mark.rawValue)",
                                  about: "Pace mark \"\(mark.label)\" under the \(sky) (248 points): Personal at 58% with the mark at 78% (the water under it), Harbor Labs at 81% with the mark at 57% (the water over it); the mark shows where the week's water would stand now at an even pace") { dark in
                    let model = stage.mock([.personalPace, .harborPace], mood: .thinking)
                    model.settings.paceMark = mark
                    return Renderer.picture(RenderWidgetScene(model: model, width: 248)
                        .environment(\.renderSkyBand, band), dark: dark)
                })
            }
        }
        for (name, width) in [("xs", 116), ("s", 200), ("m", 290), ("l", 400), ("xl", 560)] as [(String, CGFloat)] {
            let model = { stage.mock([.personal, .harbor], mood: .thinking) }
            let card = WaterLayout.cardWidth(total: Double(width), count: 2)
            let form = WaterLayout.isCompact(cardWidth: card) ? ", the compact form" : ""
            shots.append(widget("size-\(name)", "Two water cards in \(Int(width)) points: each \(Int(card)) points wide\(form)", width: width, model))
        }
        // The widget at the heights real Docks give it: 16 pt is an auto-hiding Dock at its smallest, 64 and 72 pt
        // are Large icons. Height and scale are DockFit's own, so the slots are checked against what they get.
        let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
        for (tile, reserved) in [(16.0, 0.0), (64.0, 106.0), (72.0, 114.0)] {
            let visible = CGRect(x: 0, y: reserved, width: 1512, height: 944 - reserved)
            let height = DockFit.height(screen: screen, visible: visible, tileSize: tile)
            let scale = DockFit.contentScale(screen: screen, visible: visible, tileSize: tile)
            for (name, width) in [("full", 560), ("narrow", 248)] as [(String, CGFloat)] {
                shots.append(widget("dock-\(Int(tile))-\(name)", "Dock icons \(Int(tile)) pt: the bar is \(Int(height)) pt, contents scaled \(String(format: "%.2f", scale)), so the card has \(String(format: "%.1f", height / scale)) pt of room; the \(name) cards drop the \"5h ↺\" row first, then the week's reset line", width: width) {
                    let m = stage.mock([.personal, .harbor], mood: .thinking)
                    m.widgetHeight = CGFloat(height); m.widgetScale = CGFloat(scale)
                    return m
                })
            }
        }
        shots.append(widget("text-size-extra-large", "Text size Extra large (150%), 330 points wide: the same two cards, scaled", width: 330) {
            let m = stage.mock([.personal, .harbor], mood: .thinking); m.widgetScale = 1.5; m.widgetHeight = 82 * 1.5; return m
        })
        return shots
    }

    private static func stripShots(_ stage: RenderStage) -> [Shot] {
        func strip(_ state: String, _ about: String, width: CGFloat, _ make: @escaping RenderMake) -> Shot {
            Shot(screen: "strip", state: state, about: about) { dark in
                let model = make()
                model.vertical = true
                return Renderer.picture(RenderWidgetScene(model: model, width: width), dark: dark)
            }
        }
        var shots = [
            strip("narrow", "Two plans, narrow (64 points): two compact water cards, shape and first letter, the 5-hour % big, then \"7d 58%\"", width: 64) {
                stage.mock([.personal, .harbor], mood: .thinking)
            },
            strip("wide", "Two plans, wide (112 points): two full water cards, the week's reset the day alone (\"↺ Fri\")", width: 112) {
                stage.mock([.personal, .harbor], mood: .thinking)
            },
            strip("pace-edges", "Pace mark \"Edges\" on the wide strip: a pointer on each side edge where the week's water would stand at an even pace (Personal's mark above its 58%, Harbor Labs's under its 81%)", width: 112) {
                let m = stage.mock([.personalPace, .harborPace], mood: .thinking); m.settings.paceMark = .edges; return m
            },
            strip("advice-narrow", "Switch advice: no band on the strip any more, so this looks like the narrow strip", width: 64) { stage.mock([.personalBusy, .harbor], mood: .tool) },
            strip("advice-wide", "Switch advice: no band on the strip any more, so this looks like the wide strip", width: 112) {
                stage.mock([.personalBusy, .harbor], mood: .tool)
            },
            strip("three-plans", "Three plans, wide: three full cards stacked", width: 112) { stage.mock([.personal, .harbor, .lighthouse], mood: .tool) },
            strip("stale", "Every reading old: hollow shapes, dimmed numbers, faint water", width: 112) {
                stage.mock([.personal, .harbor], mood: .idle, readAge: 50 * 60)
            },
            strip("limits-off", "Plan limits off: the status card and the week card stacked", width: 112) {
                let m = stage.mock([], mood: .tool, week: stage.mockWeek()); m.settings.planLimits = false; return m
            },
        ]
        for (state, about, make) in unread(stage) {
            for (name, width) in [("narrow", 64), ("wide", 112)] as [(String, CGFloat)] {
                shots.append(strip("\(state)-\(name)", "\(about) (\(name))", width: width, make))
            }
        }
        return shots
    }

    @MainActor static func notes(_ stage: RenderStage) -> [String: String] {
        ["notifications.md": notifications(stage), "menus.md": widgetMenu(stage)]
    }

    /// Every notification Tidemark can post.
    private static func notifications(_ stage: RenderStage) -> String {
        let (personal, harbor) = (DemoData.personal, DemoData.harbor)
        let s = stage.scenarios
        // One demo state per reason the switch advice can give, with when it's given.
        let reasons: [(String, DemoScenario)] = [
            ("Claude Code's org is red with under 10% of its week left (Settings → Plans → Show thresholds)",
             stage.scenario([personal, harbor], [stage.reading(personal, week: 95, weekReset: 33.5),
                                                   stage.reading(harbor, week: 40, weekReset: 64.5)])),
            ("Claude Code's org, shared with the desktop app, has its 5-hour window at 80% or more", s[1]),
            ("Claude Code's org is the extra one and has its 5-hour window at 80% or more",
             stage.scenario([personal, harbor], [stage.reading(personal, week: 30, weekReset: 64.5, session: 10, sessionReset: 3),
                                                   stage.reading(harbor, week: 40, weekReset: 40, session: 85, sessionReset: 2)],
                            claudeCode: harbor)),
            ("The org shared with the desktop app is under its 15% buffer", s[4]),
            ("Another org's week resets sooner, so its tokens would expire unused", s[2]),
            ("Neither week has started; ties go to the extra org", stage.scenario([personal, harbor], [
                stage.reading(personal, week: 0, weekReset: nil, fable: 0), stage.reading(harbor, week: 0, weekReset: nil, fable: 0)])),
        ]
        var text = """
            # Notifications

            Every notification Tidemark can post, with the demo names filled in. They come only from the \
            app bundle (a bare binary has no notification identity), and macOS asks for permission with the \
            first one. Clicking one opens Usage, or the sign-in window while signed out.

            ## Signed out

            When claude.ai ends a session that worked earlier in this run (not when the app launches signed \
            out, and not after Sign out).

            \(notice(Copy.signedOutNotice))

            ## Switch advice

            While Settings → Notifications → When Claude Code should move to another plan is on, when the switch \
            advice gets a new target (it must win two readings in a row, and advice to go back is held for \
            an hour unless the org Claude Code is on turns red). The body is the advice's reason, one of:

            """
        for (when, scenario) in reasons {
            let model = stage.demo(scenario)
            let line = model.advice.map { notice(Copy.switchNotice($0)) } ?? "(this demo state gives no advice any more: update `Renderer.notifications`)"
            text += "\n- \(when):\n\n  " + line.replacingOccurrences(of: "\n", with: "\n  ") + "\n"
        }
        text += """

            ## Claude Code's plan is nearly out

            While Settings → Notifications → When Claude Code’s plan runs low is on, when the plan Claude \
            Code is signed into (even if its card is hidden) drops below the red threshold for its week, or \
            its pace will run it out 12 or more hours before it resets, or its 5-hour window reaches the red \
            threshold. Each says why and when it is back.

            \(notice(Copy.nearlyOutNotice(harbor, left: 6, resets: stage.now.addingTimeInterval(4.9 * 86400), now: stage.now, formatting: Formatting())))

            \(notice(Copy.runsOutNotice(harbor, at: stage.now.addingTimeInterval(50.5 * 3600), early: 43 * 3600, now: stage.now, formatting: Formatting())))

            \(notice(Copy.sessionNotice(harbor, used: 96, resets: stage.now.addingTimeInterval(4.8 * 3600), now: stage.now, formatting: Formatting())))

            """
        return text
    }


    private static func notice(_ notice: Notice) -> String {
        "**\(notice.title)**\n\(notice.body)"
    }

    /// The right-click menus, one list per surface: each shows only what changes what that surface draws.
    private static func widgetMenu(_ stage: RenderStage) -> String {
        var text = """
            # Menus

            ## The right-click menus

            Right-click (or Control-click) the widget or the notch. Each surface lists only what changes what it draws. \
            `—` is a separator; a submenu lists its choices, the current one checked (read each time the menu opens). \
            Open week calendar shows once a week calendar is set up; Sign in… only while signed out of claude.ai.

            """
        let surfaces: [(String, String, WidgetMenuModel.Surface)] = [
            ("The horizontal widget, plan limits on", "water cards: Big number and Water shows", .bar(limitsOff: false)),
            ("The horizontal widget, plan limits off", "Claude Code's status card and the week card: Show the week (checked while the week card shows)", .bar(limitsOff: true)),
            ("The side strip, plan limits on", "the same water cards, stacked: Big number and Water shows", .strip(limitsOff: false)),
            ("The side strip, plan limits off", "the same as the horizontal widget with plan limits off", .strip(limitsOff: true)),
            ("The notch", "the same water cards on black: Big number and Water shows; no week card to show or hide", .notch(limitsOff: false)),
            ("The notch, plan limits off", "Show the week takes the plan cards' choices' place", .notch(limitsOff: true)),
        ]
        for (name, why, surface) in surfaces {
            let all = WidgetMenuModel.entries(signedIn: false, calendar: true, showWeek: true, surface: surface)
            text += "\n### \(name)\n\n\(why.prefix(1).uppercased() + why.dropFirst()).\n\n"
            for item in all {
                guard let title = item.title else { text += "- —\n"; continue }
                let submenu = item.children.isEmpty ? "" : " (a submenu: \(item.children.compactMap(\.title).joined(separator: ", ")))"
                text += "- \(title)\(submenu)\n"
            }
        }
        return text
    }
}

/// The mockups' plans, as readings for `RenderStage.mock`: the state they show comes from the numbers,
/// not from a label.
struct MockPlan {
    var org: Org
    var week: Double
    /// Hours until the week resets, as a date on the render's calendar.
    var weekReset: Date?
    /// How fast the last 72 hours used the week, in % an hour: the pace the forecast follows.
    var pace: Double
    var session: Double
    var sessionReset: Date?
    /// A model limit's use (the Fable limit), if the plan reports one.
    var fable: Double? = nil

    func withFable(_ use: Double) -> MockPlan { var p = self; p.fable = use; return p }

    func named(_ name: String) -> MockPlan { var p = self; p.org.name = name; return p }

    private static func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        Calendar.current.date(from: DateComponents(year: 2026, month: 10, day: day, hour: hour, minute: minute))!
    }

    /// 58%, resetting Fri 4 AM at 0.54%/h: about 20% would go unused. 5-hour 34%, back at 4:20 PM.
    static let personal = MockPlan(org: DemoData.personal, week: 58, weekReset: at(23, 4), pace: 0.5436, session: 34, sessionReset: at(21, 16, 20))
    /// The pace shots' Personal: 58%, its week 78% gone (resets Fri 12 AM), so the even-pace mark stands above the water.
    static let personalPace = MockPlan(org: DemoData.personal, week: 58, weekReset: at(23, 0), pace: 0.5436, session: 34, sessionReset: at(21, 16, 20))
    /// The pace shots' Harbor Labs: 81%, its week 57% gone (resets Sat noon), so the water stands over the mark.
    static let harborPace = MockPlan(org: DemoData.harbor, week: 81, weekReset: at(24, 12), pace: 0.2551, session: 12, sessionReset: at(21, 14, 5))
    /// The same plan with its 5-hour window at 85%: the switch advice's case.
    static let personalBusy = MockPlan(org: DemoData.personal, week: 60, weekReset: at(23, 4), pace: 0.5, session: 85, sessionReset: at(21, 13, 5))
    /// 81%, resetting Sun 9 AM at 0.26%/h: runs out Sat 2 PM. 5-hour 12%, back at 2:05 PM.
    static let harbor = MockPlan(org: DemoData.harbor, week: 81, weekReset: at(25, 9), pace: 0.2551, session: 12, sessionReset: at(21, 14, 5))
    /// Used up until Mon 9 AM, with its 5-hour window not started.
    static let harborOut = MockPlan(org: DemoData.harbor, week: 100, weekReset: at(26, 9), pace: 0.7, session: 0, sessionReset: nil)
    /// The third plan of the sky shots: its week is used up until Thu 9 AM.
    static let lighthouseOut = MockPlan(org: DemoData.lighthouse, week: 100, weekReset: at(22, 9), pace: 0.7, session: 0, sessionReset: nil)
    static let lighthouse = MockPlan(org: DemoData.lighthouse, week: 30, weekReset: at(24, 12), pace: 0.25, session: 82, sessionReset: at(21, 12, 30))
    /// A week that hasn't started: nothing used, no reset yet.
    static let fresh = MockPlan(org: DemoData.harbor, week: 0, weekReset: nil, pace: 0, session: 0, sessionReset: nil)
}

extension RenderStage {
    /// The week calendar's week as the mockups show it (19h 20m, most on tide-tables), changed by `change`.
    func mockWeek(_ change: (inout WeekSummary) -> Void = { _ in }) -> WeekSummary {
        var week = DemoCalendar.store().weekSummary(containing: now, weekStart: .monday, now: now)
        change(&week)
        return week
    }

    /// The poller's path with the mockups' plans: an older round 72 hours back (so the 72-hour pace is
    /// the plan's own), then a round now. `readAge` makes every reading that old; `readAges` single
    /// plans' (by organisation); `failing` plans couldn't be read this round. Plan limits are on;
    /// Claude Code is on the first plan, in `mood` (nil shows none), working when `working`.
    func mock(_ plans: [MockPlan], mood: CodeMood?, week: WeekSummary? = nil, readAge: TimeInterval = 0,
              readAges: [Org: TimeInterval] = [:], failing: [Org: RefreshProblem] = [:], working: Bool = false,
              claudeCode: Org? = nil) -> AppModel {
        let model = model()
        model.settings.planLimits = true
        let orgs = plans.map(\.org)
        func reading(_ p: MockPlan, at time: Date, week: Double, session: Double, sessionReset: Date?) -> Reading {
            Reading(time: time, org: p.org.id, session: session, sessionResetsAt: sessionReset, week: week,
                    weekResetsAt: p.weekReset, scoped: p.fable.map { ["Fable": $0 * week / max(p.week, 1)] } ?? [:])
        }
        let claude = claudeCode ?? orgs.first
        model.setAvailableOrgs(orgs, claudeCodeOrg: claude?.id)
        // Read since the week began (a reading at its start), and 72 hours ago at the plan's own pace.
        let started = plans.filter { $0.weekReset != nil && failing[$0.org] == nil }
        for p in started {
            let first = p.weekReset!.addingTimeInterval(-Pace.window + 1800)
            model.ingest(UsageRound.Outcome(readings: [reading(p, at: first, week: 0, session: 0, sessionReset: nil)]),
                         claudeCodeOrg: claude?.id, at: first)
        }
        for p in started {
            let before = now.addingTimeInterval(-(readAges[p.org] ?? readAge) - 72 * 3600)
            model.ingest(UsageRound.Outcome(readings: [reading(p, at: before, week: max(p.week - p.pace * 72, 0), session: 0, sessionReset: nil)]),
                         claudeCodeOrg: claude?.id, at: before)
        }
        let current = plans.filter { failing[$0.org] == nil }.map { p -> Reading in
            reading(p, at: now.addingTimeInterval(-(readAges[p.org] ?? readAge)), week: p.week, session: p.session,
                    sessionReset: p.sessionReset)
        }
        let failures = failing.map { UsageRound.Failure(org: $0.key, problem: $0.value) }
        let round = UsageRound.Outcome(readings: current, failures: failures)
        model.ingest(round, claudeCodeOrg: claude?.id, at: now)
        // Switch advice must win two readings in a row before it shows.
        if claudeCode != nil || plans.contains(where: { $0.session >= 80 }) { model.ingest(round, claudeCodeOrg: claude?.id, at: now) }
        model.showWeek(week)
        if let mood {
            let time = now.addingTimeInterval(-5)
            model.hooksConnected = true
            model.sessionsChanged([CodeStatus.parse("\(mood.rawValue) \(Int(time.timeIntervalSince1970))", pid: getpid())!])
        }
        if working { model.claudeCodeWorked(at: now.addingTimeInterval(-2)) }
        model.now = now
        model.widgetHeight = 82
        return model
    }
}

/// The widget (or strip) at `width` on the theme's desktop.
struct RenderWidgetScene: View {
    @ObservedObject var model: AppModel
    var width: CGFloat

    var body: some View {
        WidgetView(model: model, actions: .none, width: width).fixedSize()
            .padding(24)
            .background(ShowcaseWallpaper())
    }
}
