import CoreGraphics
import Foundation

/// The side strip's two layouts: wide (the bar's full water card) and narrow (the compact card).
public enum StripSize: Sendable { case narrow, wide }

/// How wide the widget is. Widths are points at text size 1: on screen they're multiplied by the text scale. The bar
/// splits its width between the plans' water cards (`WaterLayout`); the strip's cards are as wide as the strip.
public enum WidgetSizing {
    /// Each org's slot: the smallest and largest.
    static let slotMin = 52.0
    static let slotMax = 280.0
    public static let stripMin = 56.0
    public static let stripMax = 150.0
    /// A strip this wide shows the full card; narrower, the compact one.
    static let stripWideFrom = WaterLayout.compactBelow

    /// From one minimum slot per org to one maximum slot per org. No orgs counts as one.
    public static func widthRange(orgs: Int) -> ClosedRange<Double> {
        let n = Double(max(orgs, 1))
        return (n * slotMin)...(n * slotMax)
    }

    public static func clampWidth(_ width: Double, orgs: Int) -> Double {
        let range = widthRange(orgs: orgs)
        return min(max(width, range.lowerBound), range.upperBound)
    }

    public static func clampStrip(_ width: Double) -> Double { min(max(width, stripMin), stripMax) }

    public static func stripSize(width: Double) -> StripSize { width >= stripWideFrom ? .wide : .narrow }

    /// The width to draw at, on screen: the owner's, narrowed to the gap beside a bottom Dock
    /// when the widget sits in a bottom corner (or was never moved), the setting is on, and the
    /// gap holds at least `minimum`. Otherwise `wanted`, and the placement puts a widget too
    /// wide for the gap above the Dock.
    public static func fittedWidth(wanted: Double, minimum: Double, spot: WidgetSpot?, fitBesideDock: Bool,
                                   screen: CGRect, visible: CGRect, dockWidth: Double?) -> Double {
        guard fitBesideDock, let dockWidth, visible.minY > screen.minY + 1 else { return wanted }
        let room: Double
        switch spot {
        case nil, .snapped(.bottomRight)?:
            room = ((visible.maxX - 12) - (screen.midX + dockWidth / 2 + 8)).rounded(.down)
        case .snapped(.bottomLeft)?:
            room = ((screen.midX - dockWidth / 2 - 8) - (visible.minX + 12)).rounded(.down)
        default:
            return wanted
        }
        return room >= minimum ? min(wanted, room) : wanted
    }

    /// The width to save when a drag on the inner edge is released, nil to save nothing: a click
    /// or a drag that went nowhere changes nothing, and widening a widget that was narrowed
    /// beside the Dock keeps the owner's wider `saved` width (unless the drag went past it).
    /// Dragging narrower always sticks.
    public static func widthToSave(start: Double, end: Double, saved: Double, narrowed: Bool) -> Double? {
        guard abs(end - start) >= 0.5 else { return nil }
        return narrowed && end > start ? max(saved, end) : end
    }

    /// The widths that replace the compact and full widgets: compact (the default) was about
    /// 280 pt across and a 68 pt strip; full about 520 and 104.
    public static func migratedWidths(compact: Bool?) -> (width: Double, strip: Double) {
        compact == false ? (520, 104) : (280, 68)
    }
}
