import SwiftUI
import TidemarkCore

/// The details card on the water card's face (dark #181E2C to #0D121B, light white to #F0F4F8, radius 22): a 300 by 132
/// water card across the top (the plan's two limits, the water at the Water shows level, bubbles while Claude Code
/// works on it), the verdict lines under it, then pace, the week's chart, the busiest hours and "Open Usage…", each
/// section divided by a 1 pt line. 300 pt wide; as tall as its contents.
struct PlanDetailsView: View {
    let id: String
    let name: String
    let details: PlanDetails
    let formatting: Formatting
    var now = Date()
    var isOld = false
    /// Claude Code is working on this plan (the header's bubbles).
    var working = false
    var choices = WaterChoices(big: .fiveHours, shows: .week, bubbles: true)
    var extras = WeekFirstExtras()
    var openUsage: () -> Void = {}

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let p = WaterPalette.for(scheme)
        let shape = RoundedRectangle(cornerRadius: DetailsPlacement.cornerRadius, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            header
            verdictSection(p)
            if let pace = details.pace { divider(p); paceSection(pace, p) }
            if details.hasHistory, let chart = details.chart {
                divider(p)
                VStack(alignment: .leading, spacing: 7) {
                    caption("This week", Self.legend(chart), p)
                    DetailsChart(chart: chart, formatting: formatting)
                }
                .padding(.horizontal, 16).padding(.vertical, 11)
            }
            divider(p)
            hoursSection(p)
            divider(p)
            // A real button, so the keyboard and VoiceOver reach it.
            Button(action: openUsage) {
                Text("Open Usage…").font(.system(size: 12.5, weight: .semibold)).foregroundColor(p.fg)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16).padding(.top, 11).padding(.bottom, 13)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open Usage for \(name)")
        }
        .frame(width: DetailsPlacement.width, alignment: .leading)
        .background(LinearGradient(colors: [p.faceTop, p.faceBottom], startPoint: .top, endPoint: .bottom))
        .clipShape(shape)
        .overlay(shape.strokeBorder(p.border, lineWidth: 1))
        .environment(\.layoutDirection, .leftToRight)
    }

    /// What the chart's legend names: only what is drawn (locked only when something is locked).
    static func legend(_ chart: LeftChart) -> String {
        var parts = ["used"]
        if chart.forecastEnd != nil { parts.append("if the pace holds") }
        if chart.lockedFrom != nil { parts.append("locked") }
        return parts.joined(separator: " · ")
    }

    private var header: some View {
        var data = WaterCardData(
            id: id, name: name, glance: details.glance, state: details.state, old: isOld, working: working,
            weekReset: details.weekReset, fiveReset: details.fiveReset, fiveNote: details.fiveNote, now: now, formatting: formatting,
            problem: nil,
            label: "\(name) details. " + Copy.widgetSummary(name, glance: details.glance, readAt: nil, now: now, formatting: formatting))
        data.extras = extras
        data.label += data.paceWords(choices) + data.tagWords(choices)
        return WaterCardView(data: data, choices: choices, style: .header, width: DetailsPlacement.width, fit: WaterLayout.headerFit,
                             compact: false, k: 1, windowRuns: true)
            .frame(height: DetailsPlacement.headerHeight)
            .accessibilityAddTraits(.isHeader)
    }

    /// The verdict lines in today's words, the hatch swatch before the locked one.
    private func verdictSection(_ p: WaterPalette) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            if let asOf = details.asOf {
                Text(asOf).font(.system(size: 11)).foregroundColor(p.dim).accessibilityLabel(asOf)
            }
            Text(details.sentence).font(.system(size: 12.5)).foregroundColor(p.fg).fixedSize(horizontal: false, vertical: true)
            if let locked = details.locked {
                HStack(spacing: 6) {
                    Canvas { ctx, size in
                        let box = Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 2)
                        TideHatch.fill(&ctx, region: box, spacing: 4, stripe: 1.4, stripeColor: p.red, base: p.red.opacity(0.18))
                    }
                    .frame(width: 12, height: 12).accessibilityHidden(true)
                    Text(locked).font(.system(size: 11.5)).foregroundColor(p.redInk)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(locked)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.top, 11).padding(.bottom, 12)
    }

    private func paceSection(_ pace: PaceReading, _ p: WaterPalette) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            caption("Pace", pace.text, p)
            HStack(spacing: 4) {
                ForEach([PaceLevel.light, .even, .fast], id: \.self) { level in
                    let on = level == pace.level
                    VStack(spacing: 5) {
                        Capsule().fill(on ? DetailsInk.blue : p.fg.opacity(0.12)).frame(height: 4)
                        Text(level.label).font(.system(size: 11.5, weight: on ? .semibold : .regular))
                            .foregroundColor(on ? p.fg : p.dim)
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Pace: \(pace.level.label.lowercased()), \(pace.text)")
        }
        .padding(.horizontal, 16).padding(.vertical, 11)
    }

    private func hoursSection(_ p: WaterPalette) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            if !details.hasHistory {
                Text("Not enough readings yet").font(.system(size: 12)).foregroundColor(p.dim)
            } else if details.busiest.isEmpty {
                Text("No busy hours yet this week.").font(.system(size: 12)).foregroundColor(p.dim)
            } else {
                caption("Busiest hours", "used that hour", p)
                ForEach(Array(details.busiest.enumerated()), id: \.offset) { _, hour in
                    HStack {
                        Text(hour.range).foregroundColor(p.fg)
                        Spacer(minLength: 8)
                        Text(hour.used).fontWeight(.semibold).foregroundColor(p.fg)
                    }
                    .font(.system(size: 12)).monospacedDigit()
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(hour.range), \(hour.used) used")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.vertical, 11)
    }

    private func caption(_ left: String, _ right: String, _ p: WaterPalette) -> some View {
        HStack {
            Text(left.uppercased()).font(.system(size: 10.5, weight: .semibold)).tracking(0.6)
            Spacer(minLength: 8)
            Text(right).font(.system(size: 10.5))
        }
        .foregroundColor(p.dim)
        .accessibilityHidden(true)
    }

    /// A 1 pt line: white at 9% on the dark face, navy at 8% on the light one.
    private func divider(_ p: WaterPalette) -> some View {
        Rectangle().fill(scheme == .dark ? Color.white.opacity(0.09) : Color(.sRGB, red: 15 / 255, green: 23 / 255, blue: 42 / 255, opacity: 0.08))
            .frame(height: 1)
    }
}

/// The blues the details card's chart and pace bar share: the water's.
enum DetailsInk {
    static let blue = Color(.sRGB, red: 0x4A / 255, green: 0x9B / 255, blue: 0xF0 / 255)
    static let top = Color(.sRGB, red: 0x5A / 255, green: 0xA8 / 255, blue: 0xF5 / 255)
    static let bottom = Color(.sRGB, red: 0x2A / 255, green: 0x5F / 255, blue: 0xD8 / 255)
}
