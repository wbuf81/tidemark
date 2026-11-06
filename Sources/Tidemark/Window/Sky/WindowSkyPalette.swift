import AppKit
import SwiftUI
import TidemarkCore

private func hx(_ value: UInt32, _ alpha: Double = 1) -> Color {
    Color(.sRGB, red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255,
          blue: Double(value & 0xFF) / 255, opacity: alpha)
}

/// Every colour of the main window under one sky: the round 22 mockup's `.w22win[data-tod=…]`. `plain(dark:)` is the
/// window with the sky switched off: the system's light or dark, no gradient, sun, moon or stars.
struct WindowSkyPalette {
    /// The sky this is (nil: sky off) and whether it draws dark (sunset, night, or the system's dark).
    var band: SkyBand?
    var isDark: Bool
    /// The band's gradient, top to bottom; empty when the sky is off.
    var skyStops: [Gradient.Stop]
    var fg, dim, faint: Color
    /// The window's own colour, below the sky.
    var surface: Color
    /// A card on the sky (translucent), and a card below it (on `surface`), each with its edge.
    var glass, glassLine, card, cardLine: Color
    /// Hairlines: grid lines, row separators.
    var line: Color
    /// The "now" mark, today's outline.
    var now: Color
    /// Buttons: the filled one and its ink; and the chips on the water.
    var button, buttonInk, pill, pillInk: Color
    var starOpacity: Double
    /// The sidebar's tint over the sky.
    var sidebar: Color
    var water: WaterPalette

    var hasSky: Bool { band != nil }

    /// The sky behind the window's top band.
    var skyGradient: Gradient { Gradient(stops: skyStops) }
    /// Water, top to bottom (the mockup's `--wt`, `--wm` at 55%, `--wb`).
    var waterGradient: Gradient {
        Gradient(stops: [.init(color: water.top, location: 0), .init(color: water.mid, location: 0.55), .init(color: water.bottom, location: 1)])
    }

    static func sky(_ band: SkyBand) -> WindowSkyPalette {
        switch band {
        case .dawn: dawn
        case .day: day
        case .sunset: sunset
        case .night: night
        }
    }

    static let dawn = WindowSkyPalette(
        band: .dawn, isDark: false,
        skyStops: [.init(color: hx(0xF2C3C3), location: 0), .init(color: hx(0xFADBCB), location: 0.55), .init(color: hx(0xFFE8CF), location: 1)],
        fg: hx(0x2B1F2C), dim: hx(0x634E5A), faint: hx(0x7E6873), surface: hx(0xFFF7F0),
        glass: .white.opacity(0.62), glassLine: hx(0x784650, 0.18), card: .white, cardLine: hx(0x784650, 0.13), line: hx(0x5A3C46, 0.11),
        now: hx(0xD9531F), button: hx(0x3A5EC0), buttonInk: .white, pill: .white.opacity(0.82), pillInk: hx(0x2B1F2C),
        starOpacity: 0, sidebar: .white.opacity(0.34), water: .dawn)

    static let day = WindowSkyPalette(
        band: .day, isDark: false,
        skyStops: [.init(color: hx(0x98C8FF), location: 0), .init(color: hx(0xC9E5FF), location: 0.6), .init(color: hx(0xE3F1FF), location: 1)],
        fg: hx(0x0B1220), dim: hx(0x3E4B63), faint: hx(0x5A6680), surface: hx(0xF3F8FF),
        glass: .white.opacity(0.66), glassLine: hx(0x1E4682, 0.16), card: .white, cardLine: hx(0x1E4682, 0.12), line: hx(0x14325A, 0.10),
        now: hx(0xD9531F), button: hx(0x2A5FD8), buttonInk: .white, pill: .white.opacity(0.86), pillInk: hx(0x0B1220),
        starOpacity: 0, sidebar: .white.opacity(0.36), water: .day)

    static let sunset = WindowSkyPalette(
        band: .sunset, isDark: true,
        skyStops: [.init(color: hx(0x352B6A), location: 0), .init(color: hx(0x7E4683), location: 0.52),
                   .init(color: hx(0xC8687A), location: 0.82), .init(color: hx(0xE58763), location: 1)],
        fg: hx(0xFFF4EC), dim: hx(0xFFE6DA, 0.84), faint: hx(0xFFDCCD, 0.66), surface: hx(0x1E1838),
        glass: hx(0x261644, 0.52), glassLine: hx(0xFFD2BE, 0.20), card: .white.opacity(0.06), cardLine: hx(0xFFD2BE, 0.14), line: hx(0xFFD2C3, 0.12),
        now: hx(0xFFB36E), button: hx(0xFFE1CC), buttonInk: hx(0x352B6A), pill: hx(0x281646, 0.78), pillInk: hx(0xFFF4EC),
        starOpacity: 0.55, sidebar: hx(0x140A28, 0.22), water: .sunset)

    static let night = WindowSkyPalette(
        band: .night, isDark: true,
        skyStops: [.init(color: hx(0x04060F), location: 0), .init(color: hx(0x0C1330), location: 0.55), .init(color: hx(0x18214B), location: 1)],
        fg: hx(0xEEF2FF), dim: hx(0xDCE2FF, 0.76), faint: hx(0xC8D2FF, 0.58), surface: hx(0x0A0F24),
        glass: .white.opacity(0.07), glassLine: hx(0xC8D2FF, 0.17), card: .white.opacity(0.05), cardLine: hx(0xC8D2FF, 0.12), line: hx(0xC8D2FF, 0.10),
        now: hx(0xFFC48A), button: hx(0xD3DEFF), buttonInk: hx(0x0C1330), pill: hx(0x0E1432, 0.80), pillInk: hx(0xEEF2FF),
        starOpacity: 1, sidebar: .black.opacity(0.18), water: .night)

    /// Sky off: the system's light or dark. Water from `WaterPalette.light` / `.dark`; the colours are `Palette`'s.
    static func plain(dark: Bool) -> WindowSkyPalette { dark ? plainDark : plainLight }

    private static let plainLight = WindowSkyPalette(
        band: nil, isDark: false, skyStops: [],
        fg: hx(0x2A2D31), dim: hx(0x5F656C), faint: hx(0x646B73), surface: .white,
        glass: hx(0xF4F5F7), glassLine: hx(0xE4E7EA), card: hx(0xF4F5F7), cardLine: hx(0xE4E7EA), line: hx(0xE4E7EA),
        now: hx(0xD9531F), button: hx(0x2563EB), buttonInk: .white, pill: .white, pillInk: hx(0x2A2D31),
        starOpacity: 0, sidebar: hx(0xF1F2F4), water: .light)

    private static let plainDark = WindowSkyPalette(
        band: nil, isDark: true, skyStops: [],
        fg: hx(0xD4D4D4), dim: hx(0xA3A3A3), faint: hx(0x8E8E8E), surface: hx(0x1A1A1A),
        glass: hx(0x242424), glassLine: hx(0x2A2A2A), card: hx(0x242424), cardLine: hx(0x2A2A2A), line: hx(0x2A2A2A),
        now: hx(0xFFB36E), button: hx(0x60A5FA), buttonInk: hx(0x0B1220), pill: hx(0x2A2A2A), pillInk: hx(0xF5F5F5),
        starOpacity: 0, sidebar: hx(0x111111), water: .dark)
}

// MARK: Environment

private struct SkyPaletteKey: EnvironmentKey {
    static let defaultValue = WindowSkyPalette.plain(dark: false)
}

private struct SkyMotionModeKey: EnvironmentKey {
    static let defaultValue = SkyMotionMode()
}

/// What the window's water and sky may do: `rises` (the tide rising when a pane shows) and `ambient` (halo, stars, glints,
/// bubbles). Both off for renders, Reduce Motion and Settings → "Gentle motion when idle" off; ambient also stops while the
/// window is hidden or covered.
struct SkyMotionMode: Equatable {
    var rises = false
    var ambient = false
}

extension EnvironmentValues {
    /// The window's palette: the sky's, or the plain light or dark with the sky off. Set by `skyScene(band:)`.
    var skyPalette: WindowSkyPalette {
        get { self[SkyPaletteKey.self] }
        set { self[SkyPaletteKey.self] = newValue }
    }

    var skyMotion: SkyMotionMode {
        get { self[SkyMotionModeKey.self] }
        set { self[SkyMotionModeKey.self] = newValue }
    }
}

private struct SkyScene: ViewModifier {
    let band: SkyBand?
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let palette = band.map(WindowSkyPalette.sky) ?? .plain(dark: scheme == .dark)
        content
            .environment(\.skyPalette, palette)
            .environment(\.colorScheme, palette.isDark ? .dark : .light)
    }
}

extension View {
    /// Draws this view under `band`'s sky: the palette in the environment, and the colour scheme the sky is light or dark in.
    /// A nil band is the sky switched off: the plain palette in whatever scheme the view already has.
    func skyScene(band: SkyBand?) -> some View { modifier(SkyScene(band: band)) }
}
