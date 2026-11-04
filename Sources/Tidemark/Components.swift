import SwiftUI
import TidemarkCore

extension GlanceTone {
    /// The mark colour for a bar's fill: green has room, amber will fill or run out, red is full or nearly out.
    var color: Color {
        switch self {
        case .green: Palette.green
        case .amber: Palette.amber
        case .red: Palette.red
        case .none: Palette.faint
        }
    }

    /// The same for text, a shade darker where the mark's would not reach 4.5:1.
    var ink: Color {
        switch self {
        case .green, .none: Palette.bright
        case .amber: Palette.amberInk
        case .red: Palette.redInk
        }
    }
}

/// A small grey-bordered button, dark text like the mockup's, for the widget's messages: Retry, Sign in…
struct ActionChip: View {
    let title: String
    let k: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title).font(Theme.font(10.5 * k, .semibold)).foregroundStyle(Palette.fg)
                .padding(.horizontal, 8 * k).padding(.vertical, 3 * k)
                .overlay(RoundedRectangle(cornerRadius: 5 * k).strokeBorder(Palette.track, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
