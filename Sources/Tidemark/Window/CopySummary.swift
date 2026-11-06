import AppKit
import SwiftUI
import TidemarkCore

/// What "Copy summary" puts on the pasteboard: the band of sky (no buttons), the tanks, the headings and the grid, under the
/// sky of the moment, with no sidebar. Titles the model hides stay hidden; the model already masked them.
struct CopySummaryView: View {
    let week: WeekModel
    let now: Date
    let calendar: Calendar
    var usual: UsualWeek?
    var twentyFourHour = Formatting.prefers24Hour()
    static let width: CGFloat = 1000

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SkyBandHeader(name: "week") {
                WeekBandContent(week: week, now: now, calendar: calendar, usual: usual) { EmptyView() }
            }
            WeekBelow(week: week, now: now, calendar: calendar, twentyFourHour: twentyFourHour)
        }
        .frame(width: Self.width, alignment: .topLeading)
        .skyBackdrop()
        .background(SkySurface())
    }
}

/// The window's own colour, under the sky.
private struct SkySurface: View {
    @Environment(\.skyPalette) private var palette
    var body: some View { palette.surface }
}

/// Puts the week on the general pasteboard as a picture, and says "Copied" for two seconds.
@MainActor
final class CopyState: ObservableObject {
    @Published private(set) var copied = false
    private var reset: Task<Void, Never>?

    /// The picture at 2×, in light or dark: what would go on the pasteboard.
    /// `sky` is the band the picture is drawn under (nil: the sky is off, so the plain light or dark). `usual` is the week's
    /// usual week, for the pace line.
    static func image(week: WeekModel, now: Date, calendar: Calendar, dark: Bool, sky: SkyBand? = nil, usual: UsualWeek? = nil,
                      twentyFourHour: Bool = Formatting.prefers24Hour()) -> NSBitmapImageRep? {
        let view = CopySummaryView(week: week, now: now, calendar: calendar, usual: usual, twentyFourHour: twentyFourHour)
            .skyScene(band: sky)
            .environment(\.renderSkyBand, sky)
        return Renderer.picture(view, dark: sky.map { !SkyTime.isLight($0) } ?? dark)
    }

    func copy(week: WeekModel, now: Date, calendar: Calendar, dark: Bool, sky: SkyBand? = nil, usual: UsualWeek? = nil) {
        guard let image = Self.image(week: week, now: now, calendar: calendar, dark: dark, sky: sky, usual: usual),
              let png = image.representation(using: .png, properties: [:]),
              let tiff = image.tiffRepresentation else { return }
        let board = NSPasteboard.general
        board.clearContents()
        board.setData(png, forType: .png)
        board.setData(tiff, forType: .tiff)
        copied = true
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested,
                             userInfo: [.announcement: "Copied", .priority: NSAccessibilityPriorityLevel.high.rawValue])
        reset?.cancel()
        reset = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if !Task.isCancelled { self?.copied = false }
        }
    }
}
