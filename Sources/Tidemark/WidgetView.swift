import SwiftUI
import TidemarkCore

/// The always-on widget: one water card per plan (see `WaterLayout`). A horizontal bar as tall as the Dock, or a strip
/// on the left and right edges. Contents scale with the Dock's icon size and the owner's text size.
struct WidgetView: View {
    @ObservedObject var model: AppModel
    var actions: AppActions
    /// The width to lay out at, in points at text size 1; nil uses the model's (what `DockController` set).
    var width: CGFloat? = nil

    var body: some View {
        Group { if model.vertical { strip } else { bar } }
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 4)
            .onChanged { _ in actions.dragChanged() }
            .onEnded { _ in actions.dragEnded() })
        .simultaneousGesture(MagnificationGesture()
            .onChanged { actions.pinch($0, false) }
            .onEnded { actions.pinch($0, true) })
        .onTapGesture { actions.openWindow(.usage, nil) }
        .contextMenu { WidgetMenu(model: model, actions: actions) }
    }

    private var k: CGFloat { model.widgetScale }

    private var layoutWidth: CGFloat { width ?? model.layoutWidth }

    private var theme: WidgetTheme { model.settings.widgetTheme }
    private var messageFace: some View { MessageFace(theme: theme, k: k, moves: model.settings.idleMotion && gate.runs) }

    @StateObject private var gate = MotionGate()
    @Environment(\.renderStyle) private var renderStyle

    /// One water card per plan with clear desktop between them, or one card with a message. The verdicts,
    /// Claude Code's chip and the switch band are not drawn here.
    @ViewBuilder
    private var bar: some View {
        if model.limitsOff {
            limitsOffBar
        } else {
            let total = WidgetSizing.clampWidth(Double(layoutWidth), orgs: model.orgs.count)
            Group {
                if let message = model.widgetMessage {
                    ZStack { messageFace; MessageCard(message: message, k: k, actions: actions, inset: 12).onScene(theme) }
                        .frame(width: CGFloat(max(total, 230)) * k, height: model.widgetHeight)
                } else {
                    let cardWidth = WaterLayout.cardWidth(total: total, count: model.orgs.count)
                    let compact = WaterLayout.isCompact(cardWidth: cardWidth)
                    let fit = WaterLayout.fit(room: Double(model.widgetHeight / k), compact: compact)
                    HStack(spacing: CGFloat(WaterLayout.gap) * k) {
                        ForEach(model.orgs) { org in
                            WaterCardView(data: model.waterData(for: org), choices: model.waterChoices, width: CGFloat(cardWidth),
                                          fit: fit, compact: compact, k: k, windowRuns: gate.runs || renderStyle != .live,
                                          open: { actions.openDetails(org.id, $0, .slot) })
                        }
                    }
                    .frame(width: CGFloat(total) * k, height: model.widgetHeight)
                }
            }
            .background { if renderStyle == .live { MotionGateReader(gate: gate) } }
        }
    }

    /// Plan limits off: Claude Code's status as a card, and the week as a card of water columns.
    private var limitsOffBar: some View {
        LimitsOffCardsView(model: model, actions: actions, k: k, windowRuns: gate.runs || renderStyle != .live)
            .frame(height: model.widgetHeight)
            .background { if renderStyle == .live { MotionGateReader(gate: gate) } }
    }

    /// The same water cards stacked, each as wide as the strip: the bar's full card from 100 pt (its week reset the day
    /// alone), the compact card under. A message is one card.
    private var strip: some View {
        let w = CGFloat(WidgetSizing.clampStrip(Double(layoutWidth)))
        let size = WidgetSizing.stripSize(width: Double(w))
        let compact = WaterLayout.isCompact(cardWidth: Double(w))
        let height = CGFloat(WaterLayout.stripCardHeight(compact: compact)) * k
        let fit = WaterLayout.fit(room: WaterLayout.stripCardHeight(compact: compact), compact: compact)
        return Group {
            if model.limitsOff {
                LimitsOffCardsView(model: model, actions: actions, k: k, stackedWidth: w, height: CGFloat(WaterLayout.stripCardHeight(compact: compact)),
                                   windowRuns: gate.runs || renderStyle != .live)
            } else if let message = model.widgetMessage {
                ZStack { StripMessage(message: message, size: size, k: k, actions: actions).onScene(theme) }.background { messageFace }
                    .frame(width: w * k).frame(minHeight: height)
            } else {
                VStack(spacing: CGFloat(WaterLayout.gap) * k) {
                    ForEach(model.orgs) { org in
                        WaterCardView(data: model.waterData(for: org), choices: model.waterChoices, style: .strip, width: w, fit: fit,
                                      compact: compact, k: k, windowRuns: gate.runs || renderStyle != .live,
                                      open: { actions.openDetails(org.id, $0, .stripSlot) })
                            .frame(height: height)
                    }
                }
                .frame(width: w * k)
            }
        }
        .background { if renderStyle == .live { MotionGateReader(gate: gate) } }
    }

    static let sizes: [(String, Double)] = [("Small", 0.8), ("Match Dock", 1), ("Large", 1.25), ("Extra large", 1.5)]

    static func title(_ point: SnapPoint) -> String {
        switch point {
        case .bottomRight: "Bottom right"
        case .bottomLeft: "Bottom left"
        case .topRight: "Top right"
        case .topLeft: "Top left"
        case .rightMiddle: "Right side"
        case .leftMiddle: "Left side"
        }
    }
}

extension View {
    /// An org reads as one button to VoiceOver, its sentence also the tooltip.
    func orgButton(_ summary: String, open: @escaping () -> Void) -> some View {
        accessibilityElement(children: .ignore)
            .accessibilityLabel(summary)
            .accessibilityHint("Opens the details")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, open)
            .contentShape(Rectangle())
            .onTapGesture(perform: open)
            .help(summary)
    }
}
