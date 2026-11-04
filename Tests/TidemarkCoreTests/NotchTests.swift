import CoreGraphics
import Foundation
import Testing
@testable import TidemarkCore

/// The notch at rest (a tiny glass of water and the big number's % per plan) and open (the widget's water cards on black).
@Suite struct NotchSizingTests {
    // Side padding, then each plan's slot: the 11 pt glass, its gap and a three-digit %.
    @Test func restWidthsBudgetTheGlassAndItsPercent() {
        #expect(NotchSizing.restRange(orgs: 1) == 76...148)
        #expect(NotchSizing.restRange(orgs: 2) == 124...268)
        #expect(NotchSizing.restRange(orgs: 3) == 172...388)
        #expect(NotchSizing.restRange(orgs: 0) == 76...148)
        #expect(NotchSizing.clampRest(40, orgs: 2) == 124)
        #expect(NotchSizing.clampRest(900, orgs: 2) == 268)
        #expect(NotchSizing.clampRest(214, orgs: 2) == 214)
    }

    @Test func theGlassIs11By15AndItsWaterSitsAtTheLevel() {
        #expect(NotchTank.width == 11 && NotchTank.height == 15)
        // The surface is measured from the glass's top, inside its 1.5 pt rim: full at the rim, empty at the floor.
        #expect(NotchTank.surface(used: 100) == 1.5)
        #expect(NotchTank.surface(used: 0) == 13.5)
        #expect(abs(NotchTank.surface(used: 58) - (1.5 + 0.42 * 12)) < 1e-9)
        #expect(NotchTank.surface(used: 140) == 1.5)
        #expect(NotchTank.surface(used: -5) == 13.5)
    }

    @Test func theNumberBesideTheGlassIsTheBigNumbersLimit() {
        #expect(NotchTank.text(big: .fiveHours, five: 34.4, week: 58) == "34%")
        #expect(NotchTank.text(big: .week, five: 34, week: 57.6) == "58%")
        // The 5 hours count for nothing while the week is out: the card says Out, so does the notch.
        #expect(NotchTank.text(big: .fiveHours, five: 12, week: 100) == "Out")
        #expect(NotchTank.text(big: .week, five: 12, week: 100) == "100%")
    }

    // The open notch is the bar's cards on black: 10 pt of padding, 8 pt between cards, 82 pt tall cards.
    @Test func theOpenNotchHoldsTheWidgetsWaterCards() {
        #expect(NotchSizing.openHeight == 102)
        #expect(NotchSizing.openHeight == WaterLayout.stripCardHeight(compact: false) + 2 * NotchSizing.openPadding)
        // 20 pt of padding, then the cards (120 pt at M, 160 at L) with 8 pt gaps. Plain numbers: Xcode 16's compiler
        // can't type-check an #expect with a long literal sum in time.
        #expect(NotchSizing.openWidth(orgs: 2, size: .m) == 268)   // 20 + 2×120 + 8
        #expect(NotchSizing.openWidth(orgs: 2, size: .l) == 348)   // 20 + 2×160 + 8
        #expect(NotchSizing.openWidth(orgs: 3, size: .m) == 396)   // 20 + 3×120 + 16
        #expect(NotchSizing.openWidth(orgs: 1, size: .m) == 140)   // 20 + 120
        #expect(NotchSizing.openWidth(orgs: 0, size: .m) == 140)
    }

    @Test func eachOpenCardGetsTheFullCardAtBothSizes() {
        for size in [NotchOpenSize.m, .l] {
            let card = NotchSizing.openCardWidth(size)
            #expect(!WaterLayout.isCompact(cardWidth: card), "\(size)")
            #expect(WaterLayout.fit(room: WaterLayout.stripCardHeight(compact: false), compact: false).bottomRow)
        }
    }

    @Test func plansLimitsOffOpenToTheStatusCardAndTheWeekCard() {
        #expect(LimitsOffCards.statusWidth == 92)
        #expect(LimitsOffCards.weekWidth == 148)
        #expect(LimitsOffCards.height == 82)
        #expect(NotchSizing.openWidth(limitsOff: true, weekCard: true) == 268)   // 20 + 92 + 8 + 148
        #expect(NotchSizing.openWidth(limitsOff: true, weekCard: false) == 112)  // 20 + 92
    }

    @Test func opensNoNarrowerThanRest() {
        #expect(NotchSizing.openWidth(orgs: 2, size: .m, restWidth: 320) == 320)
        #expect(NotchSizing.openWidth(orgs: 2, size: .m, restWidth: 214) == 268)
    }
}

/// Where the notch's glass and window go. The 2560 × 1440 display has a 25 pt menu bar and a
/// bottom Dock reserving 90 pt.
@Suite struct NotchPlacementTests {
    let screen = CGRect(x: 0, y: 0, width: 2560, height: 1440)
    let visible = CGRect(x: 0, y: 90, width: 2560, height: 1325)
    let rest = CGSize(width: 214, height: 38)
    let open = CGSize(width: 380, height: 84)

    func frames(_ size: CGSize, _ place: NotchPlace, _ look: NotchLook, visible v: CGRect? = nil) -> NotchFrames {
        NotchPlacement.frames(size: size, place: place, look: look, screen: screen, visible: v ?? visible)
    }

    @Test func hardwareTopRightIsFlushUnderTheMenuBarWithFlares() {
        let f = frames(rest, .topRight, .hardware)
        #expect(f.glass == CGRect(x: 2346, y: 1377, width: 214, height: 38))
        #expect(f.window == CGRect(x: 2332, y: 1363, width: 228, height: 52))
    }

    @Test func hardwareBottomRightIsFlushInTheCorner() {
        let f = frames(rest, .bottomRight, .hardware)
        #expect(f.glass == CGRect(x: 2346, y: 0, width: 214, height: 38))
        #expect(f.window == CGRect(x: 2332, y: 0, width: 228, height: 52))
    }

    @Test func islandFloatsOffTheEdges() {
        let top = frames(rest, .topRight, .island)
        #expect(top.glass == CGRect(x: 2338, y: 1371, width: 214, height: 38))
        #expect(top.window == CGRect(x: 2314, y: 1347, width: 262, height: 86))
        let bottom = frames(rest, .bottomRight, .island)
        #expect(bottom.glass == CGRect(x: 2338, y: 8, width: 214, height: 38))
        #expect(bottom.window == CGRect(x: 2314, y: -16, width: 262, height: 86))
    }

    @Test func theFlareScalesWithTheText() {
        let f = NotchPlacement.frames(size: CGSize(width: 428, height: 76), place: .topRight, look: .hardware,
                                      screen: screen, visible: visible, scale: 2)
        #expect(f.glass == CGRect(x: 2132, y: 1339, width: 428, height: 76))
        #expect(f.window == CGRect(x: 2104, y: 1311, width: 456, height: 104))
    }

    @Test func itGrowsFromItsCorner() {
        for look in NotchLook.allCases {
            for place in NotchPlace.allCases {
                let a = frames(rest, place, look).glass, b = frames(open, place, look).glass
                #expect(a.maxX == b.maxX, "\(look) \(place)")
                if place == .topRight { #expect(a.maxY == b.maxY, "\(look) \(place)") }
                else { #expect(a.minY == b.minY, "\(look) \(place)") }
            }
        }
    }

    @Test func aRightDockPushesItLeft() {
        let rightDock = CGRect(x: 0, y: 0, width: 2470, height: 1415)
        #expect(frames(rest, .topRight, .hardware, visible: rightDock).glass.maxX == 2470)
        #expect(frames(rest, .bottomRight, .island, visible: rightDock).glass.maxX == 2462)
    }
}
