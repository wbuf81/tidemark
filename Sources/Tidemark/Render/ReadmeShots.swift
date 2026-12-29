import AppKit
import SwiftUI
import TidemarkCore

/// The pictures the README shows (`readme-*`), composed from the real views: the main window and the
/// first-run window drawn offscreen, the widget view itself, and a few plainly illustrative cards for
/// the macOS steps (drawn in Tidemark's palette, never copies of Apple's screens). `scripts/make-readme-images.sh`
/// copies them to docs/images. `readme-gif-N` are the frames of working.gif (Claude Code starting on Personal and stopping).
enum ReadmeShots: ShotProvider {
    static var section: (title: String, about: String) {
        ("The README's pictures", "The pictures docs/images is made from (`readme-*`), at the demo moment: the hero (the window on Week with the widget beside a Dock), the first-run steps, the widget beside the Dock, three illustrative cards for the macOS steps, and and one frame per step of working.gif (`readme-gif-0` to `-19`: the water still, choppy with bubbles as Claude Code starts on Personal, still again). `scripts/make-readme-images.sh` turns them into the files in docs/images.")
    }

    /// working.gif: `gifFrames` pictures `gifStep` seconds apart. Claude Code starts on Personal at the second
    /// frame's moment (frame 0 is the still water), stops `gifStopAfter` seconds in, and the water has eased back
    /// to flat by `gifStopAfter + easeDuration`.
    static let gifFrames = 20
    static let gifStep = 0.2
    static let gifStopAfter = 2.8

    /// Seconds into working at frame `i`.
    static func gifTime(_ i: Int) -> Double { Double(i) * gifStep }

    /// Whether Claude Code is on the plan in frame `i` (before the start and after the ease out the plan is idle).
    static func gifWorking(_ i: Int) -> Bool {
        let t = gifTime(i)
        return t > 0 && t < gifStopAfter + WaterMotion.easeDuration
    }

    /// A card caught at one point of its working motion: `elapsed` seconds after Claude Code started, stopping
    /// `stopAfter` seconds in (nil: not yet). No app is running and no clock ticks.
    static func choppy(_ elapsed: Double, stopAfter: Double? = nil) -> WaterMotion.WorkingFrame {
        WaterMotion.workingFrame(elapsed: elapsed, stopAfter: stopAfter)
    }

    /// The still picture's moment: both waves at their highest, the drift at full speed.
    static let choppyPeak = choppy(WaterMotion.easeDuration / 2 + WaterMotion.chopCycle / 2)

    @MainActor static func shots(_ stage: RenderStage) -> [Shot] {
        func shot(_ state: String, _ about: String, _ draw: @escaping @MainActor (Bool) -> NSBitmapImageRep?) -> Shot {
            Shot(screen: "readme", state: state, about: about, byLook: false, draw: draw)
        }
        func firstRun(_ step: Int, _ dark: Bool) -> NSBitmapImageRep? {
            let state = FirstRunState()
            state.step = step
            let window = FirstRunController.frame(model: stage.demo(stage.scenarios[0], week: stage.week()), state: state, actions: FirstRunActions(), style: .showcase)
            guard let image = Offscreen.image(of: window, dark: dark) else { return nil }
            return Renderer.picture(ReadmeFirstRun(window: image), dark: dark)
        }
        var shots: [Shot] = [
            shot("hero", "The README's hero (1280 \u{00D7} 600 points): the Week window at sunset (night in the dark picture) with Personal's and Harbor Labs's water cards tilted on the sea, the sun setting behind them (the moon at night)") { dark in
                guard let window = readmeWeek(stage, band: dark ? .night : .sunset) else { return nil }
                return Renderer.picture(ReadmeHeroScene(window: window, model: readmePlans(stage, mood: nil), night: dark), dark: true)
            },
            shot("share-card", "The share card (1280 \u{00D7} 640 points; light only, the dark file is the same picture): the name and line on the sunset sky, the Trends window tilted on the right, the two water cards on the sea, the sun setting") { _ in
                guard let trends = readmeTrends(stage, sky: .band(.sunset), dark: true, height: 700) else { return nil }
                return Renderer.picture(ReadmeShareCard(trends: trends, model: readmePlans(stage, mood: nil)), dark: true)
            },
            shot("themes", "The five animated themes, each with the week-first card: Harbor Labs over pace, Personal the plan in use") { dark in
                @MainActor func cards(_ theme: WidgetTheme) -> some View {
                    let model = readmePlans(stage, mood: nil)
                    model.settings.widgetTheme = theme
                    model.settings.cardLayout = .weekFirst
                    return VStack(alignment: .leading, spacing: 6) {
                        WidgetView(model: model, actions: .none, width: 330).fixedSize()
                        Text(theme.label).font(Theme.font(12, .semibold)).foregroundStyle(Palette.fg).padding(.leading, 4)
                    }
                }
                return Renderer.picture(VStack(spacing: 18) {
                    HStack(spacing: 22) { cards(.tokyo); cards(.orbit) }
                    HStack(spacing: 22) { cards(.nebula); cards(.drive) }
                    cards(.blocks)
                }.padding(24).background(Palette.page), dark: dark)
            },
            shot("step-reads", "First run, step 2 of 4: What Tidemark reads") { firstRun(2, $0) },
            shot("step-plan-limits", "First run, step 3 of 4: Show your plan's limits? with Anthropic's warning") { firstRun(3, $0) },
            shot("step-widget", "The widget beside the Dock: a water card per plan") { dark in
                Renderer.picture(ReadmeDockScene(model: stage.mock([.personal, .harbor], mood: nil, week: stage.mockWeek())), dark: dark)
            },
            shot("step-download", "Illustration: the Tidemark icon with an arrow into the Applications folder") { dark in
                Renderer.picture(ReadmeDownload(), dark: dark)
            },
            shot("step-not-opened", "Illustration: an alert-style card, \u{201C}Tidemark\u{201D} Not Opened, with Done and Move to Bin") { dark in
                Renderer.picture(ReadmeNotOpened(), dark: dark)
            },
            shot("step-open-anyway", "Illustration: a Privacy & Security row, \u{201C}Tidemark\u{201D} was blocked, with Open Anyway highlighted") { dark in
                Renderer.picture(ReadmeOpenAnyway(), dark: dark)
            },
        ]
        for i in 0..<gifFrames {
            let working = gifWorking(i)
            shots.append(shot("gif-\(i)", "working.gif frame \(i + 1) of \(gifFrames): \(working ? "Claude Code working on Personal, \(String(format: "%.1f", gifTime(i))) s in, its water \(gifTime(i) < gifStopAfter ? "swelling and drifting with bubbles" : "settling back")" : "both plans' water still")") { dark in
                let model = readmePlans(stage, mood: working ? .tool : nil)
                let motion = choppy(gifTime(i), stopAfter: gifStopAfter)
                return Renderer.picture(RenderWidgetScene(model: model, width: 420).environment(\.waterRenderMotion, motion), dark: dark)
            })
        }
        // Click a plan: the widget alone, then its details card open above Harbor Labs.
        for open in [false, true] {
            shots.append(shot("click-\(open ? 1 : 0)", open ? "Click-a-plan GIF frame 2: Harbor Labs's details card open above its slot" : "Click-a-plan GIF frame 1: the widget alone") { dark in
                Renderer.picture(ReadmeClickScene(model: readmePlans(stage, mood: nil), open: open), dark: dark)
            })
        }
        // sky-day.gif: the Week page's top band under each sky (both looks the same picture, the band decides the colours).
        for band in [SkyBand.dawn, .day, .sunset, .night] {
            shots.append(shot("sky-\(band.rawValue)", "sky-day.gif frame: the Week page without its sidebar, from the top to the day tanks, under \(band.rawValue) (light only)") { _ in
                guard let window = readmeWeek(stage, band: band) else { return nil }
                return Renderer.picture(ReadmeSkyFrame(window: window), dark: !SkyTime.isLight(band))
            })
        }
        // Feature tiles: one size, one gutter, one corner radius and one shadow (`ReadmeTile`); the subject is
        // centred and scaled to fit on the sky.
        func feature(_ name: String, _ about: String, maxScale: CGFloat = 1.6, _ subject: @escaping @MainActor (Bool) -> AnyView) -> Shot {
            shot("feature-\(name)", "Feature tile (880 \u{00D7} 560 points): \(about)") { dark in
                ReadmeTile.draw(subject(dark), dark: dark, maxScale: maxScale)
            }
        }
        /// A rectangular capture (a window, a pane, a card of ours with square corners) in the tile's corner radius and border.
        func framed<V: View>(_ v: V) -> AnyView { AnyView(v.clipShape(ReadmeTile.shape).overlay(ReadmeTile.shape.strokeBorder(Palette.line, lineWidth: 0.5))) }
        /// A window tile (880 \u{00D7} 560 points): `rep` draws the real pane under the sky of the look, laid on a soft sky of the same.
        func tile(_ name: String, _ about: String, width: CGFloat = 700, rep: @escaping @MainActor (Bool) -> NSBitmapImageRep?) -> Shot {
            shot("feature-\(name)", "Feature tile (880 \u{00D7} 560 points): \(about)") { dark in
                guard let picture = rep(dark) else { return nil }
                return Renderer.picture(ReadmeWindowTile(rep: picture, dark: dark, width: width), dark: dark)
            }
        }
        shots += [
            feature("water", "the widget's water cards under the sky: sunset in the light picture, a starry night in the dark one; Personal 34% of its 5 hours with the water at 58% of the week, Harbor Labs 12% at 81%, Lighthouse Co out and brimming", maxScale: 2.4) { dark in
                AnyView(WidgetView(model: stage.mock([.personal, .harbor, .lighthouseOut], mood: nil, week: stage.mockWeek()), actions: .none, width: 376).fixedSize()
                    .environment(\.renderSkyBand, dark ? .night : .sunset))
            },
            feature("working", "Claude Code working on Personal: its water choppy with bubbles, Harbor Labs's calm; day in the light picture, night in the dark one", maxScale: 2.4) { dark in
                AnyView(WidgetView(model: readmePlans(stage, mood: .tool), actions: .none, width: 330).fixedSize()
                    .environment(\.waterRenderMotion, choppyPeak)
                    .environment(\.renderSkyBand, dark ? .night : .day))
            },
            feature("battery", "the menu bar's batteries", maxScale: 2.0) { dark in AnyView(ReadmeMenuBar(items: readmeBatteries(), dark: dark)) },
            feature("details", "Harbor Labs's details card: the water header, then the run-out forecast, pace, the week as a line and the busiest hours", maxScale: 1.6) { _ in
                AnyView(ReadmeDetailsCard(model: readmePlans(stage, mood: nil), orgID: DemoData.harbor.id))
            },
            tile("usage", "the Usage page on the sky, the water cards at twice their size, a verdict per plan and this week's tide", rep: { dark in
                let model = stage.mock([MockPlan.personal.withFable(31), MockPlan.harbor.withFable(6)], mood: nil, claudeCode: DemoData.harbor)
                let sky = RenderSky.byLook(dark: dark)
                return Renderer.picture(RenderUsageScene(model: model, width: 830, selection: nil, sky: sky), dark: sky.isDark(fallback: dark))
            }),
            tile("week", "the Week window with its sidebar, on the day sky (night sky in the dark tile), the tanks risen", width: 800, rep: { dark in
                readmeWeek(stage, band: dark ? .night : .day)
            }),
            tile("month", "the Month pane: four tide facts, the month as one tide and a pool per day", rep: { dark in
                let settings = PaneShot.settings(stage)
                let model = MonthPaneModel(store: DemoCalendar.store(), settings: settings, now: { DemoCalendar.now })
                return PaneShot.draw(MonthPane(model: model, onOpenWeek: { _ in }), dark: dark, size: NSSize(width: 830, height: 1160), sky: .byLook(dark: dark))
            }),
            tile("trends", "the Trends pane: layers of water per project, notes on the chart, and what is rising", rep: { dark in
                readmeTrends(stage, sky: .byLook(dark: dark), dark: dark, height: 1200)
            }),
            tile("names", "the Names & tags pane: explainer cards and the table with colours, chips and hours as water", rep: { dark in
                let model = NamesPaneModel(store: DemoCalendar.store(), now: { DemoCalendar.now })
                model.kind = .projects
                return PaneShot.draw(NamesPane(model: model), dark: dark, size: NSSize(width: 830, height: 1000), sky: .byLook(dark: dark))
            }),
            feature("report", "the weekly report, written by Claude Code", maxScale: 1.4) { _ in
                let demo = DemoCalendar.store()
                let week = demo.week(containing: stage.now.addingTimeInterval(-7 * 86400), weekStart: .monday, now: stage.now)
                let model = ReportModel(week: week, settings: stage.model().settings, store: demo, actions: .none, now: { stage.now }, tab: .claude, phase: .idle)
                return framed(ReportCard(model: model).frame(width: 560).background(Palette.tile))
            },
            feature("notch", "the notch at rest (two tiny glasses and their numbers) above the notch open (the same water cards on black), each cut to the screen's corner", maxScale: 1.8) { _ in
                let model = stage.mock([.personal, .harbor], mood: nil)
                model.settings.notchLook = .hardware
                // The tile is 590 points wide with the notch at its right end: keep only the part that hangs from
                // the screen's top edge, not the shoulder to its left.
                func crop(_ open: Bool, height: CGFloat) -> some View {
                    NotchTile(model: model, open: open)
                        .offset(x: -170)
                        .frame(width: 420, height: height, alignment: .topLeading)
                        .background(ReadmeSky())
                        .clipShape(ReadmeTile.shape)
                        .overlay(ReadmeTile.shape.strokeBorder(Palette.line, lineWidth: 0.5))
                }
                return AnyView(VStack(spacing: 16) { crop(false, height: 72); crop(true, height: 116) })
            },
            feature("private", "first run's What Tidemark reads", maxScale: 1.3) { dark in
                let state = FirstRunState()
                state.step = 2
                let window = FirstRunController.frame(model: stage.demo(stage.scenarios[0], week: stage.week()), state: state, actions: FirstRunActions(), style: .showcase)
                guard let image = Offscreen.image(of: window, dark: dark) else { return AnyView(EmptyView()) }
                return AnyView(ReadmeWindowImage(image, width: image.size.width, shadow: false))
            },
        ]
        return shots
    }
}

// MARK: Pieces

/// The soft desktop behind the README's pictures: one gradient per look, never a real wallpaper.
struct ReadmeDesktop: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        LinearGradient(colors: scheme == .dark
                       ? [Color(red: 0.07, green: 0.10, blue: 0.15), Color(red: 0.09, green: 0.19, blue: 0.23), Color(red: 0.15, green: 0.13, blue: 0.20)]
                       : [Color(red: 0.90, green: 0.93, blue: 0.97), Color(red: 0.84, green: 0.90, blue: 0.95), Color(red: 0.96, green: 0.92, blue: 0.91)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/// The README's sample plans (Personal 58%, Harbor Labs 81%) and week, as every widget picture draws them.
@MainActor func readmePlans(_ stage: RenderStage, mood: CodeMood?) -> AppModel {
    stage.mock([.personal, .harbor], mood: mood, week: stage.mockWeek(), working: mood == .tool)
}

/// The menu bar's batteries for the same plans: Personal 42% left, Harbor Labs 19% left and running out early.
func readmeBatteries() -> [MenuBarBatteries.Item] {
    MenuBarBatteries.make([MenuBarBatteries.Plan(id: "personal", name: "Personal", weekUsed: 58, state: .fine, isOld: false),
                           MenuBarBatteries.Plan(id: "harbor", name: "Harbor Labs", weekUsed: 81, state: .runsOutEarly, isOld: false)],
                          limitsOn: true, names: .names)
}

/// The Week window with its sidebar under `band`, drawn still with its tanks risen (the same route the window pictures take).
@MainActor func readmeWeek(_ stage: RenderStage, band: SkyBand) -> NSBitmapImageRep? {
    let model = stage.demo(stage.scenarios[0])
    return Renderer.picture(WeekScene(model: model, store: DemoCalendar.store(), now: stage.now, day: nil, skies: (band, band)), dark: !SkyTime.isLight(band))
}

/// The Trends pane (eight weeks, by project) under `sky`, `height` points tall.
@MainActor func readmeTrends(_ stage: RenderStage, sky: RenderSky, dark: Bool, height: CGFloat) -> NSBitmapImageRep? {
    let model = TrendsPaneModel(store: DemoCalendar.store(), settings: PaneShot.settings(stage), now: { DemoCalendar.now })
    return PaneShot.draw(TrendsPane(model: model, onOpenWeek: { _ in }), dark: dark, size: NSSize(width: 830, height: height), sky: sky)
}

/// A pane built for real in an offscreen borderless window, so its controls draw.
@MainActor func readmePane<V: View>(_ view: V, size: NSSize, dark: Bool) -> NSBitmapImageRep? {
    let host = NSHostingController(rootView: view.frame(width: size.width, height: size.height).background(Palette.tile))
    host.sizingOptions = []
    let window = NSWindow(contentViewController: host)
    window.styleMask = [.borderless]
    window.setContentSize(size)
    return Offscreen.image(of: window, dark: dark, chrome: false)
}

/// The sky behind the feature tiles and the hero: the widget's dawn or dusk gradient.
struct ReadmeSky: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let p = TidePalette.for(scheme)
        LinearGradient(stops: [.init(color: p.sky1, location: 0), .init(color: p.sky2, location: 0.55), .init(color: p.sky3, location: 1)],
                       startPoint: .top, endPoint: .bottom)
    }
}

/// Every feature tile is 880 \u{00D7} 560 points: the subject is measured, then scaled to fit with the same gutter
/// round it, never past `maxScale`, and lifted by the same shadow; captures share one corner radius.
enum ReadmeTile {
    static let size = CGSize(width: 880, height: 560)
    /// The least room between the subject and the tile's edge, in points.
    static let gutter: CGFloat = 44
    static let cornerRadius: CGFloat = 12
    static var shape: RoundedRectangle { RoundedRectangle(cornerRadius: cornerRadius, style: .continuous) }

    @MainActor static func draw(_ subject: AnyView, dark: Bool, maxScale: CGFloat) -> NSBitmapImageRep? {
        guard let probe = Renderer.picture(subject.fixedSize(), dark: dark), probe.pixelsWide > 0 else { return nil }
        let w = CGFloat(probe.pixelsWide) / 2, h = CGFloat(probe.pixelsHigh) / 2
        let scale = min((size.width - 2 * gutter) / w, (size.height - 2 * gutter) / h, maxScale)
        let tile = ZStack {
            ReadmeSky()
            subject.fixedSize().shadow(color: .black.opacity(0.22), radius: 14, y: 7).scaleEffect(scale)
        }
        .frame(width: size.width, height: size.height)
        .clipped()
        return Renderer.picture(tile, dark: dark)
    }
}

/// The right end of a menu bar with the plans' batteries.
struct ReadmeMenuBar: View {
    var items: [MenuBarBatteries.Item]
    var dark: Bool
    var body: some View {
        let ink = dark ? Color(red: 0.95, green: 0.95, blue: 0.97) : Color(red: 0.07, green: 0.07, blue: 0.07)
        HStack(spacing: 15) {
            ForEach(items, id: \.id) { item in
                Image(nsImage: MenuBarIcon.batteryTitleImage(item, dark: dark)).accessibilityLabel(item.accessibility)
            }
            Image(systemName: "wifi").font(.system(size: 13, weight: .semibold))
            Text("11:32").font(.system(size: 13))
        }
        .foregroundStyle(ink)
        .padding(.horizontal, 14).frame(height: 28)
        .background(dark ? Color(red: 0.04, green: 0.05, blue: 0.12).opacity(0.6) : Color.white.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}

/// A plan's details card from the model, as the panel draws it.
struct ReadmeDetailsCard: View {
    @ObservedObject var model: AppModel
    let orgID: String
    var body: some View {
        if let org = model.orgs.first(where: { $0.id == orgID }), let reading = model.latest[orgID] {
            PlanDetailsView(id: org.id, name: org.name,
                            details: PlanDetails.make(reading: reading.adjusted(to: model.now), history: model.history, now: model.now,
                                                      formatting: model.formatting, thresholds: model.settings.thresholds, isOld: model.isOld(org)),
                            formatting: model.formatting, now: model.now, isOld: model.isOld(org), working: model.inUse(for: org),
                            choices: model.waterChoices, extras: model.weekFirstExtras(for: org))
        }
    }
}

/// The click-a-plan frames: the widget at the bottom, Harbor Labs's card above its slot when `open`; both the same size.
struct ReadmeClickScene: View {
    @ObservedObject var model: AppModel
    var open: Bool
    /// The card centred over Harbor Labs's card (the second of two in the 560 pt widget).
    private static let cardLeading = CGFloat(WaterLayout.cardWidth(total: 560, count: 2) * 1.5 + WaterLayout.gap) - DetailsPlacement.width / 2
    /// The card reaches past the widget's right edge, so both frames take its width: two sizes would make ffmpeg start
    /// the GIF again at the second frame and drop the first.
    private static let width = max(560, cardLeading + DetailsPlacement.width)
    var body: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .bottomLeading) {
                Color.clear.frame(width: Self.width, height: 600)
                if open {
                    ReadmeDetailsCard(model: model, orgID: DemoData.harbor.id)
                        .shadow(color: .black.opacity(0.25), radius: 14, y: 6)
                        .padding(.leading, Self.cardLeading)
                }
            }
            WidgetView(model: model, actions: .none, width: 560).fixedSize()
        }
        .padding(24)
        .background(ShowcaseWallpaper())
    }
}

/// A drawn window picture, rounded and lifted off the desktop.
struct ReadmeWindowImage: View {
    let rep: NSBitmapImageRep
    let width: CGFloat
    var shadow = true
    /// Rows of the picture (in its own points) left out and the seam blended over `fade` points, to take a blank
    /// stretch out of a tall window.
    var cut: ClosedRange<CGFloat>?
    var fade: CGFloat = 30
    init(_ rep: NSBitmapImageRep, width: CGFloat, shadow: Bool = true, cut: ClosedRange<CGFloat>? = nil) {
        self.rep = rep; self.width = width; self.shadow = shadow; self.cut = cut
    }
    var body: some View {
        let ratio = CGFloat(rep.pixelsHigh) / CGFloat(rep.pixelsWide)
        let scale = width / rep.size.width
        let full = width * ratio
        let removed = cut.map { ($0.upperBound - $0.lowerBound) * scale } ?? 0
        let seam = (cut?.lowerBound ?? 0) * scale
        let image = Group {
            if let cg = rep.cgImage {
                Image(decorative: cg, scale: 1).resizable().interpolation(.high)
            } else { Color.clear }
        }
        .frame(width: width, height: full)
        ZStack(alignment: .top) {
            image.frame(height: full - removed, alignment: .top).clipped()
            if cut != nil {
                image.offset(y: -removed).frame(height: full - removed, alignment: .top).clipped()
                    .mask(LinearGradient(stops: [.init(color: .clear, location: seam / (full - removed)),
                                                 .init(color: .black, location: (seam + fade * scale) / (full - removed))],
                                         startPoint: .top, endPoint: .bottom))
            }
        }
        .frame(width: width, height: full - removed)
        .clipShape(ReadmeTile.shape)
        .overlay(ReadmeTile.shape.strokeBorder(Palette.line, lineWidth: 0.5))
        .shadow(color: .black.opacity(shadow ? 0.22 : 0), radius: 14, y: 7)
    }
}

/// A first-run step: the window itself, drawn as it is, on the desktop gradient.
struct ReadmeFirstRun: View {
    let window: NSBitmapImageRep
    var body: some View {
        ReadmeWindowImage(window, width: window.size.width)
            .padding(32)
            .background(ReadmeDesktop())
    }
}

/// Tidemark's icon (Resources/icon/tidemark.svg), drawn.
struct ReadmeIcon: View {
    var size: CGFloat
    var body: some View {
        let k = size / 824   // the svg's tile is 824 of 1024 units
        ZStack {
            RoundedRectangle(cornerRadius: 185 * k, style: .continuous)
                .fill(Color(red: 0.949, green: 0.965, blue: 0.976))
                .shadow(color: .black.opacity(0.22), radius: 6 * size / 100, y: 3 * size / 100)
            IconInner(size: size)
        }
        .frame(width: size, height: size)
    }
}

private struct IconInner: View {
    var size: CGFloat
    var body: some View {
        let u = size / 128   // the tile is 128 units across
        ZStack {
            Circle().stroke(Color(red: 0.835, green: 0.882, blue: 0.918), lineWidth: 14 * u).frame(width: 76 * u, height: 76 * u)
            Circle().trim(from: 0, to: 167.0 / 238.76)
                .rotation(.degrees(-90))
                .stroke(Color(red: 0.122, green: 0.498, blue: 0.651), style: StrokeStyle(lineWidth: 14 * u, lineCap: .round))
                .frame(width: 76 * u, height: 76 * u)
            Circle().fill(Color(red: 0.902, green: 0.937, blue: 0.961)).frame(width: 52 * u, height: 52 * u)
            ScaledShape(box: 128) { p in
                p.move(to: CGPoint(x: 38, y: 70))
                p.addCurve(to: CGPoint(x: 64, y: 70), control1: CGPoint(x: 46, y: 65), control2: CGPoint(x: 54, y: 75))
                p.addCurve(to: CGPoint(x: 90, y: 70), control1: CGPoint(x: 74, y: 65), control2: CGPoint(x: 82, y: 65))
                p.svgArc(to: CGPoint(x: 38, y: 70), r: 26)
                p.closeSubpath()
            }
            .fill(Color(red: 0.247, green: 0.655, blue: 0.788))
            .frame(width: size, height: size)
            .mask(Circle().frame(width: 52 * u, height: 52 * u))
        }
        .frame(width: size, height: size)
    }
}

/// A Dock: a rounded bar of plain app tiles and Tidemark's icon, drawn for the picture.
struct ReadmeDock: View {
    @Environment(\.colorScheme) private var scheme
    var count = 5
    var body: some View {
        let all: [[Color]] = [
            [Color(red: 0.36, green: 0.62, blue: 0.95), Color(red: 0.20, green: 0.40, blue: 0.85)],
            [Color(red: 0.95, green: 0.70, blue: 0.35), Color(red: 0.90, green: 0.45, blue: 0.25)],
            [Color(red: 0.45, green: 0.80, blue: 0.55), Color(red: 0.20, green: 0.60, blue: 0.40)],
            [Color(red: 0.70, green: 0.55, blue: 0.90), Color(red: 0.45, green: 0.35, blue: 0.80)],
            [Color(red: 0.62, green: 0.66, blue: 0.72), Color(red: 0.40, green: 0.44, blue: 0.50)],
        ]
        let tiles = Array(all.prefix(count))
        HStack(spacing: 9) {
            ForEach(Array(tiles.enumerated()), id: \.offset) { _, c in
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(LinearGradient(colors: c, startPoint: .top, endPoint: .bottom))
                    .frame(width: 44, height: 44)
            }
            ReadmeIcon(size: 44)
            Capsule().fill(Palette.dim.opacity(0.4)).frame(width: 1, height: 36)
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.80, green: 0.83, blue: 0.87), Color(red: 0.62, green: 0.67, blue: 0.73)], startPoint: .top, endPoint: .bottom))
                .frame(width: 44, height: 44)
        }
        .padding(.horizontal, 12).padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(scheme == .dark ? Color.white.opacity(0.10) : Color.white.opacity(0.62)))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(scheme == .dark ? Color.white.opacity(0.16) : Color.white.opacity(0.85), lineWidth: 1))
    }
}

/// The Dock with the widget beside it, as the app lays them out.
struct ReadmeDockRow: View {
    @ObservedObject var model: AppModel
    var widgetWidth: CGFloat = 330
    var dockTiles = 5
    var body: some View {
        HStack(spacing: 14) {
            ReadmeDock(count: dockTiles)
            WidgetView(model: model, actions: .none, width: widgetWidth).fixedSize()
        }
    }
}

struct ReadmeDockScene: View {
    @ObservedObject var model: AppModel
    var body: some View {
        ReadmeDockRow(model: model)
            .padding(.horizontal, 28).padding(.top, 52).padding(.bottom, 24)
            .background(ReadmeDesktop())
    }
}

struct ReadmeHero: View {
    /// The window's content height: short enough to end under the plan cards, not in the middle of the chart.
    static let windowHeight: CGFloat = 600
    /// The stretch of the window's picture, in its points, between the waves and the plan cards: plain sky, taken out.
    static let deadSky: ClosedRange<CGFloat> = 298...352
    let window: NSBitmapImageRep
    @ObservedObject var model: AppModel
    var items: [MenuBarBatteries.Item]
    var dark: Bool
    var body: some View {
        let ink = dark ? Color(red: 0.95, green: 0.95, blue: 0.97) : Color(red: 0.07, green: 0.07, blue: 0.07)
        VStack(spacing: 0) {
            HStack(spacing: 15) {
                Text("Finder").font(.system(size: 13, weight: .bold))
                ForEach(["File", "Edit", "View"], id: \.self) { Text($0).font(.system(size: 13)) }
                Spacer(minLength: 20)
                ForEach(items, id: \.id) { Image(nsImage: MenuBarIcon.batteryTitleImage($0, dark: dark)) }
                Text("Wed 21 Oct  11:32").font(.system(size: 13))
            }
            .foregroundStyle(ink)
            .padding(.horizontal, 14).frame(height: 28)
            .background(dark ? Color(red: 0.04, green: 0.05, blue: 0.12).opacity(0.55) : Color.white.opacity(0.55))
            Spacer().frame(height: 30)
            ReadmeWindowImage(window, width: 800, cut: ReadmeHero.deadSky)
            Spacer().frame(height: 30)
            ReadmeDockRow(model: model, widgetWidth: 560, dockTiles: 3)
            Spacer().frame(height: 24)
        }
        .frame(width: 980)
        .background(ReadmeSky())
    }
}

/// "Illustration" in a corner, so no picture here is taken for a screenshot of macOS.
private struct IllustrationTag: View {
    var body: some View {
        Text("Illustration")
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(Palette.dim)
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background(Capsule().fill(Palette.tile.opacity(0.8)))
            .overlay(Capsule().strokeBorder(Palette.line, lineWidth: 0.5))
    }
}

private struct Pill: View {
    let text: String
    var primary = false
    var halo = false
    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(primary ? Color.white : Palette.fg)
            .padding(.horizontal, 16).frame(height: 28)
            .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(primary ? Palette.blue : Palette.tile))
            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(primary ? Color.clear : Palette.track, lineWidth: 1))
            .padding(halo ? 5 : 0)
            .overlay(halo ? RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Palette.blue.opacity(0.55), lineWidth: 2.5) : nil)
    }
}

struct ReadmeDownload: View {
    var body: some View {
        HStack(spacing: 34) {
            VStack(spacing: 10) {
                ReadmeIcon(size: 104)
                Text("Tidemark").font(.system(size: 13, weight: .medium)).foregroundStyle(Palette.bright)
            }
            VStack(spacing: 6) {
                Text("Drag").font(.system(size: 12)).foregroundStyle(Palette.dim)
                ZStack {
                    Capsule().fill(Palette.blue).frame(width: 110, height: 4)
                    Path { p in
                        p.move(to: CGPoint(x: 8, y: 0)); p.addLine(to: CGPoint(x: 22, y: 12)); p.addLine(to: CGPoint(x: 8, y: 24))
                    }
                    .stroke(Palette.blue, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                    .frame(width: 24, height: 24).offset(x: 46)
                }
                .frame(width: 130, height: 24)
            }
            VStack(spacing: 10) {
                ZStack(alignment: .top) {
                    RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(red: 0.36, green: 0.62, blue: 0.95).opacity(0.75))
                        .frame(width: 52, height: 22).offset(x: -26, y: -8)
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(LinearGradient(colors: [Color(red: 0.45, green: 0.72, blue: 0.98), Color(red: 0.25, green: 0.52, blue: 0.90)], startPoint: .top, endPoint: .bottom))
                        .frame(width: 112, height: 88)
                }
                .frame(width: 112, height: 96, alignment: .bottom)
                Text("Applications").font(.system(size: 13, weight: .medium)).foregroundStyle(Palette.bright)
            }
        }
        .padding(.horizontal, 54).padding(.vertical, 48)
        .frame(width: 640)
        .background(ReadmeDesktop())
        .overlay(IllustrationTag().padding(12), alignment: .bottomTrailing)
    }
}

struct ReadmeNotOpened: View {
    var body: some View {
        ZStack {
            ReadmeDesktop()
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 16) {
                    ReadmeIcon(size: 64)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\u{201C}Tidemark\u{201D} Not Opened")
                            .font(.system(size: 15, weight: .bold)).foregroundStyle(Palette.bright)
                        Text("Apple could not verify \u{201C}Tidemark\u{201D} is free of malware that may harm your Mac or compromise your privacy.")
                            .font(.system(size: 13)).foregroundStyle(Palette.fg)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                HStack(spacing: 10) {
                    Spacer()
                    Pill(text: "Move to Bin")
                    Pill(text: "Done", primary: true)
                }
                .padding(.top, 20)
            }
            .padding(22)
            .frame(width: 400)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Palette.tile))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Palette.line, lineWidth: 0.5))
            .shadow(color: .black.opacity(0.22), radius: 18, y: 9)
        }
        .frame(width: 640, height: 250)
        .overlay(IllustrationTag().padding(12), alignment: .bottomTrailing)
    }
}

struct ReadmeOpenAnyway: View {
    var body: some View {
        ZStack {
            ReadmeDesktop()
            VStack(alignment: .leading, spacing: 0) {
                Text("Privacy & Security")
                    .font(.system(size: 15, weight: .bold)).foregroundStyle(Palette.bright)
                    .padding(.horizontal, 20).padding(.vertical, 14)
                Rectangle().fill(Palette.line).frame(height: 0.5)
                Text("Security").font(.system(size: 11, weight: .semibold)).foregroundStyle(Palette.dim)
                    .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 8)
                HStack(spacing: 12) {
                    Text("\u{201C}Tidemark\u{201D} was blocked to protect your Mac.")
                        .font(.system(size: 13)).foregroundStyle(Palette.fg)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    Pill(text: "Open Anyway", primary: true, halo: true)
                }
                .padding(.horizontal, 20).padding(.bottom, 16)
            }
            .frame(width: 520)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Palette.tile))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Palette.line, lineWidth: 0.5))
            .shadow(color: .black.opacity(0.22), radius: 18, y: 9)
        }
        .frame(width: 640, height: 220)
        .overlay(IllustrationTag().padding(12), alignment: .bottomTrailing)
    }
}
