import SwiftUI
import TidemarkCore

/// One plan on the sky: the widget's own water card at twice its size (the chosen plan outlined in the now colour; Claude Code
/// working on it sets the bubbles going), and under it a glass pill with the plan's shape and its verdict in one line. The whole
/// slot is a button that chooses the plan.
struct UsageSlot: View {
    @ObservedObject var model: AppModel
    let org: Org
    let plan: UsageSummary.Plan
    let selected: Bool
    let windowRuns: Bool
    let choose: () -> Void

    @Environment(\.skyPalette) private var palette

    /// The widget's card is 120 × 82 at text size 1; the page draws it at twice that.
    static let scale: CGFloat = 2
    static let cardWidth: CGFloat = 120
    static let cardHeight: CGFloat = 82

    var body: some View {
        let _ = ViewCount.hit("UsageSlot")
        Button(action: choose) {
            VStack(alignment: .leading, spacing: 8) {
                card
                pill
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(plan.voiceOver)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    private var card: some View {
        let k = Self.scale
        let fit = WaterLayout.fit(room: Double(Self.cardHeight), compact: false)
        let shape = RoundedRectangle(cornerRadius: 16 * k, style: .continuous)
        return WaterCardView(data: model.waterData(for: org), choices: model.waterChoices, width: Self.cardWidth, fit: fit,
                             compact: false, k: k, windowRuns: windowRuns)
            .frame(width: Self.cardWidth * k, height: Self.cardHeight * k)
            .clipShape(shape)
            .shadow(color: .black.opacity(0.22), radius: 7, y: 5)
            .overlay { if selected { shape.strokeBorder(palette.now, lineWidth: 2.5) } }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var pill: some View {
        UsageGlassPill {
            StateShape(plan.state, hollow: plan.stale, size: 9)
            if let verdict {
                (Text(verdict.head).fontWeight(.bold).foregroundColor(UsageInk.verdict(verdict.tone, palette))
                    + Text(verdict.tail).foregroundColor(palette.dim))
            } else {
                Text(plan.end).foregroundColor(palette.dim)
            }
        }
        .minimumScaleFactor(0.85)
    }

    private var verdict: ShortVerdict? {
        guard let raw = model.latest[org.id] else { return nil }
        return PlanVerdict.short(reading: raw.adjusted(to: model.now), forecast: model.forecast(for: org), state: plan.state ?? .fine,
                                 readAt: raw.time, stale: plan.stale, now: model.now, formatting: model.formatting,
                                 thresholds: model.settings.thresholds)
    }
}

/// Claude Code on the sky: which plan it is on and what it is doing, with today's advice on switching (`/login` set as code).
struct UsageCodeCard: View {
    @ObservedObject var model: AppModel
    let org: Org
    @Environment(\.skyPalette) private var palette

    var body: some View {
        let _ = ViewCount.hit("UsageCodeCard")
        SkyCard {
            Text("Claude Code").skyEyebrow()
            HStack(spacing: 9) {
                dots
                usageText(UsageCopy.codeHeading(mood: model.codeMood, plan: org.name), bold: palette.fg, plain: palette.fg)
                    .font(Theme.font(18, .semibold)).lineLimit(2)
            }
            .padding(.top, 8).padding(.bottom, 6)
            if let advice = model.advice {
                advise(UsageCopy.switchHow(to: advice.target.name, reason: advice.reason))
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .combine)
    }

    private var dots: some View {
        HStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { _ in Circle().fill(palette.button).frame(width: 6, height: 6) }
        }
        .accessibilityHidden(true)
    }

    /// The advice, with `/login` set as code.
    private func advise(_ text: String) -> some View {
        let parts = text.components(separatedBy: "/login")
        var t = Text(parts[0])
        for part in parts.dropFirst() {
            t = t + Text("/login").font(.system(size: 12.5, weight: .semibold, design: .monospaced)) + Text(part)
        }
        return t.font(Theme.font(13.5)).foregroundStyle(palette.dim).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
    }
}
