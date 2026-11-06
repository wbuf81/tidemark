import SwiftUI
import TidemarkCore

/// Month under the sky: the month's total and four facts on the band, its tide across the band's foot, and below it every
/// day as a card with a pool of water. Clicking a day opens that week.
struct MonthPane: View {
    @StateObject private var model: MonthPaneModel
    private let onOpenWeek: (Date) -> Void

    init(store: CalendarStoring, settings: Settings, now: @escaping () -> Date, onOpenWeek: @escaping (Date) -> Void) {
        _model = StateObject(wrappedValue: MonthPaneModel(store: store, settings: settings, now: now))
        self.onOpenWeek = onOpenWeek
    }

    /// For renders: a pane on a model that already exists.
    init(model: MonthPaneModel, onOpenWeek: @escaping (Date) -> Void) {
        _model = StateObject(wrappedValue: model)
        self.onOpenWeek = onOpenWeek
    }

    var body: some View {
        MonthView(model: model, onOpenWeek: onOpenWeek)
            .onAppear { model.reloadIfNeeded() }
    }
}

private struct MonthView: View {
    @ObservedObject var model: MonthPaneModel
    let onOpenWeek: (Date) -> Void
    @Environment(\.skyPalette) private var palette
    private let cal = Calendar.current

    /// Below this pane width the four facts go two by two and the big number sits over its words.
    static let wide: CGFloat = 700

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ScrollView(.vertical) {
                VStack(spacing: 0) {
                    SkyBandHeader(name: "month") { MonthBand(model: model, width: width - 48) }
                    MonthDays(model: model, width: width - 48, onOpenWeek: onOpenWeek)
                }
                .frame(width: width, alignment: .topLeading)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: The band

private struct MonthBand: View {
    @ObservedObject var model: MonthPaneModel
    let width: CGFloat
    @Environment(\.skyPalette) private var palette
    private let cal = Calendar.current

    var body: some View {
        let facts = model.facts
        VStack(alignment: .leading, spacing: 0) {
            SkyTitleRow(title: PanesCopy.monthTitle(model.month.month, calendar: cal)) {
                Button(PanesCopy.previousMonth(model.month.month, calendar: cal)) { model.previous() }
                    .buttonStyle(.sky).accessibilityLabel("Previous month")
                Button(PanesCopy.nextMonth(model.month.month, calendar: cal)) { model.next() }
                    .buttonStyle(.sky).accessibilityLabel("Next month")
            }
            bigRow(facts).padding(.top, 8)
            if !facts.facts.isEmpty {
                cards(facts.facts).padding(.top, 14)
                MonthTide(model: model, width: width).padding(.top, 16)
            }
        }
    }

    private func bigRow(_ facts: MonthFacts) -> some View {
        let side = VStack(alignment: .leading, spacing: 2) {
            Text(facts.sideTitle(month: model.month.month, calendar: cal)).font(Theme.font(15, .bold)).foregroundStyle(palette.fg)
            Text(facts.sentence).font(Theme.font(14)).foregroundStyle(palette.dim)
        }
        .frame(maxWidth: 430, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        return Group {
            if width >= 560 {
                HStack(alignment: .center, spacing: 18) { BigHours(seconds: facts.total); side }
            } else {
                VStack(alignment: .leading, spacing: 6) { BigHours(seconds: facts.total); side }
            }
        }
    }

    private func cards(_ list: [MonthFacts.Fact]) -> some View {
        let columns = width + 48 >= MonthView.wide ? 4 : 2
        return VStack(spacing: 12) {
            ForEach(0..<((list.count + columns - 1) / columns), id: \.self) { row in
                HStack(alignment: .top, spacing: 12) {
                    ForEach(0..<columns, id: \.self) { col in
                        let i = row * columns + col
                        if i < list.count { FactCard(fact: list[i]) } else { Color.clear.frame(maxWidth: .infinity) }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// One fact on the sky: a glass card whose height follows its row's tallest.
private struct FactCard: View {
    let fact: MonthFacts.Fact
    @Environment(\.skyPalette) private var palette

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            Text(fact.eyebrow).skyEyebrow()
            Text(fact.value).font(Theme.font(16, .semibold)).foregroundStyle(palette.fg).padding(.top, 3)
            Text(fact.text).font(Theme.font(13)).foregroundStyle(palette.dim).lineSpacing(1).padding(.top, 3)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(shape.fill(palette.glass))
        .overlay(shape.strokeBorder(palette.glassLine, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

// MARK: The month's tide

/// Each day's hours as one water surface (10 hours is the top), a paler wave behind it, a crest and glint. For the month in
/// progress it stops after today with a fade and a dotted line on to the month's end.
private struct MonthTide: View {
    @ObservedObject var model: MonthPaneModel
    let width: CGFloat
    @Environment(\.skyPalette) private var palette
    private let cal = Calendar.current

    private let th: CGFloat = 128, base: CGFloat = 12, room: CGFloat = 34

    private func y(_ hours: Double) -> CGFloat {
        let fill = CGFloat(min(max(hours / 10, 0), 1))
        return (th - base - fill * (th - base - room)) / th
    }

    /// The water's top edge through the days counted, as fractions of the chart's width and height.
    private func surface(_ counted: [MonthDay], current: Bool) -> [CGPoint] {
        let n = CGFloat(max(model.month.weeks.flatMap { $0 }.filter(\.inMonth).count, 1))
        func x(_ day: CGFloat) -> CGFloat { (day - 0.5) / n * width }
        var pts: [CGPoint] = [CGPoint(x: 0, y: y((counted.first?.seconds ?? 0) / 3600))]
        for (i, d) in counted.enumerated() { pts.append(CGPoint(x: x(CGFloat(i + 1)) / width, y: y(d.seconds / 3600))) }
        if current {
            pts.append(CGPoint(x: x(CGFloat(counted.count)) / width, y: y(1.2)))
        } else {
            pts.append(CGPoint(x: 1, y: pts[pts.count - 1].y))
        }
        return pts
    }

    var body: some View {
        let days = model.month.weeks.flatMap { $0 }.filter(\.inMonth)
        let n = CGFloat(max(days.count, 1))
        let today = cal.startOfDay(for: model.now())
        let counted = days.filter { model.facts.when == .past || cal.startOfDay(for: $0.date) <= today }
        let current = model.facts.when == .current
        func x(_ day: CGFloat) -> CGFloat { (day - 0.5) / n * width }
        let pts = surface(counted, current: current)
        let xend = x(CGFloat(counted.count)) / width
        let back = pts.enumerated().map { i, p in CGPoint(x: p.x, y: min(p.y + (6 + 4 * CGFloat(sin(Double(i) * 1.3))) / th, 1)) }
        let fadeFrom = max((xend * width - 40) / width, 0)

        return ZStack(alignment: .topLeading) {
            Group {
                if current { Path { p in
                    p.move(to: CGPoint(x: xend * width - 10, y: th - 4)); p.addLine(to: CGPoint(x: width, y: th - 4))
                }.stroke(palette.faint, style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [2, 5])) }
            }
            ZStack {
                SmoothWaterShape(points: back).fill(palette.water.top.opacity(0.45))
                WaterFilled(shape: SmoothWaterShape(points: pts), top: (pts.map(\.y).min() ?? 0))
                TideCrest(shape: SmoothWaterShape(points: pts, closed: false), glint: true)
            }
            .frame(width: width, height: th)
            .tideRise(on: model.shown)
            .mask {
                if current {
                    LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: fadeFrom),
                                           .init(color: .clear, location: min(xend, 1))], startPoint: .leading, endPoint: .trailing)
                } else { Color.black }
            }
            labels(counted: counted, x: x, n: n, current: current)
        }
        .frame(width: width, height: th, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(voiceOver(counted))
    }

    private func labels(counted: [MonthDay], x: (CGFloat) -> CGFloat, n: CGFloat, current: Bool) -> some View {
        let hi = model.facts.highTideDay.flatMap { d in counted.firstIndex { $0.date == d } }
        let hx = hi.map { x(CGFloat($0 + 1)) } ?? 0, hy = hi.map { y(counted[$0].seconds / 3600) * th } ?? 0
        let pillWidth = Double(hi.map { 12 + 7.4 * Double(("High tide · " + HoursText.short(counted[$0].seconds)).count) } ?? 0)
        let pillLeft = hx > 190
        var avoid: [TideNotePlacement.Rect] = []
        if hi != nil {
            let pillX = pillLeft ? Double(hx) - 10 - pillWidth : Double(hx) + 10
            avoid = [TideNotePlacement.Rect(x: pillX, y: Double(hy) - 13, width: pillWidth, height: 26),
                     TideNotePlacement.Rect(x: Double(hx) - 6, y: Double(hy) - 6, width: 12, height: 12)]
        }
        let slackBox = slackBox(counted, current: current, avoid: avoid)
        return ZStack(alignment: .topLeading) {
            if let hi {
                let text = "High tide · " + HoursText.short(counted[hi].seconds)
                Circle().fill(palette.button).overlay(Circle().stroke(Color.white, lineWidth: 2)).frame(width: 9, height: 9)
                    .position(x: hx, y: hy)
                if pillLeft {
                    HStack(spacing: 0) { Spacer(minLength: 0); SkyPill(text: text, style: .high) }
                        .frame(width: hx - 10).offset(y: hy - 13)
                } else {
                    SkyPill(text: text, style: .high).offset(x: hx + 10, y: hy - 13)
                }
            }
            if let box = slackBox {
                Text("slack water").font(Theme.font(12.5, .semibold).italic()).foregroundStyle(palette.dim)
                    .fixedSize().position(x: box.x + box.width / 2, y: box.y + box.height / 2)
            }
            if current {
                let from = x(CGFloat(counted.count)) + 8
                Text("the rest of \(monthName)")
                    .font(Theme.font(12.5, .medium).italic()).foregroundStyle(palette.faint).lineLimit(1)
                    .offset(x: from, y: th - 28 + 3)
            }
        }
        .frame(width: width, height: th, alignment: .topLeading)
    }

    /// Over the middle of the first trough (a run of days with nothing) where the whole note clears the water under it and
    /// the high-tide label; no note when none does.
    private func slackBox(_ counted: [MonthDay], current: Bool, avoid: [TideNotePlacement.Rect]) -> TideNotePlacement.Rect? {
        let n = CGFloat(max(model.month.weeks.flatMap { $0 }.filter(\.inMonth).count, 1))
        let today = cal.startOfDay(for: model.now())
        func rested(_ d: MonthDay) -> Bool { d.seconds < 60 && (cal.startOfDay(for: d.date) < today || model.facts.when == .past) }
        var centers: [Double] = []
        var i = 0
        while i < counted.count {
            guard rested(counted[i]) else { i += 1; continue }
            var j = i
            while j + 1 < counted.count, rested(counted[j + 1]) { j += 1 }
            centers.append(Double((CGFloat(i + j) / 2 + 0.5) / n * width))
            i = j + 1
        }
        let surface = self.surface(counted, current: current).map { (x: Double($0.x * width), y: Double($0.y * th)) }
        return TideNotePlacement.place(surface: surface, candidates: centers, size: (width: 82, height: 17),
                                       chartWidth: Double(width), avoid: avoid)
    }

    private var monthName: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = cal
        f.dateFormat = "LLLL"
        return f.string(from: model.month.month)
    }

    private func voiceOver(_ counted: [MonthDay]) -> String {
        "The month's tide, day by day. " + model.facts.sentence
    }
}

// MARK: The days

private struct MonthDays: View {
    @ObservedObject var model: MonthPaneModel
    let width: CGFloat
    let onOpenWeek: (Date) -> Void
    @Environment(\.skyPalette) private var palette
    private let cal = Calendar.current
    private let gap: CGFloat = 8

    var body: some View {
        let weeks = model.month.weeks
        let headers = PanesCopy.weekdayHeaders(weeks.first ?? [], calendar: cal)
        let today = cal.startOfDay(for: model.now())
        let cell = max((width - gap * 6) / 7, 40)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: gap) {
                ForEach(Array(headers.enumerated()), id: \.offset) { _, name in
                    Text(name).font(Theme.font(12, .bold)).tracking(0.6).textCase(.uppercase).foregroundStyle(palette.faint)
                        .padding(.horizontal, 4).frame(width: cell, alignment: .leading).accessibilityHidden(true)
                }
            }
            .padding(.bottom, 2)
            VStack(spacing: gap) {
                ForEach(Array(weeks.enumerated()), id: \.offset) { _, week in
                    HStack(spacing: gap) {
                        ForEach(Array(week.enumerated()), id: \.offset) { _, day in
                            DayCard(day: day, calendar: cal, today: today, past: model.facts.when == .past,
                                    high: day.inMonth && model.facts.highTideDay == day.date, riseKey: model.shown, compact: cell < 100) { onOpenWeek(day.date) }
                                .frame(width: cell, height: 116)
                        }
                    }
                }
            }
            Text("The water in each day is its hours: a full day is about 10 hours. Click a day to open its week.")
                .font(Theme.font(13)).foregroundStyle(palette.faint).padding(.top, 12)
        }
        .padding(EdgeInsets(top: 14, leading: 24, bottom: 24, trailing: 24))
        .frame(width: width + 48, alignment: .topLeading)
    }
}

private struct DayCard: View {
    let day: MonthDay
    let calendar: Calendar
    let today: Date
    let past: Bool
    let high: Bool
    let riseKey: Date
    let compact: Bool
    let open: () -> Void
    @Environment(\.skyPalette) private var palette

    private var number: Int { calendar.component(.day, from: day.date) }
    private var future: Bool { !past && calendar.startOfDay(for: day.date) > today }
    private var weekend: Bool { calendar.isDateInWeekend(day.date) }

    var body: some View {
        if !day.inMonth {
            Text("\(number)").font(Theme.font(15, .bold)).foregroundStyle(palette.faint).opacity(0.6)
                .padding(.horizontal, 10).padding(.top, 9)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .accessibilityHidden(true)
        } else {
            Button(action: open) { card }
                .buttonStyle(.plain)
                .accessibilityLabel(PanesCopy.dayVoiceOver(day, calendar: calendar))
        }
    }

    private var card: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let rest = weekend && !future && day.seconds < 60 && !day.isToday
        return ZStack(alignment: .bottom) {
            shape.fill(future ? Color.clear : palette.card.opacity(rest ? 0.55 : 1))
            if !future { pool }
            VStack(alignment: .leading, spacing: 0) {
                let numberText = Text("\(number)").font(Theme.font(16, .bold)).foregroundStyle(future ? palette.faint : palette.fg)
                    .lineLimit(1).fixedSize()
                // In a narrow pane the hours go under the number: beside it they would push it off the card.
                if compact {
                    numberText
                    HStack(spacing: 0) { hours(rest: rest); Spacer(minLength: 0) }.padding(.top, 1).padding(.bottom, 3)
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        numberText
                        Spacer(minLength: 0)
                        hours(rest: rest)
                    }
                    .padding(.bottom, 5)
                }
                if !future {
                    ForEach(Array(day.top.prefix(2).enumerated()), id: \.offset) { _, item in
                        HStack(spacing: 5) {
                            RoundedRectangle(cornerRadius: 2).fill(Palette.c[min(max(item.colorIndex, 0), Palette.c.count - 1)]).frame(width: 3)
                            Text(item.title).font(Theme.font(12.5)).foregroundStyle(palette.fg).lineLimit(1).truncationMode(.tail)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 2)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10).padding(.top, 9)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .clipShape(shape)
        .overlay {
            if day.isToday {
                shape.strokeBorder(palette.now, lineWidth: 2)
            } else {
                shape.strokeBorder(palette.cardLine, style: StrokeStyle(lineWidth: 1, dash: future ? [4, 4] : []))
            }
        }
        .contentShape(shape)
    }

    @ViewBuilder private func hours(rest: Bool) -> some View {
        if day.seconds >= 60 {
            let text = Text(HoursText.short(day.seconds)).font(Theme.font(12.5, .semibold)).monospacedDigit().lineLimit(1).fixedSize()
            if high {
                text.foregroundStyle(palette.buttonInk).padding(.horizontal, 7).padding(.vertical, 2)
                    .background(Capsule().fill(palette.button))
            } else {
                text.foregroundStyle(palette.dim)
            }
        } else if rest {
            Text("rest").font(Theme.font(12.5, .medium)).foregroundStyle(palette.faint)
        }
    }

    /// The pool at the foot: 5 pt of water, and up to 31 pt more as the day nears 10 hours.
    private var pool: some View {
        let depth = 5 + 26 * CGFloat(min(day.seconds / 36000, 1))
        let level = 40 - depth
        return ZStack {
            WaterFilled(shape: TankWave(level: level, closed: true), top: max(level - 5, 0) / 40)
            if day.isToday { Bubbles(count: 4, seed: number, surface: level) }
        }
        .frame(height: 40)
        .tideRise(on: riseKey, delay: Double(number) * 0.025)
        .accessibilityHidden(true)
    }
}
