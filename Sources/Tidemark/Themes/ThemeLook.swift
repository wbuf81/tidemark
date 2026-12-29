import SwiftUI
import TidemarkCore

extension WidgetTheme {
    /// The card's typeface: the Mac's own fonts, so nothing is bundled. Numbers must never be mistaken for one another.
    func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        switch self {
        case .water, .orbit, .nebula: .system(size: size, weight: weight)
        case .tokyo: .system(size: size * 0.94, weight: weight, design: .monospaced)
        case .drive: .system(size: size, weight: weight, design: .rounded)
        case .blocks: .custom("Monaco", fixedSize: size * 0.94).weight(weight)
        }
    }

    /// The big number's weight.
    var bigWeight: Font.Weight {
        switch self {
        case .water: .thin
        case .orbit, .nebula: .light
        case .tokyo: .medium
        case .drive: .semibold
        case .blocks: .regular
        }
    }
}

extension WaterPalette {
    /// A scene's colours for what isn't the scene itself: the face, the ink, the notch's little glass and the week's columns.
    static func scene(_ theme: WidgetTheme) -> WaterPalette {
        func make(_ face: (UInt32, UInt32), _ level: (UInt32, UInt32, UInt32), crest: UInt32) -> WaterPalette {
            WaterPalette(faceTop: sceneHex(face.0), faceBottom: sceneHex(face.1), border: .white.opacity(0.16), highlight: .white.opacity(0.07),
                         fg: .white, dim: .white.opacity(0.88), redInk: sceneHex(0xFF8D82),
                         top: sceneHex(level.0), mid: sceneHex(level.1), bottom: sceneHex(level.2), back: sceneHex(level.0), glow: sceneHex(level.0),
                         crest: sceneHex(crest), backOpacity: 0.3, amber: sceneHex(0xFFC861), red: sceneHex(0xFF7468), stateGlow: 0)
        }
        switch theme {
        case .water: return .dark
        case .tokyo: return make((0x0E0E14, 0x1F2340), (0xBB9AF7, 0x7AA2F7, 0x3D4F9E), crest: 0x7DCFFF)
        case .orbit: return make((0x04050F, 0x0C1636), (0x8FF0E4, 0x1C7F9C, 0x0B2850), crest: 0xD6FFFA)
        case .nebula: return make((0x07061A, 0x1A1040), (0xE0469B, 0x6A3FD6, 0x2A1D86), crest: 0xFF9FE0)
        case .drive: return make((0x170B3B, 0x6B1D7C), (0xFF4FD0, 0xA02AA8, 0x3A0D63), crest: 0xA9F8FF)
        case .blocks: return make((0x0D0F1C, 0x181B2E), (0x6F93FF, 0x3A63D8, 0x26439A), crest: 0x5FD3B1)
        }
    }
}

/// A scene behind a card that has no level of its own (a message, a plan that couldn't be read, the plan-limits-off
/// cards), low so the words stand clear of it.
struct SceneBackdrop: View {
    let theme: WidgetTheme
    let k: CGFloat
    var radius: CGFloat = 16
    var level = 18.0
    /// The card's window is on screen and gentle motion is on.
    var moves = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.renderStyle) private var renderStyle

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius * k, style: .continuous)
        Group {
            if moves, !reduceMotion, renderStyle == .live {
                TimelineView(.animation(minimumInterval: SceneMotion.frameInterval(working: false))) { context in
                    scene(SceneMotion.phase(time: context.date.timeIntervalSinceReferenceDate, clock: 0, idle: true))
                }
            } else {
                scene(SceneMotion.stillPhase)
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(.white.opacity(0.16), lineWidth: 1))
        .accessibilityHidden(true)
    }

    private func scene(_ phase: Double) -> some View {
        Canvas { ctx, size in
            let height = Double(size.height / k)
            SceneDrawing.draw(ctx, size: size, spec: SceneSpec(theme: theme, width: Double(size.width / size.height) * SceneMotion.height,
                                                               y: SceneMotion.level(cardHeight: height, used: level), phase: phase))
        }
    }
}

/// The face behind a message: the plain one, or the theme's scene with a deeper shade.
struct MessageFace: View {
    let theme: WidgetTheme
    let k: CGFloat
    var moves = false

    var body: some View {
        if theme.isScene {
            SceneBackdrop(theme: theme, k: k, moves: moves)
                .overlay(RoundedRectangle(cornerRadius: 16 * k, style: .continuous).fill(.black.opacity(0.35)))
        } else {
            WaterFace(k: k)
        }
    }
}

extension View {
    /// Words on a scene: always in the dark look's ink.
    @ViewBuilder func onScene(_ theme: WidgetTheme) -> some View {
        if theme.isScene { environment(\.colorScheme, .dark) } else { self }
    }
}
