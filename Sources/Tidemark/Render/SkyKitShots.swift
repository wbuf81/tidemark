import AppKit
import SwiftUI
import TidemarkCore

/// `window-sky-kit`: the parts the redrawn panes share, on every sky. The light picture is dawn over day, the dark one
/// sunset over night; the same invented week in each.
enum SkyKitShots {
    @MainActor static func shots(_ stage: RenderStage) -> [Shot] {
        [
            Shot(screen: "window", state: "sky-kit", about: "The shared sky parts: sidebar, band with sun or moon and stars, title row, buttons, segmented control, big hours, cards, pills, day tanks (today with bubbles, future dashed), a tide, a card below the band. Light: dawn over day. Dark: sunset over night.", byLook: false) { dark in
                let bands: [SkyBand] = dark ? [.sunset, .night] : [.dawn, .day]
                return Renderer.picture(VStack(spacing: 0) { ForEach(bands, id: \.self) { SkyKitPanel(band: $0) } }, dark: dark)
            },
            Shot(screen: "window", state: "sky-kit-off", about: "The same parts with the sky switched off: the plain light or dark of the system, no gradient, sun, moon or stars.", byLook: false) { dark in
                Renderer.picture(SkyKitPanel(band: nil), dark: dark)
            },
        ]
    }
}

/// One window's worth of the shared parts, 1000 pt wide, under one sky (nil: sky off).
struct SkyKitPanel: View {
    let band: SkyBand?
    var body: some View {
        SkyKitWindow()
            .frame(width: 1000)
            .skyScene(band: band)
            .environment(\.renderSkyBand, band)
            .environment(\.renderStyle, .showcase)
    }
}

private struct SkyKitWindow: View {
    @Environment(\.skyPalette) private var palette

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            SkyKitSidebar()
            VStack(spacing: 0) {
                SkyBandHeader(name: "sky-kit") { SkyKitBand() }
                SkyKitBelow()
            }
            .frame(width: 830)
        }
        .skyBackdrop()
        .background(palette.surface)
    }
}

private struct SkyKitSidebar: View {
    @Environment(\.skyPalette) private var palette
    private let rows: [(String, String)] = [("Usage", "chart.xyaxis.line"), ("Week", "calendar.day.timeline.left"), ("Month", "calendar"),
                                            ("Trends", "chart.bar.xaxis"), ("Names & tags", "tag")]

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(rows, id: \.0) { title, symbol in
                let on = title == "Week"
                HStack(spacing: 9) {
                    Image(systemName: symbol).font(.system(size: 13)).opacity(0.8).frame(width: 16)
                    Text(title)
                }
                .font(Theme.font(14, on ? .semibold : .regular))
                .foregroundStyle(palette.fg)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(on ? palette.glass : .clear))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(on ? palette.glassLine : .clear, lineWidth: 1))
            }
            Text("Plans").font(Theme.font(12, .semibold)).foregroundStyle(palette.faint).padding(.horizontal, 10).padding(.top, 14).padding(.bottom, 4)
            ForEach(["Personal", "Harbor Labs"], id: \.self) { name in
                HStack(spacing: 9) {
                    Circle().fill(Palette.green).frame(width: 9, height: 9).frame(width: 16)
                    Text(name)
                }
                .font(Theme.font(14)).foregroundStyle(palette.fg)
                .padding(.horizontal, 10).padding(.vertical, 6)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10).padding(.top, 46).padding(.bottom, 14)
        .frame(width: MainLayout.sidebarWidth)
        .frame(maxHeight: .infinity)
        .background(palette.sidebar)
        .overlay(alignment: .trailing) { Rectangle().fill(palette.glassLine).frame(width: 1) }
    }
}

/// The band's content: title row, big hours with its note, a segmented control, two cards, and a week of tanks.
private struct SkyKitBand: View {
    @Environment(\.skyPalette) private var palette
    private let which = 0
    private let hours: [Double] = [7.17, 9.08, 3.08, 0, 0, 0, 0]
    private let days = ["Mon 19", "Tue 20", "Wed 21", "Thu 22", "Fri 23", "Sat 24", "Sun 25"]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SkyTitleRow(title: "19 – 25 October") {
                Button("‹ 12 Oct") {}.buttonStyle(.sky)
                Button("Today") {}.buttonStyle(.sky)
                Button("Report") {}.buttonStyle(.sky)
                Button("Copy summary") {}.buttonStyle(.skyPrimary)
            }
            HStack(alignment: .center, spacing: 18) {
                BigHours(seconds: 19.34 * 3600)
                VStack(alignment: .leading, spacing: 2) {
                    Text("so far this week").font(Theme.font(15, .bold)).foregroundStyle(palette.fg)
                    Text("Already past a usual week (18h 30m), and it’s only Wednesday.").font(Theme.font(14)).foregroundStyle(palette.dim)
                }
            }
            .padding(.top, 8)
            HStack(spacing: 10) {
                SkySegmented(options: [(0, "8 weeks"), (1, "13 weeks")], selection: .constant(which))
                Button("Disabled") {}.buttonStyle(.sky).disabled(true)
            }
            .padding(.top, 12)
            HStack(alignment: .top, spacing: 12) {
                SkyCard {
                    Text("Where it went").skyEyebrow()
                    Text("tide-tables took more than half your week (58%).").font(Theme.font(14)).foregroundStyle(palette.dim).padding(.top, 4)
                }
                SkyCard {
                    Text("Under which sky").skyEyebrow()
                    Text("Mostly daylight. You worked into sunset twice.").font(Theme.font(14)).foregroundStyle(palette.dim).padding(.top, 4)
                }
            }
            .padding(.top, 14)
            tanks.padding(.top, 16)
        }
    }

    private var tanks: some View {
        HStack(alignment: .bottom, spacing: 0) {
            Color.clear.frame(width: 52, height: 1)
            ForEach(0..<7, id: \.self) { i in
                VStack(spacing: 4) {
                    if hours[i] > 0 {
                        SkyPill(text: HoursText.short(hours[i] * 3600), small: i == 2 ? "so far" : "", style: i == 1 ? .high : .normal)
                    } else {
                        SkyPill(text: "ahead", style: .ahead)
                    }
                    WaterTank(fraction: hours[i] / 10, future: i > 2, today: i == 2, bubbles: i == 2, seed: 40 + i, riseDelay: Double(i) * 0.12)
                        .frame(height: 102)
                        .padding(.horizontal, 9)
                        .accessibilityLabel(Text(days[i]))
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

/// Below the band: a card on the window's colour, a tide and the text greys.
private struct SkyKitBelow: View {
    @Environment(\.skyPalette) private var palette
    private let tide: [CGPoint] = (0..<22).map { i in
        let h: [Double] = [6, 5, 0, 0, 4.5, 3, 6, 4, 2.5, 0, 0, 7, 8, 5, 3.5, 3.5, 0, 0, 7.2, 9.1, 3.1, 1.2]
        return CGPoint(x: Double(i) / 21, y: 1 - min(h[i] / 10, 1) * 0.8)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .bottom) {
                WaterFilled(shape: SmoothWaterShape(points: tide), top: 0.2)
                TideCrest(shape: SmoothWaterShape(points: tide, closed: false))
            }
            .frame(height: 70)
            .tideRise()
            SkyCard(below: true) {
                Text("A card below the band").skyEyebrow()
                Text("Words in the main ink, the dim ink and the faint ink.").font(Theme.font(14)).foregroundStyle(palette.fg).padding(.top, 4)
                Text("The water in each day is its hours: a full day is about 10 hours.").font(Theme.font(13)).foregroundStyle(palette.dim)
                Text("Click a day to open its week.").font(Theme.font(13)).foregroundStyle(palette.faint)
                HStack(spacing: 8) {
                    SkyPill(text: "9h 05m", style: .high)
                    SkyPill(text: "18h 30m", style: .usual)
                    SkyPill(text: "ahead", style: .ahead)
                    Rectangle().fill(palette.line).frame(height: 1)
                }
                .padding(.top, 6)
            }
        }
        .padding(EdgeInsets(top: 14, leading: 24, bottom: 24, trailing: 24))
    }
}
