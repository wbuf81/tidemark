import SwiftUI
import TidemarkCore

/// Reds the Usage page adds to the sky's palette (the round 24 mockup): the warm red of a verdict that runs out early, the red of
/// the lock's words, and the fixed red of the "full" pill and the locked hatch. Light skies take the deep reds, dark ones the pale.
enum UsageInk {
    static func verdict(_ tone: ShortVerdict.Tone, _ p: WindowSkyPalette) -> Color {
        switch tone {
        case .alert: p.isDark ? hx(0xFFB089) : hx(0xC2410C)
        case .plain: p.fg
        case .quiet: p.dim
        }
    }

    /// The lock's words and the "at your recent pace it fills" line.
    static func alertText(_ p: WindowSkyPalette) -> Color { p.isDark ? hx(0xFF9C90) : hx(0xC93C30) }
    /// The "full" pill, the dot at the end of the forecast and the locked hatch.
    static let fullRed = hx(0xE5483A)

    static func hx(_ value: UInt32, _ alpha: Double = 1) -> Color {
        Color(.sRGB, red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255,
              blue: Double(value & 0xFF) / 255, opacity: alpha)
    }
}

/// A sentence of bold and plain runs from Core, in one `Text`.
func usageText(_ runs: [TextRun], bold: Color, plain: Color) -> Text {
    runs.reduce(Text("")) { text, run in
        text + (run.bold ? Text(run.text).fontWeight(.bold).foregroundColor(bold) : Text(run.text).foregroundColor(plain))
    }
}

/// One line on the sky in a glass capsule (the plan's verdict under its card).
struct UsageGlassPill<Content: View>: View {
    @ViewBuilder var content: Content
    @Environment(\.skyPalette) private var palette

    var body: some View {
        HStack(spacing: 7) { content }
            .font(Theme.font(13))
            .lineLimit(1)
            .padding(.horizontal, 11)
            .padding(.vertical, 5)
            .background(Capsule().fill(palette.glass))
            .overlay(Capsule().strokeBorder(palette.glassLine, lineWidth: 1))
    }
}

/// The page's switch (the mockup's `.w24sw`): 32 × 19, the thumb white, the track the button colour when on.
struct UsageSwitch: View {
    let on: Bool
    @Environment(\.skyPalette) private var palette

    var body: some View {
        Capsule().fill(on ? palette.button : palette.line)
            .frame(width: 32, height: 19)
            .overlay(alignment: on ? .trailing : .leading) {
                Circle().fill(on && palette.isDark ? palette.buttonInk : Color.white)
                    .shadow(color: .black.opacity(0.3), radius: 1, y: 1)
                    .frame(width: 15, height: 15).padding(2)
            }
            .accessibilityHidden(true)
    }
}

/// The plans' slots and Claude Code's card: each slot is 240 pt wide (the widget's card at twice its size) and a row holds as many
/// as fit; Claude Code's card (marked `usageCodeCard()`) takes what is left of the last row, or a row of its own when under
/// `codeMin` is left.
struct UsageSlotsLayout: Layout {
    var slot: CGFloat = 240
    var gap: CGFloat = 14
    var codeMin: CGFloat = 220

    private struct IsCode: LayoutValueKey { static let defaultValue = false }

    static func code(_ view: some View) -> some View { view.layoutValue(key: IsCode.self, value: true) }

    private func arrange(_ width: CGFloat, _ subviews: Subviews) -> (frames: [CGRect], height: CGFloat) {
        var frames = Array(repeating: CGRect.zero, count: subviews.count)
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, rowStart = 0
        func finishRow(_ end: Int) {
            for i in rowStart..<end where subviews[i][IsCode.self] { frames[i].size.height = rowHeight }
            y += rowHeight + gap
            x = 0; rowHeight = 0; rowStart = end
        }
        for (i, sub) in subviews.enumerated() {
            if sub[IsCode.self] {
                let room = width - x
                if x > 0, room < codeMin + gap { finishRow(i) }
                let w = x > 0 ? width - x : width
                let h = sub.sizeThatFits(ProposedViewSize(width: w, height: nil)).height
                frames[i] = CGRect(x: x, y: y, width: w, height: h)
                rowHeight = max(rowHeight, h)
                finishRow(i + 1)
            } else {
                if x > 0, x + slot > width + 0.5 { finishRow(i) }
                let h = sub.sizeThatFits(ProposedViewSize(width: slot, height: nil)).height
                frames[i] = CGRect(x: x, y: y, width: slot, height: h)
                x += slot + gap
                rowHeight = max(rowHeight, h)
            }
        }
        if rowStart < subviews.count { finishRow(subviews.count) }
        return (frames, max(y - gap, 0))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? (slot * 3 + gap * 2)
        return CGSize(width: width, height: arrange(width, subviews).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(bounds.width, subviews)
        for (sub, frame) in zip(subviews, result.frames) {
            sub.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), anchor: .topLeading,
                      proposal: ProposedViewSize(width: frame.width, height: frame.height))
        }
    }
}

extension View {
    /// Marks Claude Code's card in a `UsageSlotsLayout`.
    func usageCodeCard() -> some View { UsageSlotsLayout.code(self) }
}
