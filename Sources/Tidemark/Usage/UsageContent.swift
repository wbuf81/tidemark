import AppKit
import SwiftUI
import TidemarkCore

/// What the Usage pane draws, without its scroll view (the window scrolls it; renders draw it as is): the band of sky with the
/// headline, a water card per plan and Claude Code's card, then, on the window's own colour, the chosen plan's tide, pace and
/// busiest hours.
struct UsageContent: View {
    @ObservedObject var model: AppModel
    /// Watched too, so the model-limits toggle redraws the pane.
    @ObservedObject private var settings: Settings
    var actions: AppActions
    @ObservedObject var chosen: UsageSelection

    init(model: AppModel, actions: AppActions, chosen: UsageSelection) {
        self.model = model
        _settings = ObservedObject(wrappedValue: model.settings)
        self.actions = actions
        self.chosen = chosen
    }

    private var summary: UsageSummary {
        // Worked out once per moment: choosing a plan or a tab redraws this page without reading the history again.
        let problems = model.orgProblems.keys.sorted().map { "\($0)=\(model.orgProblems[$0]!)" }
        let key = ["usage-summary", model.orgs.map { "\($0.id)=\($0.name)" }.joined(separator: ","), model.claudeCodeOrg ?? "-",
                   model.advice.map { "\($0.target.id)=\($0.target.name)" } ?? "-", "\(model.signedIn)", "\(model.limitsOff)", problems.joined(separator: ","),
                   "\(settings.showModelRows)", "\(settings.showSessionRows)"].joined(separator: "|")
        return model.derived(key) {
            let states = Dictionary(uniqueKeysWithValues: model.orgs.compactMap { org in model.state(for: org).map { (org.id, $0) } })
            return UsageSummary.make(UsageInput(
                orgs: model.orgs, latest: model.latest, history: model.history, states: states,
                claudeCodeOrg: model.claudeCodeOrg, adviceTarget: model.advice?.target, signedIn: model.signedIn,
                limitsOff: model.limitsOff, orgProblems: model.orgProblems, showModelLimits: settings.showModelRows,
                showSessionLimits: settings.showSessionRows, thresholds: settings.thresholds, now: model.now,
                formatting: model.formatting))
        }
    }

    /// The plan the panels show: the one chosen, else the most urgent (out, then the first to run out).
    static func shownOrg(_ model: AppModel, chosen: String?) -> Org? {
        if let chosen, let org = model.orgs.first(where: { $0.id == chosen }) { return org }
        for state in [PlanState.out, .runsOutEarly] {
            if let org = model.orgs.first(where: { model.state(for: $0) == state }) { return org }
        }
        return model.orgs.first
    }

    @Environment(\.skyPalette) private var palette

    var body: some View {
        let _ = ViewCount.hit("UsageContent")
        let s = summary
        VStack(alignment: .leading, spacing: 0) {
            SkyBandHeader(name: "usage") { band(s) }
            if s.mode == .ready { below(s) }
        }
        .font(Theme.font(12))
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    // MARK: The band

    @ViewBuilder private func band(_ s: UsageSummary) -> some View {
        switch s.mode {
        case .limitsOff:
            VStack(alignment: .leading, spacing: 16) {
                UsageTitleRow(title: "Usage", detail: nil, readAge: nil, refresh: nil)
                UsageMessage(title: UsageCopy.limitsOff.title, detail: UsageCopy.limitsOff.detail,
                             button: UsageCopy.limitsOff.button, action: actions.turnOnPlanLimits)
            }
        case .signedOut:
            VStack(alignment: .leading, spacing: 16) {
                UsageTitleRow(title: "Usage", detail: nil, readAge: nil, refresh: nil)
                UsageMessage(title: UsageCopy.signedOut.title, detail: UsageCopy.signedOut.detail,
                             button: UsageCopy.signedOut.button, action: actions.signIn)
            }
        case .ready:
            VStack(alignment: .leading, spacing: 0) {
                UsageTitleRow(title: headline?.title ?? "Usage", detail: headline?.detail, readAge: model.readAge(now: model.now),
                              refresh: actions.refresh)
                banners.padding(.top, 10)
                UsageSlots(model: model, summary: s, chosen: chosen).padding(.top, 16)
            }
        }
    }

    /// The most urgent plan's answer, from Core.
    private var headline: UsageHeadline? {
        let plans = model.orgs.compactMap { org -> UsageHeadline.Plan? in
            guard let raw = model.latest[org.id], let state = model.state(for: org) else { return nil }
            return UsageHeadline.Plan(name: org.name, reading: raw.adjusted(to: model.now), forecast: model.forecast(for: org), state: state)
        }
        return UsageHeadline.make(plans, now: model.now, formatting: model.formatting, thresholds: model.settings.thresholds)
    }

    // MARK: Banners

    /// A refresh problem (with Copy details when claude.ai changed how it answers), and the plan Claude Code is on when it isn't
    /// shown here.
    @ViewBuilder private var banners: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let problem = model.problem {
                UsageBanner(showsShape: true, text: problem, button: details.map { _ in "Copy details" }) {
                    if let details {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(details, forType: .string)
                    }
                }
            }
            if model.advice == nil, !model.statusLine.isEmpty, hiddenCodePlan {
                UsageBanner(neutral: true, text: model.statusLine, button: nil) {}
            }
        }
    }

    /// What claude.ai answered when Tidemark couldn't read it, for the Copy details button.
    private var details: String? {
        let problems = [model.refreshProblem].compactMap { $0 } + model.orgProblems.values
        for case .changedShape(let text) in problems { return text }
        return nil
    }

    private var hiddenCodePlan: Bool {
        guard let id = model.claudeCodeOrg else { return false }
        return !model.orgs.contains { $0.id == id }
    }

    // MARK: Below the band

    private func below(_ s: UsageSummary) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let org = Self.shownOrg(model, chosen: chosen.org) {
                UsageDetail(model: model, org: org, summary: s, chosen: chosen)
            }
            modelToggle(s).padding(.top, 16)
        }
        .padding(EdgeInsets(top: 14, leading: 24, bottom: 24, trailing: 24))
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func modelToggle(_ s: UsageSummary) -> some View {
        if !s.modelNames.isEmpty {
            Button { settings.showModelRows.toggle() } label: {
                HStack(spacing: 10) {
                    UsageSwitch(on: settings.showModelRows)
                    Text(s.modelToggle).font(Theme.font(14)).foregroundStyle(palette.fg)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(s.modelToggle)
            .accessibilityValue(settings.showModelRows ? "on" : "off")
            .accessibilityAddTraits(.isToggle)
        }
    }
}

// MARK: Title row

/// The headline as the title (30 pt bold, up to two lines), "Read just now" and Refresh at the right, and the line under it
/// with the plan that covers in bold. Under 560 pt the buttons drop below the title.
struct UsageTitleRow: View {
    let title: String
    let detail: String?
    let readAge: String?
    let refresh: (() -> Void)?
    @Environment(\.skyPalette) private var palette

    private var heading: some View {
        Text(title)
            .font(.system(size: 30, weight: .bold)).tracking(-0.3)
            .foregroundStyle(palette.fg)
            .lineLimit(2).fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: 460, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }

    private var buttons: some View {
        HStack(spacing: 10) {
            if let readAge { Text(readAge).font(Theme.font(13)).foregroundStyle(palette.dim) }
            if let refresh { Button("Refresh", action: refresh).buttonStyle(.sky) }
        }
        .fixedSize()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 12) {
                    heading
                    Spacer(minLength: 12)
                    buttons.padding(.top, 8)
                }
                VStack(alignment: .leading, spacing: 10) { heading; buttons }
            }
            if let detail, !detail.isEmpty { subline(detail) }
        }
    }

    /// "Empty Sat 2 PM, if the pace holds. Personal covers until …": a sentence that says who covers has its subject in bold.
    private func subline(_ text: String) -> some View {
        var runs: [TextRun] = []
        let sentences = text.components(separatedBy: ". ")
        for (i, sentence) in sentences.enumerated() {
            let full = i == sentences.count - 1 ? sentence : sentence + ". "
            if let range = full.range(of: " covers") ?? full.range(of: " cover ") {
                let head = String(full[..<range.upperBound]), rest = String(full[range.upperBound...])
                runs += [TextRun(head.trimmingCharacters(in: .whitespaces), bold: true), TextRun(rest)]
            } else {
                runs.append(TextRun(full))
            }
        }
        return usageText(runs, bold: palette.fg, plain: palette.dim)
            .font(Theme.font(15)).lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: 560, alignment: .leading)
    }
}

// MARK: Slots

/// A water card per plan (the chosen one outlined) and Claude Code's card.
private struct UsageSlots: View {
    @ObservedObject var model: AppModel
    let summary: UsageSummary
    @ObservedObject var chosen: UsageSelection
    @StateObject private var gate = MotionGate()
    @Environment(\.renderStyle) private var renderStyle

    var body: some View {
        let _ = ViewCount.hit("UsageSlots")
        let shown = UsageContent.shownOrg(model, chosen: chosen.org)?.id
        let code = model.orgs.first { $0.id == model.claudeCodeOrg }
        UsageSlotsLayout {
            ForEach(model.orgs) { org in
                if let plan = summary.plans.first(where: { $0.id == org.id }) {
                    UsageSlot(model: model, org: org, plan: plan, selected: org.id == shown,
                              windowRuns: gate.runs || renderStyle != .live) {
                        if chosen.org != org.id { chosen.org = org.id; chosen.kind = .week; chosen.lastWeek = false }
                    }
                }
            }
            if let code { UsageCodeCard(model: model, org: code).usageCodeCard() }
        }
        .background { if renderStyle == .live { MotionGateReader(gate: gate) } }
    }
}

// MARK: Messages

/// A glass card in the band with a message and its button: plan limits off, or signed out.
struct UsageMessage: View {
    let title: String
    let detail: String
    let button: String
    let action: () -> Void
    @Environment(\.skyPalette) private var palette

    var body: some View {
        SkyCard {
            Text(title).font(Theme.font(17, .semibold)).foregroundStyle(palette.fg)
            Text(detail).font(Theme.font(14)).foregroundStyle(palette.dim).lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true).padding(.top, 4)
            Button(button, action: action).buttonStyle(.skyPrimary).padding(.top, 12)
        }
        .frame(maxWidth: 560, alignment: .leading)
        .accessibilityElement(children: .contain)
    }
}

/// One band of glass with an edge: the same look for every problem and note on the page.
struct UsageBanner: View {
    /// A plain note, not a problem: the edge is grey, not red.
    var neutral = false
    /// Draws the couldn't-read mark before the text.
    var showsShape = false
    let text: String
    let button: String?
    let action: () -> Void
    @Environment(\.skyPalette) private var palette

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        HStack(spacing: 10) {
            if showsShape { StateShape(nil, size: 10) }
            Text(text).foregroundStyle(palette.fg).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if let button { Button(button, action: action).buttonStyle(.sky) }
        }
        .font(Theme.font(13.5))
        .padding(.vertical, 8).padding(.horizontal, 14)
        .background(shape.fill(palette.glass))
        .overlay(alignment: .leading) { Rectangle().fill(neutral ? palette.faint : UsageInk.fullRed).frame(width: 3) }
        .clipShape(shape)
        .overlay(shape.strokeBorder(palette.glassLine, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}
