import CoreGraphics
import Foundation
import Testing
@testable import TidemarkCore

/// The widget's width: how much room each plan's water card gets, and the strip's.
@Suite struct WidgetSizeTests {
    @Test func widthsAreClamped() {
        #expect(WidgetSizing.clampWidth(600, orgs: 2) == 560)
        #expect(WidgetSizing.clampWidth(90, orgs: 2) == 104)
        #expect(WidgetSizing.clampWidth(300, orgs: 2) == 300)
        #expect(WidgetSizing.widthRange(orgs: 2) == 104...560)
        #expect(WidgetSizing.widthRange(orgs: 1) == 52...280)
        #expect(WidgetSizing.widthRange(orgs: 3) == 156...840)
        // No orgs yet (signed out, loading): laid out as one.
        #expect(WidgetSizing.widthRange(orgs: 0) == 52...280)
    }

    // The least width still gives each card more than its initial: 52 pt is the narrowest a card gets.
    @Test func theLeastACardGetsIsTheCompactForm() {
        #expect(WaterLayout.isCompact(cardWidth: WaterLayout.cardWidth(total: WidgetSizing.widthRange(orgs: 2).lowerBound, count: 2)))
    }

    @Test func stripSizes() {
        #expect(WidgetSizing.clampStrip(40) == 56)
        #expect(WidgetSizing.clampStrip(200) == 150)
        // Wide from where the water card stops being compact.
        #expect(WidgetSizing.stripSize(width: 99) == .narrow)
        #expect(WidgetSizing.stripSize(width: 100) == .wide)
    }

    @Test func releaseSavesWhatTheDragEndedOn() {
        // A click, or a drag that went nowhere, saves nothing.
        #expect(WidgetSizing.widthToSave(start: 280, end: 280.3, saved: 280, narrowed: false) == nil)
        // Dragging narrower sticks, even from a narrowed widget.
        #expect(WidgetSizing.widthToSave(start: 373, end: 300, saved: 520, narrowed: true) == 300)
        // Widening a widget narrowed beside the Dock keeps the wider saved width.
        #expect(WidgetSizing.widthToSave(start: 373, end: 400, saved: 520, narrowed: true) == 520)
        #expect(WidgetSizing.widthToSave(start: 373, end: 560, saved: 520, narrowed: true) == 560)
        // A plain widen saves where it ended.
        #expect(WidgetSizing.widthToSave(start: 280, end: 340, saved: 280, narrowed: false) == 340)
    }

    @Test func compactMigratesToWidths() {
        // (#expect can't take a tuple comparison, so compare the parts.)
        let unset = WidgetSizing.migratedWidths(compact: nil)
        #expect(unset.width == 280 && unset.strip == 68)
        let compact = WidgetSizing.migratedWidths(compact: true)
        #expect(compact.width == 280 && compact.strip == 68)
        let full = WidgetSizing.migratedWidths(compact: false)
        #expect(full.width == 520 && full.strip == 104)
    }
}

/// Beside a bottom Dock, the widget narrows to the gap instead of covering the Dock. On the
/// 2560 pt display a 1773 pt Dock leaves 373.5 pt each side, floored to 373 pt (from its edge + 8 pt to 12 pt
/// from the screen edge).
@Suite struct FitBesideDockTests {
    func fitted(_ wanted: Double, spot: WidgetSpot? = nil, fit: Bool = true, dock: Double? = 1773,
                visible: CGRect = visibleWithDock) -> Double {
        WidgetSizing.fittedWidth(wanted: wanted, minimum: 104, spot: spot, fitBesideDock: fit,
                                 screen: screen, visible: visible, dockWidth: dock)
    }

    @Test func aWidgetThatFitsKeepsItsWidth() {
        #expect(fitted(280) == 280)
    }

    @Test func aWideWidgetNarrowsToTheGap() {
        #expect(fitted(520) == 373)
        #expect(fitted(520, spot: .snapped(.bottomLeft)) == 373)
        #expect(fitted(520, spot: .snapped(.bottomRight)) == 373)
    }

    // The saved width isn't touched, so a smaller Dock gives the room back.
    @Test func theWidthComesBackWhenTheDockShrinks() {
        #expect(fitted(520, dock: 1773) == 373)
        #expect(fitted(520, dock: 1400) == 520)
    }

    @Test func noRoomLeavesTheWidthToSitAboveTheDock() {
        #expect(fitted(280, dock: 2400) == 280)
    }

    @Test func onlyBottomCornersBesideABottomDock() {
        #expect(fitted(520, fit: false) == 520)
        #expect(fitted(520, spot: .snapped(.topRight)) == 520)
        #expect(fitted(520, spot: .snapped(.rightMiddle)) == 520)
        #expect(fitted(520, spot: .free(WidgetOffset(right: 40, bottom: 6))) == 520)
        #expect(fitted(520, dock: nil) == 520)
        #expect(fitted(520, visible: CGRect(x: 0, y: 0, width: 2560, height: 1415)) == 520)
    }

    // The fitted widget sits beside the Dock, at the Dock's height, not above it.
    @Test func theFittedWidgetSitsBesideTheDock() {
        let width = fitted(520)
        let origin = WidgetPlacement.origin(size: CGSize(width: width, height: 82), screen: screen,
                                            visible: visibleWithDock, spot: nil, dockWidth: 1773)
        #expect(origin.y == 6)
        #expect(origin.x >= 1280 + 1773 / 2 + 8)
    }
}

/// The status slot at the start of the widget (B3.3).
