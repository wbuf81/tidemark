import Foundation

/// A session as read from a source, before blocks, repo and commits are worked out.
struct RawSession: Equatable, Sendable {
    var id: String
    var origin: SessionOrigin
    var cwd: String?
    var times: [Date]
    var title: String?
    var firstMessage: String?
    var command: String?
    /// Commit hashes the transcript printed (git's "[main 9eba146] …" lines).
    var hashes: Set<String>
    var folders: [String]
    var scheduled: Bool
    var logged: Bool

    init(id: String, origin: SessionOrigin, cwd: String? = nil, times: [Date] = [], title: String? = nil,
         firstMessage: String? = nil, command: String? = nil, hashes: Set<String> = [], folders: [String] = [],
         scheduled: Bool = false, logged: Bool = false) {
        self.id = id
        self.origin = origin
        self.cwd = cwd
        self.times = times
        self.title = title
        self.firstMessage = firstMessage
        self.command = command
        self.hashes = hashes
        self.folders = folders
        self.scheduled = scheduled
        self.logged = logged
    }
}

/// Timestamps the way the sources write them (ES: every timestamp is read, then shown local).
enum CalendarDates {
    private static let plain: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()
    private static let fractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    private static let noZone: [DateFormatter] = ["yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd'T'HH:mm:ss.SSS", "yyyy-MM-dd HH:mm:ss"].map {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.dateFormat = $0
        return f
    }

    /// ISO 8601 with or without fractions; a string with no offset is read as the Mac's local time.
    static func parse(_ text: String) -> Date? {
        let s = text.trimmingCharacters(in: .whitespaces)
        if let d = plain.date(from: s) ?? fractional.date(from: s) { return d }
        for f in noZone { if let d = f.date(from: s) { return d } }
        return nil
    }
}

/// Text cleaning shared by the readers.
enum CalendarText {
    private static let pasted = try! NSRegularExpression(pattern: "</?pasted_content[^>]*>")
    private static let image = try! NSRegularExpression(pattern: "\\[Image #\\d+\\]")

    /// Drops paste and image markers, collapses whitespace, cuts to `limit` characters.
    static func clean(_ text: String, limit: Int = 600) -> String {
        var s = text
        for regex in [pasted, image] {
            s = regex.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: " ")
        }
        return String(collapse(s).prefix(limit))
    }

    static func collapse(_ text: String) -> String {
        text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }
}

/// Reads Claude Code's transcripts (`projects/<folder>/<session>.jsonl`).
enum TranscriptReader {
    private static let commitLine = try! NSRegularExpression(pattern: "^\\[[^\\]\\n]*? ([0-9a-f]{7,40})\\] ", options: .anchorsMatchLines)
    private static let commandName = try! NSRegularExpression(pattern: "<command-name>(.*?)</command-name>", options: .dotMatchesLineSeparators)
    private static let commandArgs = try! NSRegularExpression(pattern: "<command-args>(.*?)</command-args>", options: .dotMatchesLineSeparators)

    /// Top-level `*/*.jsonl` under the projects folder, oldest modification first, changed at or after `since`.
    /// Subagent transcripts live deeper and are not read.
    static func files(projectsDir: URL, since: Date?) -> [URL] {
        let fm = FileManager.default
        guard let folders = try? fm.contentsOfDirectory(at: projectsDir.resolvingSymlinksInPath(), includingPropertiesForKeys: [.isDirectoryKey]) else { return [] }
        var found: [(url: URL, modified: Date)] = []
        for folder in folders {
            guard (try? folder.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true,
                  let inside = try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey, .isDirectoryKey])
            else { continue }
            for url in inside where url.pathExtension == "jsonl" {
                let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .isDirectoryKey])
                if values?.isDirectory == true { continue }
                let modified = values?.contentModificationDate ?? .distantPast
                if let since, modified < since { continue }
                found.append((url, modified))
            }
        }
        return found.sorted { ($0.modified, $0.url.path) < ($1.modified, $1.url.path) }.map(\.url)
    }

    /// One transcript as a raw session; nil when it has no timed records, or when it is one of Tidemark's
    /// own report runs (its working folder is inside `ownFolder`).
    static func read(_ file: URL, keepFirstMessage: Bool, ignoringRunsUnder ownFolder: URL? = nil) -> RawSession? {
        var progress = Progress(id: file.deletingPathExtension().lastPathComponent, keepFirstMessage: keepFirstMessage)
        guard progress.readOn(file) else { return nil }
        return progress.session(ignoringRunsUnder: ownFolder)
    }

    /// How far a transcript has been read and what was found so far. Claude Code only ever appends to a transcript, so the
    /// next read goes on from there instead of parsing hundreds of megabytes again.
    struct Progress {
        private(set) var offset: UInt64 = 0
        private let keepFirstMessage: Bool
        private var raw: RawSession
        private var customTitle: String?
        private var aiTitle: String?
        private var firstCwd: String?
        /// Records per working folder, in the order the folders first appear.
        private var cwds: [(path: String, records: Int)] = []
        /// The last bytes read: when they aren't there any more, the file was rewritten.
        private var tail = Data()
        private static let chunk = 4 << 20
        private static let tailLength = 256

        init(id: String, keepFirstMessage: Bool) {
            raw = RawSession(id: id, origin: .claudeCode)
            self.keepFirstMessage = keepFirstMessage
        }

        /// Reads what `file` has beyond `offset`. False when it can't be read, or isn't the file read before plus more.
        mutating func readOn(_ file: URL) -> Bool {
            guard let handle = try? FileHandle(forReadingFrom: file) else { return false }
            defer { try? handle.close() }
            if !tail.isEmpty {
                guard (try? handle.seek(toOffset: offset - UInt64(tail.count))) != nil,
                      (try? handle.read(upToCount: tail.count)) == tail else { return false }
            }
            var rest = Data()
            while true {
                let more: Bool? = autoreleasepool {
                    guard let data = try? handle.read(upToCount: Self.chunk) else { return nil }
                    guard !data.isEmpty else { return false }
                    rest.append(data)
                    guard let end = rest.lastIndex(of: UInt8(ascii: "\n")) else { return true }
                    for line in rest[...end].split(separator: UInt8(ascii: "\n"), omittingEmptySubsequences: true) {
                        autoreleasepool { _ = take(Data(line)) }
                    }
                    advance(over: rest[...end])
                    rest = Data(rest[rest.index(after: end)...])
                    return true
                }
                guard let more else { break }
                if !more { break }
            }
            // A last line with no newline yet: whole, or still being written (then the next read starts at it again).
            if !rest.isEmpty, take(rest) { advance(over: rest) }
            return true
        }

        private mutating func advance(over data: Data) {
            offset += UInt64(data.count)
            tail = Data((tail + data.suffix(Self.tailLength)).suffix(Self.tailLength))
        }

        /// False when the line isn't JSON.
        private mutating func take(_ line: Data) -> Bool {
            guard let object = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any] else { return false }
            switch object["type"] as? String {
            case "custom-title":
                if let t = object["customTitle"] as? String, !t.isEmpty { customTitle = t }
            case "ai-title":
                if let t = object["aiTitle"] as? String, !t.isEmpty { aiTitle = t }
            case "user", "assistant":
                guard (object["isSidechain"] as? Bool) != true,
                      let stamp = object["timestamp"] as? String, let time = CalendarDates.parse(stamp) else { return true }
                raw.times.append(time)
                if let cwd = object["cwd"] as? String, !cwd.isEmpty {
                    if firstCwd == nil { firstCwd = cwd }
                    if let i = cwds.firstIndex(where: { $0.path == cwd }) { cwds[i].records += 1 } else { cwds.append((cwd, 1)) }
                }
                if object["type"] as? String == "user" { TranscriptReader.readUser(object, into: &raw) }
                if !keepFirstMessage { raw.firstMessage = nil; raw.command = nil }
            default:
                break
            }
            return true
        }

        /// The session as read so far. It counts for the folder most of it happened in (the first of equals), so one that
        /// started in one repo and moved to another belongs where the work was.
        func session(ignoringRunsUnder ownFolder: URL?) -> RawSession? {
            guard !raw.times.isEmpty else { return nil }
            if let ownFolder, let firstCwd, TranscriptReader.isInside(firstCwd, ownFolder.path) { return nil }
            var s = raw
            s.times.sort()
            s.title = customTitle ?? aiTitle
            if let most = cwds.map(\.records).max() { s.cwd = cwds.first { $0.records == most }?.path }
            return s
        }
    }

    fileprivate static func isInside(_ path: String, _ folder: String) -> Bool {
        let p = URL(fileURLWithPath: path).standardizedFileURL.path
        let f = URL(fileURLWithPath: folder).standardizedFileURL.path
        return p == f || p.hasPrefix(f + "/")
    }

    fileprivate static func readUser(_ object: [String: Any], into raw: inout RawSession) {
        let message = object["message"] as? [String: Any]
        let content = message?["content"]
        let origin = object["origin"] as? [String: Any]
        // A prompt from a launcher or the SDK has no origin, only where it came from.
        let sent = (origin?["kind"] as? String) == "human" || (origin == nil && object["promptSource"] as? String == "sdk")
        let human = sent && (object["isMeta"] as? Bool) != true
        if human {
            let text = textOf(content)
            if text.contains("<command-name>") {
                if raw.command == nil, let name = firstGroup(commandName, in: text) {
                    let args = firstGroup(commandArgs, in: text) ?? ""
                    raw.command = CalendarText.clean("\(name) \(args)")
                }
            } else if raw.firstMessage == nil {
                let cleaned = CalendarText.clean(text)
                if !cleaned.isEmpty { raw.firstMessage = cleaned }
            }
        } else if !sent, let parts = content as? [[String: Any]] {
            for part in parts where (part["type"] as? String) == "tool_result" {
                let text = textOf(part["content"])
                let range = NSRange(text.startIndex..., in: text)
                for match in commitLine.matches(in: text, range: range) {
                    if let r = Range(match.range(at: 1), in: text) { raw.hashes.insert(String(text[r])) }
                }
            }
        }
    }

    private static func textOf(_ content: Any?) -> String {
        if let s = content as? String { return s }
        if let parts = content as? [[String: Any]] {
            return parts.compactMap { ($0["type"] as? String) == "text" ? $0["text"] as? String : nil }.joined(separator: " ")
        }
        return ""
    }

    private static func firstGroup(_ regex: NSRegularExpression, in text: String) -> String? {
        guard let m = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let r = Range(m.range(at: 1), in: text) else { return nil }
        return String(text[r])
    }
}

/// Remembers how far each recent transcript was read. A refresh runs about once a minute while Claude Code works, and the few
/// transcripts of the last day can be hundreds of megabytes: only what was added is read.
/// Refreshes run one at a time; the lock is for Delete all, which can come from anywhere.
final class TranscriptCache: @unchecked Sendable {
    private struct Entry {
        var progress: TranscriptReader.Progress
        var size: Int
        var modified: Date
    }

    private let lock = NSLock()
    private var entries: [String: Entry] = [:]
    private var keepFirstMessage = false
    /// Bytes read from disk so far (tests).
    private(set) var bytesRead: UInt64 = 0

    /// The sessions of `files`; whatever isn't among them is forgotten.
    func sessions(_ files: [URL], keepFirstMessage: Bool, ignoringRunsUnder ownFolder: URL?) -> [RawSession] {
        lock.lock()
        defer { lock.unlock() }
        if keepFirstMessage != self.keepFirstMessage { entries = [:]; self.keepFirstMessage = keepFirstMessage }
        var kept: [String: Entry] = [:]
        var found: [RawSession] = []
        for file in files {
            guard let entry = read(file) else { continue }
            kept[file.path] = entry
            if let s = entry.progress.session(ignoringRunsUnder: ownFolder) { found.append(s) }
        }
        entries = kept
        return found
    }

    func clear() {
        lock.lock()
        entries = [:]
        lock.unlock()
    }

    private func read(_ file: URL) -> Entry? {
        let attributes = try? FileManager.default.attributesOfItem(atPath: file.path)
        // Taken before reading: what is added meanwhile makes the next look differ.
        let size = (attributes?[.size] as? NSNumber)?.intValue ?? -1, modified = attributes?[.modificationDate] as? Date ?? .distantPast
        if var known = entries[file.path] {
            if known.size == size, known.modified == modified { return known }
            let before = known.progress.offset
            if UInt64(max(size, 0)) >= before, known.progress.readOn(file) {
                bytesRead += known.progress.offset - before
                return Entry(progress: known.progress, size: size, modified: modified)
            }
        }
        var fresh = TranscriptReader.Progress(id: file.deletingPathExtension().lastPathComponent, keepFirstMessage: keepFirstMessage)
        guard fresh.readOn(file) else { return nil }
        bytesRead += fresh.offset
        return Entry(progress: fresh, size: size, modified: modified)
    }
}
