import AppKit
import SwiftUI
import TidemarkCore

/// Month, Trends and Names & tags, each drawn on its own at the size the window gives a pane (the shots are in
/// `MonthShots`, `TrendsShots` and `NamesShots`, so each pane's pictures are one file), and `window-sky-kit`.
enum PaneShots {
    @MainActor static func shots(_ stage: RenderStage) -> [Shot] {
        MonthShots.shots(stage) + TrendsShots.shots(stage) + NamesShots.shots(stage) + SkyKitShots.shots(stage)
    }
}

/// Which sky a picture is drawn under: one of the four, or none (the plain light or dark of the system).
enum RenderSky {
    case band(SkyBand)
    case off

    /// The light picture is the day sky and the dark one the night sky.
    static func byLook(dark: Bool) -> RenderSky { .band(dark ? .night : .day) }

    /// Whether a picture under this sky is drawn dark; `fallback` is the look when the sky is off.
    func isDark(fallback: Bool) -> Bool {
        switch self {
        case .band(let band): !SkyTime.isLight(band)
        case .off: fallback
        }
    }

    var band: SkyBand? {
        if case .band(let band) = self { band } else { nil }
    }
}

/// A pane drawn alone, built for real in an offscreen window so text fields and switches draw.
enum PaneShot {
    /// The window's content beside the sidebar at its first size.
    static let size = NSSize(width: 960, height: 700)
    /// The pane at the width the round 22 pictures use (a 1000 pt window less the 170 pt sidebar).
    static let skySize = NSSize(width: 830, height: 700)

    @MainActor static func settings(_ stage: RenderStage) -> Settings {
        let settings = stage.model().settings
        settings.weekStart = .monday
        return settings
    }

    /// `view` alone. With a `sky`, it sits on the window's own colour with the sky behind it down to where the pane's
    /// `SkyBandHeader` says its band ends (the sidebar is not drawn), in that sky's palette and light or dark; still
    /// (no motion). Without one, as the panes were drawn before the sky.
    @MainActor static func draw<V: View>(_ view: V, dark: Bool, size: NSSize = PaneShot.size, sky: RenderSky? = nil) -> NSBitmapImageRep? {
        let framed = view.frame(width: size.width, height: size.height)
        let root: AnyView
        if let sky {
            root = AnyView(SkyPaneFrame(content: framed, sky: sky))
        } else {
            root = AnyView(framed)
        }
        let host = NSHostingController(rootView: root)
        host.sizingOptions = []
        let window = NSWindow(contentViewController: host)
        window.styleMask = [.borderless]
        window.setContentSize(size)
        return Offscreen.image(of: window, dark: sky?.isDark(fallback: dark) ?? dark, chrome: false)
    }
}

/// A pane under a sky for a picture: the window's colour, the sky behind the band, the palette, no motion.
private struct SkyPaneFrame<Content: View>: View {
    let content: Content
    let sky: RenderSky

    var body: some View {
        content
            .skyBackdrop()
            .background(SkyPaneSurface())
            .skyScene(band: sky.band)
            .environment(\.renderSkyBand, sky.band)
            .environment(\.renderStyle, .showcase)
    }
}

private struct SkyPaneSurface: View {
    @Environment(\.skyPalette) private var palette
    var body: some View { palette.surface }
}
