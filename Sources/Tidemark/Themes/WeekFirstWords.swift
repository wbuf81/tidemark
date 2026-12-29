import SwiftUI
import TidemarkCore

/// The week-first card's words: the plan and which one to use, the week big with whether it will last, and the 5 hours as
/// a slim bar. Drawn in one ink, so water can split two copies along its wave as it does the classic words.
struct WeekFirstWords: View, Equatable {
    let name: String
    let state: PlanState?
    let old: Bool
    let card: WeekFirstCard
    let tag: CardTag?
    let theme: WidgetTheme
    let ink: WaterInk
    /// The big number while it counts to a new reading.
    let counting: Int?
    let fit: WeekFirstCard.Fit
    /// Too narrow for the pill's word beside the name.
    let narrow: Bool
    /// A point at text size 1.
    let k: CGFloat

    /// A narrow card gives the verdict more of the row.
    private var bigSize: CGFloat { narrow ? min(fit.bigSize, 21) : fit.bigSize }
    private var fg: Color { old ? ink.dim : ink.fg }

    private func color(_ tone: WeekFirstCard.Tone) -> Color {
        guard !old else { return ink.dim }
        return switch tone {
        case .plain: ink.fg
        case .good: ink.good
        case .warn: ink.warn
        case .bad: ink.red
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                StateShape(state, hollow: old, size: 8 * k).padding(.trailing, 5 * k)
                FittedLine(name, sizes: [11, 10, 9], weight: .medium, theme: theme, k: k).foregroundStyle(ink.name)
                Spacer(minLength: 4 * k)
                if let tag { CardTagPill(tag: tag, theme: theme, ink: ink, k: k, arrowOnly: narrow) }
            }
            .frame(height: 14 * k)
            HStack(alignment: .bottom, spacing: 3 * k) {
                bigNumber.lineLimit(1).minimumScaleFactor(0.6).frame(height: bigSize * k, alignment: .bottom).layoutPriority(1)
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 0) {
                    if let verdict = card.verdict {
                        FittedLine(verdict, sizes: [10, 9, 8, 7.4], weight: .bold, theme: theme, k: k).foregroundStyle(color(card.tone)).frame(height: 12 * k)
                    }
                    if !fit.fiveRow, let five = card.five {
                        FittedLine("5h \(five.text)", sizes: [9.5, 8.6, 7.8], weight: .medium, theme: theme, k: k).foregroundStyle(five.hot ? ink.warn : fg).frame(height: 11 * k)
                    } else if let when = narrow ? card.whenDay : card.when, !card.isOut || !fit.fiveRow {
                        FittedLine(when, sizes: [9.5, 8.6, 7.8], weight: .medium, theme: theme, k: k).foregroundStyle(color(card.whenTone)).frame(height: 11 * k)
                    }
                }
                .padding(.bottom, 1 * k)
            }
            .padding(.top, 2 * k)
            if fit.fiveRow {
                Spacer().frame(height: 5 * k)
                if let five = card.five { fiveRow(five) }
                else if let back = card.back { Text(back).font(theme.font(10.5 * k, .medium)).foregroundStyle(fg).lineLimit(1).frame(height: 12 * k) }
            }
        }
        .monospacedDigit()
        .padding(.top, 7 * k).padding(.leading, 11 * k).padding(.trailing, 10 * k)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var bigNumber: Text {
        let number = Text(card.isOut ? card.big : counting.map(String.init) ?? card.big)
            .font(theme.font(bigSize * k, theme.bigWeight)).foregroundColor(fg)
        return card.isOut ? number : number + Text("%").font(theme.font(11 * k)).foregroundColor(fg)
    }

    private func fiveRow(_ five: WeekFirstCard.FiveBar) -> some View {
        let color = five.hot ? ink.warn : fg
        return HStack(spacing: 5 * k) {
            Text("5h")
            GeometryReader { geo in
                Capsule().fill(ink.track)
                    .overlay(alignment: .leading) {
                        if five.fraction > 0 { Capsule().fill(color).frame(width: max(geo.size.width * five.fraction, geo.size.height)) }
                    }
                    .overlay(Capsule().strokeBorder(color.opacity(0.45), lineWidth: 0.6 * k))
            }
            .frame(height: 4.4 * k)
            Text(five.text).fixedSize()
        }
        .font(theme.font(9.5 * k, .medium)).foregroundStyle(color).lineLimit(1)
        .frame(height: 12 * k)
    }
}

/// One line at the largest of `sizes` that fits, cut short only when none does. Scaling the text to fit would cut "↺ Sat 12pm"
/// short instead of shrinking it: the arrow comes from another font.
struct FittedLine: View {
    let text: String
    let sizes: [CGFloat]
    let weight: Font.Weight
    let theme: WidgetTheme
    let k: CGFloat

    init(_ text: String, sizes: [CGFloat], weight: Font.Weight, theme: WidgetTheme, k: CGFloat) {
        self.text = text; self.sizes = sizes; self.weight = weight; self.theme = theme; self.k = k
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            ForEach(sizes, id: \.self) { size in Text(text).font(theme.font(size * k, weight)).lineLimit(1).fixedSize() }
            Text(text).font(theme.font((sizes.last ?? 9) * k, weight)).lineLimit(1).truncationMode(.tail)
        }
    }
}

/// "Switch" filled, "Using" outlined. A narrow card has room for an arrow alone.
struct CardTagPill: View {
    let tag: CardTag
    let theme: WidgetTheme
    let ink: WaterInk
    let k: CGFloat
    var arrowOnly = false

    var body: some View {
        let go = tag == .switchTo
        Text(arrowOnly ? "→" : tag.label).font(theme.font(8.5 * k, .bold)).lineLimit(1).fixedSize()
            .foregroundStyle(go ? ink.onFg : ink.fg)
            .padding(.horizontal, (arrowOnly ? 3 : 5) * k).frame(height: 12.5 * k)
            .background(Capsule().fill(go ? ink.fg : ink.tagBack))
            .overlay(Capsule().strokeBorder(go ? .clear : ink.fg.opacity(0.7), lineWidth: 0.8 * k))
    }
}
