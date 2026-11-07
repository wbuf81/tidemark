import SwiftUI
import TidemarkCore

/// The one clock a window's gentle motion runs on: ticks at the idle frame rate only while the window may move (on screen, motion
/// on: `SkyFollower` starts and stops it) and says the time to the few small layers that watch it. Nothing else in the window
/// redraws on a tick, and with the window hidden there is no timer at all.
@MainActor
final class AmbientClock: ObservableObject {
    @Published private(set) var time = Date().timeIntervalSinceReferenceDate
    private var timer: Timer?

    var isRunning: Bool { timer != nil }
    nonisolated(unsafe) static weak var current: AmbientClock?
    init() { Self.current = self }
    func bump() { time = Date().timeIntervalSinceReferenceDate }

    func run(_ on: Bool) {
        if on == isRunning { return }
        if !on {
            timer?.invalidate()
            timer = nil
            return
        }
        time = Date().timeIntervalSinceReferenceDate
        let made = Timer(timeInterval: SkyMotion.frameInterval(working: false), repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.time = Date().timeIntervalSinceReferenceDate }
        }
        made.tolerance = 0.02
        RunLoop.main.add(made, forMode: .common)
        timer = made
    }

    deinit { timer?.invalidate() }
}

private struct AmbientClockKey: EnvironmentKey {
    nonisolated(unsafe) static let defaultValue: AmbientClock? = nil
}

extension EnvironmentValues {
    /// The window's ambient clock (set by `followsSky`); nil in pictures.
    var ambientClock: AmbientClock? {
        get { self[AmbientClockKey.self] }
        set { self[AmbientClockKey.self] = newValue }
    }
}

/// `content` for the window's ambient time, drawn again on each tick of the shared clock (and only this view with it). Without a
/// clock (a view outside the window) it falls back to a timeline of its own.
struct AmbientTimeline<Content: View>: View {
    @ViewBuilder let content: (Double) -> Content
    @Environment(\.ambientClock) private var clock

    var body: some View {
        if let clock {
            Watching(clock: clock, content: content)
        } else {
            TimelineView(.animation(minimumInterval: SkyMotion.frameInterval(working: false))) { context in
                content(context.date.timeIntervalSinceReferenceDate)
            }
        }
    }

    private struct Watching: View {
        @ObservedObject var clock: AmbientClock
        let content: (Double) -> Content

        var body: some View {
            let _ = ViewCount.hit("AmbientLayer")
            content(clock.time)
        }
    }
}
