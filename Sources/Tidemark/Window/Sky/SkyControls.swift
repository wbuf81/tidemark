import SwiftUI
import TidemarkCore

/// A button on the sky (the mockup's `.w22b`): translucent glass with a hairline; `primary` is the filled one (`.w22b.pri`).
struct SkyButtonStyle: ButtonStyle {
    var primary = false
    @Environment(\.skyPalette) private var palette
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)
        configuration.label
            .font(Theme.font(13.5, primary ? .semibold : .medium))
            .foregroundStyle(primary ? palette.buttonInk : palette.fg)
            .lineLimit(1)
            .padding(.horizontal, 13)
            .padding(.vertical, 5)
            .background(shape.fill(primary ? palette.button : palette.glass))
            .overlay(shape.strokeBorder(primary ? Color.clear : palette.glassLine, lineWidth: 1))
            .contentShape(shape)
            .opacity(!enabled ? 0.45 : configuration.isPressed ? 0.8 : 1)
    }
}

extension ButtonStyle where Self == SkyButtonStyle {
    static var sky: SkyButtonStyle { SkyButtonStyle() }
    static var skyPrimary: SkyButtonStyle { SkyButtonStyle(primary: true) }
}

/// A row of choices in one glass capsule, the chosen one filled (`.w22seg`).
struct SkySegmented<Value: Hashable>: View {
    let options: [(value: Value, label: String)]
    @Binding var selection: Value
    @Environment(\.skyPalette) private var palette

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                let chosen = option.value == selection
                Button { selection = option.value } label: {
                    Text(option.label)
                        .font(Theme.font(13.5, chosen ? .semibold : .medium))
                        .foregroundStyle(chosen ? palette.buttonInk : palette.dim)
                        .lineLimit(1)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(chosen ? palette.button : Color.clear))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        .padding(3)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(palette.glass))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(palette.glassLine, lineWidth: 1))
    }
}

/// A note card (`.w22card`): translucent glass on the sky, or, with `below`, the solid card on the window's own colour
/// (`.w22below .w22card`).
struct SkyCard<Content: View>: View {
    var below = false
    @ViewBuilder var content: Content
    @Environment(\.skyPalette) private var palette

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        VStack(alignment: .leading, spacing: 0) { content }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(shape.fill(below ? palette.card : palette.glass))
            .overlay(shape.strokeBorder(below ? palette.cardLine : palette.glassLine, lineWidth: 1))
    }
}

/// A small label on the water or a chart (`.w22tlab`): a chip with the hours; `high` is the filled one (high tide), `ahead`
/// is bare text for what hasn't happened yet, `usual` a smaller chip.
struct SkyPill: View {
    enum Style { case normal, high, ahead, usual }
    let text: String
    var small = ""
    var style = Style.normal
    @Environment(\.skyPalette) private var palette

    var body: some View {
        HStack(spacing: 4) {
            Text(text).font(Theme.font(style == .usual ? 12 : 13, style == .ahead ? .medium : .semibold))
            if !small.isEmpty { Text(small).font(Theme.font(11.5, .medium)).opacity(0.75) }
        }
        .lineLimit(1)
        .fixedSize()
        .foregroundStyle(ink)
        .padding(.horizontal, 9)
        .padding(.vertical, style == .usual ? 4 : 5)
        .background {
            if style != .ahead {
                Capsule().fill(style == .high ? palette.button : palette.pill)
                    .shadow(color: .black.opacity(0.22), radius: 5, y: 3)
            }
        }
    }

    private var ink: Color {
        switch style {
        case .high: palette.buttonInk
        case .ahead: palette.faint
        case .normal, .usual: palette.pillInk
        }
    }
}

private struct SkyEyebrow: ViewModifier {
    @Environment(\.skyPalette) private var palette
    func body(content: Content) -> some View {
        content.font(Theme.font(12, .bold)).tracking(0.5).textCase(.uppercase).foregroundStyle(palette.faint)
    }
}

extension View {
    /// The small capital label over a card's words (`.w22eb`).
    func skyEyebrow() -> some View { modifier(SkyEyebrow()) }
}

/// The pane's big number (`.w22big`): 56 pt ultralight digits with 26 pt light units beside them, "19h 20m".
struct BigHours: View {
    let seconds: TimeInterval
    @Environment(\.skyPalette) private var palette

    var body: some View {
        let parts = HoursText.parts(seconds)
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    Text(part.value).font(.system(size: 56, weight: .ultraLight).monospacedDigit()).tracking(-1.7).foregroundStyle(palette.fg)
                    Text(part.unit).font(.system(size: 26, weight: .light)).foregroundStyle(palette.dim)
                }
            }
        }
        .lineLimit(1)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(HoursText.spoken(seconds))
    }
}

/// The band's title row (`.w22hrow`): the title at 24 pt bold, the buttons at the right; under 540 pt the buttons drop below.
struct SkyTitleRow<Buttons: View>: View {
    let title: String
    @ViewBuilder var buttons: Buttons
    @Environment(\.skyPalette) private var palette

    private func heading(lines: Int) -> some View {
        Text(title)
            .font(.system(size: 24, weight: .bold))
            .tracking(-0.24)
            .foregroundStyle(palette.fg)
            .lineLimit(lines)
            .truncationMode(.tail)
            .accessibilityAddTraits(.isHeader)
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                heading(lines: 1).fixedSize()
                Spacer(minLength: 12)
                HStack(spacing: 8) { buttons }.fixedSize()
            }
            VStack(alignment: .leading, spacing: 10) {
                heading(lines: 2)
                HStack(spacing: 8) { buttons }.fixedSize()
            }
        }
    }
}
