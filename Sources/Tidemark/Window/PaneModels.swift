import AppKit
import Combine
import SwiftUI
import TidemarkCore

// The few views the three panes share. Each pane's model is in its own file (MonthPaneModel, TrendsPaneModel,
// NamesPaneModel).

// MARK: - Shared chrome

/// A pane's title and the buttons on its right (mockup: `.mhead`).
struct PaneHeader<Buttons: View>: View {
    let title: String
    @ViewBuilder var buttons: Buttons

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(title)
                .font(.system(size: 21, weight: .bold))
                .foregroundStyle(Palette.bright)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 12)
            HStack(spacing: 6) { buttons }
        }
    }
}

/// One of the mockup's `.btn`s; `primary` is the selected one of a segmented set.
struct PaneButton: View {
    let title: String
    var primary = false
    var label: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(primary ? Color(nsColor: NSColor(name: nil) { a in
                    a.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(srgbRed: 0x0B / 255, green: 0x16 / 255, blue: 0x24 / 255, alpha: 1) : .white
                }) : Palette.fg)
                .padding(.horizontal, 11)
                .frame(minHeight: 26)
                .background(RoundedRectangle(cornerRadius: 6).fill(primary ? Palette.blue : Palette.tile))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(primary ? Palette.blue : Palette.line, lineWidth: 1))
                .contentShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label ?? title)
        .accessibilityAddTraits(primary ? [.isSelected] : [])
    }
}

/// The note under a pane (mockup: 11.5 px, dim).
struct PaneNote: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 11.5))
            .foregroundStyle(Palette.dim)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// A value a view keeps for itself (the SDK this builds with has no usable `@State`).
@MainActor
final class PaneBox<Value>: ObservableObject {
    @Published var value: Value
    init(_ value: Value) { self.value = value }
}
