import SwiftUI
import TidemarkCore

/// Puts the main window under the sky of the moment (Settings → "Sky follows the time of day", on by default): the band by
/// the Mac's clock on the app's own tick (`model.now`), or the render's. Off, the plain light or dark palette. It also says
/// what the water and sky may do (`skyMotion`): only while the window is on screen, and not with Reduce Motion or Settings →
/// "Gentle motion when idle" off.
struct SkyFollower: ViewModifier {
    @ObservedObject var model: AppModel
    @ObservedObject var settings: Settings
    @StateObject private var gate = MotionGate()
    @StateObject private var clock = AmbientClock()
    @Environment(\.renderSkyBand) private var renderBand
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.renderStyle) private var renderStyle

    /// The band the window is under, or nil with the sky off.
    static func band(settings: Settings, now: Date, render: SkyBand?) -> SkyBand? {
        SkyBands.current(on: settings.skyFollowsTime, now: now, render: render)
    }

    func body(content: Content) -> some View {
        let band = Self.band(settings: settings, now: model.now, render: renderBand)
        let live = renderStyle == .live
        let rises = settings.idleMotion && !reduceMotion && live
        let ambient = rises && gate.runs
        content
            .skyScene(band: band)
            .environment(\.skyMotion, SkyMotionMode(rises: rises, ambient: ambient))
            .environment(\.ambientClock, clock)
            .onAppear { clock.run(ambient) }
            .onChange(of: ambient) { _, now in clock.run(now) }
            .background { if live { MotionGateReader(gate: gate) } }
    }
}

extension View {
    func followsSky(model: AppModel) -> some View { modifier(SkyFollower(model: model, settings: model.settings)) }
}
