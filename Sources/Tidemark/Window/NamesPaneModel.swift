import AppKit
import Combine
import SwiftUI
import TidemarkCore

/// Names & tags: the rows, the name book and every edit with its undo step.
@MainActor
final class NamesPaneModel: ObservableObject {
    let store: CalendarStoring
    let now: () -> Date
    /// Where every edit is registered for Undo; owned by the window's view model, not by this pane.
    let undo: NameUndo

    @Published var kind = NameKind.sessions { didSet { if oldValue != kind { reloadIfNeeded() } } }
    @Published private(set) var rows: [NameRow] = []
    @Published private(set) var book: NameBook
    /// Every project the calendar knows, for the project field's menu. Worked out once per load.
    @Published private(set) var knownProjects: [String] = []
    /// Project → colour number by hours in the last 26 weeks, the same on every tab.
    @Published private(set) var projectRanks: [String: Int] = [:]
    /// Row id → "Couldn’t save: <reason>".
    @Published private(set) var errors: [String: String] = [:]
    /// Why the last "+ Rule" couldn’t be saved, shown under the rule bar.
    @Published private(set) var ruleError: String?
    /// The "+ Rule" field: open, and what has been typed.
    @Published var addingRule = false
    @Published var rulePrefix = ""
    private var sinks: [AnyCancellable] = []

    init(store: CalendarStoring, now: @escaping () -> Date, undo: NameUndo? = nil) {
        self.store = store
        self.now = now
        self.undo = undo ?? NameUndo(store: store)
        book = store.names
        let projectRows = store.nameRows(.projects, now: now())
        rows = store.nameRows(.sessions, now: now())
        knownProjects = computeKnownProjects(projectRows)
        projectRanks = NamesCopy.projectRanks(projectRows)
        _ = gate.needsLoad(key())
        sinks = [
            self.undo.restored.sink { [weak self] in self?.errors = [:]; self?.reload() },
            self.undo.failed.sink { [weak self] in self?.errors["names"] = $0 },
        ]
    }

    private var gate = LoadGate()

    private func key() -> String { "\(store.revision)|\(LoadGate.day(now()))|\(kind.rawValue)" }

    func reload() {
        load()
        _ = gate.needsLoad(key())
    }

    /// Loads only when the store's data, the day or the tab is not what the last load used.
    func reloadIfNeeded() { if gate.needsLoad(key()) { load() } }

    private func load() {
        let at = now()
        book = store.names
        // The project rows are read once: they are the Projects tab, the colour ranks and the project field's menu.
        let projectRows = store.nameRows(.projects, now: at)
        rows = kind == .projects ? projectRows : store.nameRows(kind, now: at)
        knownProjects = computeKnownProjects(projectRows)
        projectRanks = NamesCopy.projectRanks(projectRows)
    }

    private func computeKnownProjects(_ projectRows: [NameRow]) -> [String] {
        var names = Set(book.projects.keys)
        for entry in book.sessions.values.compactMap(\.project) { names.insert(entry) }
        for entry in book.folders.values.compactMap(\.project) { names.insert(entry) }
        for entry in book.projects.values.compactMap(\.project) { names.insert(entry) }
        for name in projectRows.map(\.key) { names.insert(name) }
        return names.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    /// One edit, one undo step. A rule's own row edits the rule.
    func apply(_ change: NameChange, row: NameRow, actionName: String = "Edit Name") {
        do {
            try undo.apply(change, actionName: actionName)
            errors[row.id] = nil
        } catch {
            errors[row.id] = PanesCopy.saveError(error)
        }
        reload()
    }

    /// The key an edit of `row` goes to: its rule when a rule matched, else its own title.
    func key(for row: NameRow) -> String { row.ruleKey ?? row.key }

    func setName(_ text: String, row: NameRow) {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        apply(NameChange(kind: row.kind, key: key(for: row), name: .some(trimmed.isEmpty ? nil : trimmed)), row: row, actionName: "Rename")
    }

    func setTags(_ tags: [String], row: NameRow) {
        apply(NameChange(kind: row.kind, key: key(for: row), tags: tags), row: row, actionName: "Change Tags")
    }

    func setProject(_ text: String, row: NameRow) {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        apply(NameChange(kind: row.kind, key: key(for: row), project: .some(trimmed.isEmpty ? nil : trimmed)), row: row, actionName: "Move to Project")
    }

    func setHideTitles(_ hide: Bool, row: NameRow) {
        apply(NameChange(kind: row.kind, key: key(for: row), hideTitles: hide), row: row, actionName: "Hide Titles")
    }

    /// Adds a "starts with" rule for `prefix` that names its sessions after the prefix.
    func addRule(prefix: String) {
        guard let key = PanesCopy.ruleKey(for: prefix) else { return }
        do {
            try undo.apply(NameChange(kind: .sessions, key: key, name: .some(String(key.dropLast()))), actionName: "Add Rule")
            ruleError = nil
        } catch {
            ruleError = PanesCopy.saveError(error)
        }
        reload()
    }

    /// Test and render hook: show an error under a row without a failing store.
    func showError(_ message: String, row: NameRow) { errors[row.id] = message }

    /// Test and render hook: show a rule error without a failing store.
    func showRuleError(_ message: String) { ruleError = message }
}
