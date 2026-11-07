import SwiftUI
import TidemarkCore

/// Names & tags: rename sessions, tag them, move sessions between projects, hide a project's titles.
/// Every edit is one undo step, on the window's undo manager (Edit → Undo).
struct NamesPane: View {
    @ObservedObject private var model: NamesPaneModel

    /// The model belongs to the window, so it, and its undo steps, outlast the pane.
    init(model: NamesPaneModel) {
        self.model = model
    }

    var body: some View {
        NamesView(model: model)
            .onAppear { model.reloadIfNeeded() }
    }
}

private struct NamesView: View {
    @ObservedObject var model: NamesPaneModel
    @Environment(\.skyPalette) private var palette

    var body: some View {
        let _ = ViewCount.hit("NamesView")
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SkyBandHeader(name: "names") { band }
                below
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: The band

    private var band: some View {
        VStack(alignment: .leading, spacing: 0) {
            SkyTitleRow(title: "Names & tags") {
                SkySegmented(options: [(NameKind.sessions, "Sessions"), (NameKind.projects, "Projects"), (NameKind.folders, "Cowork folders")],
                             selection: Binding(get: { model.kind }, set: { model.kind = $0 }))
            }
            bigRow.padding(.top, 8)
            ExplainerCards(kind: model.kind, rows: model.rows).padding(.top, 16)
        }
    }

    private var bigRow: some View {
        HStack(alignment: .center, spacing: 18) {
            Text("\(model.rows.count)")
                .font(.system(size: 56, weight: .ultraLight).monospacedDigit()).tracking(-1.7)
                .foregroundStyle(palette.fg)
                .fixedSize()
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(NamesCopy.countLabel(model.kind, count: model.rows.count)).font(Theme.font(15, .semibold)).foregroundStyle(palette.fg)
                Text(NamesCopy.sentence(model.kind)).font(Theme.font(14)).foregroundStyle(palette.dim)
                    .lineSpacing(2).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: 470, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(model.rows.count) \(NamesCopy.countLabel(model.kind, count: model.rows.count)). \(NamesCopy.sentence(model.kind))")
            Spacer(minLength: 0)
        }
        .padding(.trailing, 50)   // the sun or moon sits at the band's right
    }

    // MARK: Below the band

    /// Most hours first, as the mockup draws them (a stable sort: ties keep the model's order).
    private var rows: [NameRow] {
        model.rows.enumerated().sorted { a, b in
            a.element.seconds != b.element.seconds ? a.element.seconds > b.element.seconds : a.offset < b.offset
        }.map(\.element)
    }

    private var below: some View {
        let longest = model.rows.map(\.seconds).max() ?? 0
        return SkyCard(below: true) {
            if model.kind == .sessions { ruleBar.padding(.bottom, 10) }
            if let message = model.ruleError {
                Text(message).font(Theme.font(12.5)).foregroundStyle(Palette.redInk).padding(.bottom, 8)
            }
            NamesHeads(kind: model.kind)
            // One choice of layout for every row (they all need the same width), and only the rows on screen are built.
            ViewThatFits(in: .horizontal) {
                rowList(wide: true, longest: longest).frame(minWidth: NamesColumns.minimum)
                rowList(wide: false, longest: longest)
            }
            VStack(alignment: .leading, spacing: 6) {
                if let message = model.errors["names"] {
                    Text(message).font(Theme.font(12.5)).foregroundStyle(Palette.redInk)
                }
                Text(NamesCopy.footer).font(Theme.font(13)).foregroundStyle(palette.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 12)
        }
        .padding(EdgeInsets(top: 18, leading: 24, bottom: 24, trailing: 24))
    }

    private func rowList(wide: Bool, longest: TimeInterval) -> some View {
        let book = model.book, known = model.knownProjects, ranks = model.projectRanks
        return LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(rows) { row in
                NameRowView(model: model, row: row, longest: longest, wide: wide, known: known,
                            subline: PanesCopy.subline(row, book: book),
                            colour: Palette.c[NamesCopy.colourIndex(row, ranks: ranks)])
                    .equatable()
                if let message = model.errors[row.id] {
                    Text(message).font(Theme.font(12.5)).foregroundStyle(Palette.redInk)
                        .padding(.bottom, 8).accessibilityLabel(message)
                }
                Rectangle().fill(palette.line).frame(height: 1)
            }
        }
    }

    @ViewBuilder private var ruleBar: some View {
        if model.addingRule {
            HStack(spacing: 8) {
                Text("Titles starting with").font(Theme.font(13)).foregroundStyle(palette.dim)
                CommitField(text: model.rulePrefix, placeholder: "Email Brief Daily", label: "Start of the titles",
                            startFocused: true, onChange: { model.rulePrefix = $0 }) { model.rulePrefix = $0 }
                    .frame(maxWidth: 260)
                Button("Add rule") {
                    model.addRule(prefix: model.rulePrefix)
                    model.rulePrefix = ""
                    model.addingRule = false
                }
                .buttonStyle(.skyPrimary)
                Button("Cancel") { model.rulePrefix = ""; model.addingRule = false }.buttonStyle(.sky)
                Spacer(minLength: 0)
            }
        } else {
            HStack {
                Button("+ Rule") { model.addingRule = true }.buttonStyle(.sky).accessibilityLabel("Add a starts-with rule")
                Spacer()
            }
        }
    }
}

// MARK: - The three cards

/// Rename, Tag and Hide titles (`.w24ex`): one example each, from the user's own data when there is one.
private struct ExplainerCards: View {
    let kind: NameKind
    let rows: [NameRow]

    var body: some View {
        let rename = NamesCopy.renameExample(rows)
        let tags = NamesCopy.tagExamples(rows)
        let hidden = NamesCopy.hiddenExample(rows)
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 12) {
                cards(rename, tags, hidden, flexible: true)
            }
            .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 12) { cards(rename, tags, hidden, flexible: false) }
        }
    }

    @ViewBuilder private func cards(_ rename: NamesCopy.Rename, _ tags: [String], _ hidden: NamesCopy.Hidden, flexible: Bool) -> some View {
        ExplainerCard(title: "Rename", text: NamesCopy.renameBody(kind), flexible: flexible) {
            RenameExample(rename: rename)
        }
        ExplainerCard(title: "Tag", text: NamesCopy.tagBody(kind), flexible: flexible) {
            FlowRow(spacing: 6) { ForEach(tags, id: \.self) { TagChip(text: $0) } }
        }
        ExplainerCard(title: "Hide titles", text: NamesCopy.hideBody(kind), flexible: flexible) {
            HiddenExample(hidden: hidden)
        }
    }
}

private struct ExplainerCard<Example: View>: View {
    let title: String
    let text: String
    let flexible: Bool
    @ViewBuilder var example: Example
    @Environment(\.skyPalette) private var palette

    var body: some View {
        // The glass card (`SkyCard`), but it fills the row's height so the three stand level.
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            Text(title).skyEyebrow()
            example.padding(.top, 8)
            Text(text).font(Theme.font(13)).foregroundStyle(palette.dim).lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true).padding(.top, 6)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .frame(minWidth: flexible ? 209 : nil, idealWidth: flexible ? 209 : nil, maxWidth: .infinity,
               maxHeight: flexible ? .infinity : nil, alignment: .topLeading)
        .background(shape.fill(palette.glass))
        .overlay(shape.strokeBorder(palette.glassLine, lineWidth: 1))
    }
}

private struct RenameExample: View {
    let rename: NamesCopy.Rename
    @Environment(\.skyPalette) private var palette

    var body: some View {
        FlowRow(spacing: 6) {
            Text(rename.from).font(.system(size: 12, weight: .medium, design: .monospaced)).foregroundStyle(palette.dim)
                .padding(.horizontal, 6).padding(.vertical, 2)
                .background(RoundedRectangle(cornerRadius: 5).fill(palette.line))
            Image(systemName: "arrow.right").font(.system(size: 11, weight: .medium)).foregroundStyle(palette.faint)
            Text(rename.to).font(Theme.font(14, .bold)).foregroundStyle(palette.fg)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(rename.from) becomes \(rename.to)")
    }
}

private struct HiddenExample: View {
    let hidden: NamesCopy.Hidden
    @Environment(\.skyPalette) private var palette

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(hidden.name).font(Theme.font(14, .bold)).foregroundStyle(palette.fg).lineLimit(1)
            Text("titles hidden").font(Theme.font(12).italic()).foregroundStyle(palette.faint).lineLimit(1)
        }
    }
}

/// A tag (`.w24chip`): a pill tinted with the button colour, with a × when it can be removed.
private struct TagChip: View {
    let text: String
    var remove: (() -> Void)?
    @Environment(\.skyPalette) private var palette

    var body: some View {
        HStack(spacing: 4) {
            Text(text).lineLimit(1)
            if let remove {
                Button(action: remove) { Image(systemName: "xmark").font(.system(size: 8, weight: .bold)).opacity(0.6) }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Remove tag \(text)")
            }
        }
        .font(Theme.font(12.5, .semibold))
        .foregroundStyle(palette.button)
        .padding(.horizontal, 9).padding(.vertical, 2)
        .background(Capsule().fill(palette.button.opacity(0.14)))
    }
}

// MARK: - The table

/// The row's five columns (`.w24nrow`): name and tags share what the three fixed ones leave, 1.4 to 1.2.
private struct NamesColumns: Layout {
    static let project: CGFloat = 120, hide: CGFloat = 92, hours: CGFloat = 150, gap: CGFloat = 12
    static let minimum: CGFloat = 640
    /// Without the Hide titles column its width goes to the project picker.
    var showsHide = true

    private func widths(_ total: CGFloat) -> [CGFloat] {
        let project = showsHide ? Self.project : Self.project + Self.hide + Self.gap
        let columns = showsHide ? 4 : 3
        let flexible = max(total - project - (showsHide ? Self.hide : 0) - Self.hours - CGFloat(columns) * Self.gap, 0)
        let first = [flexible * 1.4 / 2.6, flexible * 1.2 / 2.6, project]
        return showsHide ? first + [Self.hide, Self.hours] : first + [Self.hours]
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let total = proposal.width ?? Self.minimum
        let w = widths(total)
        let height = zip(subviews, w).map { $0.sizeThatFits(ProposedViewSize(width: $1, height: nil)).height }.max() ?? 0
        return CGSize(width: total, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let w = widths(bounds.width)
        var x = bounds.minX
        for (subview, width) in zip(subviews, w) {
            subview.place(at: CGPoint(x: x, y: bounds.midY), anchor: .leading, proposal: ProposedViewSize(width: width, height: nil))
            x += width + Self.gap
        }
    }
}

private struct NamesHeads: View {
    let kind: NameKind
    @Environment(\.skyPalette) private var palette

    var body: some View {
        // Under the minimum width the heads go: each row says what its fields are.
        ViewThatFits(in: .horizontal) {
            NamesColumns(showsHide: kind == .projects) {
                ForEach(NamesCopy.heads(kind), id: \.self) { Text($0) }
            }
            .font(Theme.font(12, .bold)).tracking(0.5).textCase(.uppercase).foregroundStyle(palette.faint)
            .frame(minWidth: NamesColumns.minimum)
            .padding(.bottom, 10)
            .overlay(alignment: .bottom) { Rectangle().fill(palette.line).frame(height: 1) }
            Color.clear.frame(height: 0)
        }
    }
}

private struct NameRowView: View, Equatable {
    /// Not observed: the row is drawn from the values it is given, and redrawn only when they change.
    let model: NamesPaneModel
    let row: NameRow
    let longest: TimeInterval
    /// Wide enough for the five columns; otherwise the fields stack.
    let wide: Bool
    let known: [String]
    let subline: String?
    let colour: Color
    @Environment(\.skyPalette) private var palette

    static func == (a: NameRowView, b: NameRowView) -> Bool {
        a.row == b.row && a.longest == b.longest && a.wide == b.wide && a.known == b.known && a.subline == b.subline && a.colour == b.colour
    }

    var body: some View {
        let _ = ViewCount.hit("NameRow")
        if wide {
            NamesColumns(showsHide: row.kind == .projects) {
                nameColumn
                tags
                project
                if row.kind == .projects { hide }
                hours
            }
            .frame(minWidth: NamesColumns.minimum)
            .padding(.vertical, 10)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 12) {
                    nameColumn
                    hours.frame(width: 150)
                }
                tags
                HStack(spacing: 12) {
                    project.frame(width: 150)
                    if row.kind == .projects { hide }
                    Spacer(minLength: 0)
                }
            }
            .padding(.vertical, 10)
        }
    }

    private var nameColumn: some View {
        HStack(alignment: .top, spacing: 10) {
            RoundedRectangle(cornerRadius: 3).fill(colour).frame(width: 10, height: 10).padding(.top, 10)
            VStack(alignment: .leading, spacing: 3) {
                // A row nobody renamed shows its own title as the name; typing it back is no rename.
                CommitField(text: shown, placeholder: row.key, label: PanesCopy.label(.name, for: row)) {
                    model.setName($0 == row.key ? "" : $0, row: row)
                }
                .help(shown.isEmpty ? row.key : shown)
                if let line = subline {
                    Text(line).font(Theme.font(12)).foregroundStyle(palette.faint).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var shown: String { row.entry.name ?? (row.ruleKey == nil ? row.key : "") }

    private var tags: some View {
        TagsField(tags: row.entry.tags ?? [], label: PanesCopy.label(.tags, for: row)) { model.setTags($0, row: row) }
    }

    private var project: some View {
        ProjectField(row: row, known: known) { model.setProject($0, row: row) }
    }

    private var hide: some View {
        SkySwitch(isOn: row.entry.hideTitles == true, label: PanesCopy.label(.hideTitles, for: row)) { model.setHideTitles($0, row: row) }
    }

    private var hours: some View {
        HStack(spacing: 8) {
            let fraction = NamesCopy.barFraction(row.seconds, longest: longest)
            Capsule().fill(palette.line).frame(height: 10)
                .overlay(alignment: .leading) {
                    GeometryReader { geo in
                        Capsule()
                            .fill(LinearGradient(colors: [palette.water.bottom, palette.water.top], startPoint: .leading, endPoint: .trailing))
                            .frame(width: max(geo.size.width * CGFloat(fraction), fraction > 0 ? 4 : 0))
                    }
                }
                .clipShape(Capsule())
            Text(PanesCopy.hours(row.seconds)).font(Theme.font(14, .bold)).foregroundStyle(palette.fg)
                .frame(width: 44, alignment: .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(PanesCopy.hours(row.seconds)) in 26 weeks")
    }
}

/// The Hide titles switch (`.w24sw`): 32 × 19, filled when on.
private struct SkySwitch: View {
    let isOn: Bool
    let label: String
    let set: (Bool) -> Void
    @Environment(\.skyPalette) private var palette

    var body: some View {
        Button { set(!isOn) } label: {
            Capsule().fill(isOn ? palette.button : palette.line).frame(width: 32, height: 19)
                .overlay(alignment: isOn ? .trailing : .leading) {
                    Circle().fill(isOn && palette.isDark ? palette.buttonInk : Color.white).frame(width: 15, height: 15)
                        .shadow(color: .black.opacity(0.3), radius: 1, y: 1).padding(2)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? "on" : "off")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Fields

/// The mockup's `.w24field`: a bordered text field that commits on Return or when it loses focus.
struct CommitField: View {
    let text: String
    let placeholder: String
    let label: String
    var startFocused = false
    /// Without its own border and fill, for a field drawn inside another (the project picker).
    var bare = false
    var weight = Font.Weight.semibold
    /// Called on every keystroke, for fields whose text is read before they commit.
    var onChange: ((String) -> Void)?
    let commit: (String) -> Void
    @StateObject private var box: PaneBox<String>
    @FocusState private var focused: Bool
    @Environment(\.skyPalette) private var palette

    init(text: String, placeholder: String, label: String, startFocused: Bool = false, bare: Bool = false,
         weight: Font.Weight = .semibold, onChange: ((String) -> Void)? = nil, commit: @escaping (String) -> Void) {
        self.text = text
        self.placeholder = placeholder
        self.label = label
        self.startFocused = startFocused
        self.bare = bare
        self.weight = weight
        self.onChange = onChange
        self.commit = commit
        _box = StateObject(wrappedValue: PaneBox(text))
    }

    private var draft: Binding<String> {
        Binding(get: { box.value }, set: { box.value = $0; onChange?($0) })
    }

    var body: some View {
        let field = TextField("", text: draft, prompt: Text(placeholder).foregroundColor(bare ? palette.dim : palette.faint))
            .textFieldStyle(.plain)
            .font(Theme.font(14, weight))
            .foregroundStyle(bare ? palette.dim : palette.fg)
            .lineLimit(1)
            .focused($focused)
            .accessibilityLabel(label)
            .onSubmit(save)
            .onChange(of: focused) { _, now in if !now { save() } }
            .onChange(of: text) { _, new in if !focused { box.value = new } }
            .onAppear { if startFocused { focused = true } }
        if bare {
            field
        } else {
            field
                .padding(.horizontal, 9).padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 8).fill(palette.surface))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(focused ? palette.button : palette.cardLine, lineWidth: focused ? 1.5 : 1))
        }
    }

    private func save() {
        guard box.value != text else { return }
        commit(box.value)
    }
}

/// Tag chips with a dashed "+ tag" chip after them.
private struct TagsField: View {
    let tags: [String]
    let label: String
    let commit: ([String]) -> Void
    @StateObject private var box = PaneBox("")
    @Environment(\.skyPalette) private var palette

    var body: some View {
        FlowRow(spacing: 5) {
            ForEach(tags, id: \.self) { tag in
                TagChip(text: tag) { commit(tags.filter { $0 != tag }) }
            }
            TextField("", text: $box.value, prompt: Text("+ tag").foregroundColor(palette.faint))
                .textFieldStyle(.plain)
                .font(Theme.font(12.5))
                .foregroundStyle(palette.fg)
                .frame(width: 58)
                .padding(.horizontal, 9).padding(.vertical, 2)
                .overlay(Capsule().strokeBorder(palette.glassLine, style: StrokeStyle(lineWidth: 1, dash: [3, 2])))
                .accessibilityLabel(label)
                .onSubmit {
                    let added = PanesCopy.parseTags(box.value)
                    box.value = ""
                    guard !added.isEmpty else { return }
                    commit(tags + added.filter { !tags.contains($0) })
                }
        }
    }
}

/// The project field (`.w24field.pick`): type a name or pick one the calendar already knows.
private struct ProjectField: View {
    let row: NameRow
    let known: [String]
    let commit: (String) -> Void
    @Environment(\.skyPalette) private var palette

    var body: some View {
        HStack(spacing: 4) {
            CommitField(text: row.entry.project ?? "", placeholder: row.kind == .projects ? "itself" : row.currentProject,
                        label: PanesCopy.label(.project, for: row), bare: true, weight: .medium, commit: commit)
            Menu {
                ForEach(known.filter { $0 != row.key }, id: \.self) { name in
                    Button(name) { commit(name) }
                }
                if row.entry.project != nil {
                    Divider()
                    Button(row.kind == .projects ? "Itself" : "Back to \(row.currentProject)") { commit("") }
                }
            } label: {
                Image(systemName: "chevron.down").font(.system(size: 9, weight: .semibold)).foregroundStyle(palette.faint)
            }
            .menuStyle(.borderlessButton).menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel("Known projects for \(PanesCopy.displayTitle(row))")
        }
        .padding(.horizontal, 9).padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 8).fill(palette.surface))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(palette.cardLine, lineWidth: 1))
        .help(row.entry.project ?? (row.kind == .projects ? "itself" : row.currentProject))
    }
}

/// Lays children out left to right and wraps them.
private struct FlowRow: Layout {
    var spacing: CGFloat = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal.width ?? .infinity, subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(bounds.width, subviews)
        for (subview, origin) in zip(subviews, result.origins) {
            subview.place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y), proposal: .unspecified)
        }
    }

    private func arrange(_ width: CGFloat, _ subviews: Subviews) -> (size: CGSize, origins: [CGPoint]) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            maxX = max(maxX, x - spacing)
        }
        return (CGSize(width: maxX, height: y + rowHeight), origins)
    }
}
