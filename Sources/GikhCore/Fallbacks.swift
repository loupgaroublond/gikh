// W04 skeleton: the fallback table, every place where Mode C writes an English name because the
// compiler cannot accept the Yiddish one (design doc, "B→C in stages", step 2). Each entry is a
// recorded bug: it names a task file of kind `fallback`. Specification: docs/b-to-c.md
// ("Fallbacks").

import Foundation

/// The kinds of fallback. W04 has one; later waypoints add more (attributes, macros, selectors,
/// overrides) as new cases.
public enum FallbackKind: String, Hashable, Sendable, CaseIterable {
    /// A member that implements a protocol requirement, declared directly in a type or extension
    /// whose inheritance clause names the protocol: its name is written in English.
    case requirement
}

/// One fallback.
public struct FallbackEntry: Hashable, Sendable {
    public var kind: FallbackKind
    /// The protocol's name as written in Mode B (`״בליק`).
    public var protocolName: String
    /// The protocol's English name, qualified by its module (`SwiftUI.View`). Not used by B→C in
    /// W04; it records what the entry is about and lets W07 check it against dictionary 2.
    public var englishProtocol: String
    /// The member's name as written in Mode B (`גוף`).
    public var member: String
    /// What Mode C writes instead (`body`).
    public var englishMember: String
    /// The id of the task that records this fallback as a bug (`"0049"`).
    public var task: String
    /// Where the entry was read from, if anywhere.
    public var location: SourceLocation?

    public init(
        kind: FallbackKind, protocolName: String, englishProtocol: String, member: String,
        englishMember: String, task: String, location: SourceLocation?
    ) {
        self.kind = kind
        self.protocolName = protocolName
        self.englishProtocol = englishProtocol
        self.member = member
        self.englishMember = englishMember
        self.task = task
        self.location = location
    }
}

/// Why a fallback table could not be loaded or merged. The first problem in document order.
public enum FallbackTableError: Error, Hashable, Sendable {
    /// A problem with the file as YAML or with its structure, reported with W02's cases:
    /// ``GikhError/yamlSyntax(file:line:message:)``, ``GikhError/notAMapping(_:)``,
    /// ``GikhError/unsupportedFormat(file:found:)``, ``GikhError/unknownKey(_:key:)``,
    /// ``GikhError/missingKey(_:key:)``, ``GikhError/wrongType(_:key:expected:)``.
    case file(GikhError)
    /// A value of the right YAML kind that breaks a rule of docs/b-to-c.md ("The fallback file").
    /// `location` is the entry's `-` line.
    case invalidValue(SourceLocation, key: String)
    /// Two entries with the same kind, protocol and member (exact scalars). `first` is the earlier
    /// one: earlier in the file, or in the table being merged into.
    case duplicate(first: FallbackEntry, second: FallbackEntry)
}

/// What is wrong with the task an entry names (W04.2: every entry references an existing task file
/// of kind `fallback`).
public enum FallbackTaskProblem: Hashable, Sendable {
    /// No file in the tasks directory is named `<task>-*.md`.
    case noTaskFile(FallbackEntry)
    /// More than one file is. `fileNames` are the names (not paths), sorted.
    case severalTaskFiles(FallbackEntry, fileNames: [String])
    /// The one file's frontmatter does not say `kind = "fallback"`. `kind` is the value it gives,
    /// or nil if it gives none.
    case notAFallbackTask(FallbackEntry, fileName: String, kind: String?)
}

/// A set of fallbacks: the built-in table, merged with each project's `gikh-fallbacks.yaml`.
public struct FallbackTable: Sendable {
    /// The entries, in order.
    public let entries: [FallbackEntry]

    /// Throws ``FallbackTableError/duplicate(first:second:)`` for the first entry that repeats an
    /// earlier one's kind, protocol and member.
    public init(entries: [FallbackEntry]) throws(FallbackTableError) {
        for (index, second) in entries.enumerated() {
            if let first = entries[..<index].first(where: { FallbackRules.sameKey($0, second) }) {
                throw .duplicate(first: first, second: second)
            }
        }
        self.entries = entries
    }

    private init(validated entries: [FallbackEntry]) {
        self.entries = entries
    }

    /// The table compiled into Gikh. Empty in W04, because ביבליאטעק does not exist yet; W07 fills
    /// it from the generator.
    public static var builtIn: FallbackTable {
        FallbackTable(validated: [])
    }

    /// The conventional name of a project's fallback file, at the project root.
    public static let projectFileName = "gikh-fallbacks.yaml"

    /// Loads a fallback file (docs/b-to-c.md, "The fallback file"). Every entry gets the location
    /// of its `-` line in `source.file`.
    public static func load(_ source: SourceText) throws(FallbackTableError) -> FallbackTable {
        try FallbackTable(entries: FallbackRules.load(source))
    }

    /// This table's entries followed by `other`'s. Throws
    /// ``FallbackTableError/duplicate(first:second:)`` as ``init(entries:)`` does.
    public func merged(with other: FallbackTable) throws(FallbackTableError) -> FallbackTable {
        try FallbackTable(entries: entries + other.entries)
    }

    /// For each entry, in order, at most one problem with the task file it names in
    /// `tasksDirectory`. Empty when every entry names exactly one task file whose frontmatter says
    /// `kind = "fallback"`.
    public func taskProblems(tasksDirectory: URL) -> [FallbackTaskProblem] {
        let fileNames = (try? FileManager.default.contentsOfDirectory(atPath: tasksDirectory.path)) ?? []
        var problems: [FallbackTaskProblem] = []
        for entry in entries {
            let prefix = entry.task + "-"
            let matching = fileNames.filter { $0.hasPrefix(prefix) && $0.hasSuffix(".md") }.sorted()
            guard let fileName = matching.first else {
                problems.append(.noTaskFile(entry))
                continue
            }
            guard matching.count == 1 else {
                problems.append(.severalTaskFiles(entry, fileNames: matching))
                continue
            }
            let text = (try? String(contentsOf: tasksDirectory.appending(path: fileName), encoding: .utf8)) ?? ""
            let kind = FallbackRules.frontmatterKind(text)
            if kind != "fallback" {
                problems.append(.notAFallbackTask(entry, fileName: fileName, kind: kind))
            }
        }
        return problems
    }
}

/// Internal: the fallback file's rules (docs/b-to-c.md §4.5) and the task-file reading (§4.6).
enum FallbackRules {

    /// Same kind, protocol and member, by exact scalars.
    static func sameKey(_ a: FallbackEntry, _ b: FallbackEntry) -> Bool {
        a.kind == b.kind && HebrewText.sameScalars(a.protocolName, b.protocolName)
            && HebrewText.sameScalars(a.member, b.member)
    }

    /// The entry keys in the order of the rules table.
    static let keys = ["kind", "protocol", "english-protocol", "member", "english-member", "task"]

    static func load(_ source: SourceText) throws(FallbackTableError) -> [FallbackEntry] {
        let items: [YAMLEntry]
        do {
            let yaml = try YAMLFile(source)
            items = try YAMLTopLevel.read(yaml, knownKeys: ["format", "fallbacks"], tier: nil, listKey: "fallbacks")
        } catch {
            throw .file(error)
        }
        var entries: [FallbackEntry] = []
        for item in items {
            entries.append(try entry(item).get())
        }
        return entries
    }

    private static func entry(_ item: YAMLEntry) -> Result<FallbackEntry, FallbackTableError> {
        var values: [String: String] = [:]
        do throws(GikhError) {
            try item.checkKeys(Set(keys))
            for key in keys where !item.has(key) { throw GikhError.missingKey(item.location, key: key) }
            for key in keys {
                let value = try item.string(key) ?? ""
                // A value of the right kind that breaks its rule ends the entry here.
                guard isValid(value, key: key) else { return .failure(.invalidValue(item.location, key: key)) }
                values[key] = value
            }
        } catch {
            return .failure(.file(error))
        }
        return .success(FallbackEntry(
            kind: FallbackKind(rawValue: values["kind"]!)!, protocolName: values["protocol"]!,
            englishProtocol: values["english-protocol"]!, member: values["member"]!,
            englishMember: values["english-member"]!, task: values["task"]!, location: item.location))
    }

    private static func isValid(_ value: String, key: String) -> Bool {
        switch key {
        case "kind":
            return FallbackKind.allCases.contains { HebrewText.sameScalars($0.rawValue, value) }
        case "protocol", "member":
            return !value.isEmpty
                && value.unicodeScalars.allSatisfy { scalar in
                    !scalar.properties.isWhitespace && !".():,".unicodeScalars.contains(scalar)
                        && !Orthography.isForbiddenFormatCharacter(scalar)
                }
        case "english-protocol":
            return SignatureGrammar.isValidNamespace(value)
        case "english-member":
            return SignatureGrammar.isASCIIIdentifier(value)
        case "task":
            return value.unicodeScalars.count == 4 && value.unicodeScalars.allSatisfy(HebrewText.isASCIIDigit)
        default:
            return false
        }
    }

    /// The `kind` value in a task file's TOML frontmatter (between the first two lines that are
    /// exactly `+++`): the first line `kind = "<value>"`, spaces around `=` allowed, optionally
    /// followed by a `#` comment. Nil when there is none.
    static func frontmatterKind(_ text: String) -> String? {
        var inside = false
        for line in text.unicodeScalars.split(separator: "\n", omittingEmptySubsequences: false) {
            var scalars = Array(line)
            if scalars.last == "\r" { scalars.removeLast() }
            if scalars == Array("+++".unicodeScalars) {
                if inside { return nil }
                inside = true
                continue
            }
            if inside, let kind = kindValue(scalars) { return kind }
        }
        return nil
    }

    private static func kindValue(_ line: [Unicode.Scalar]) -> String? {
        let key = Array("kind".unicodeScalars)
        guard line.starts(with: key) else { return nil }
        var i = key.count
        func skipSpaces() { while i < line.count, line[i] == " " || line[i] == "\t" { i += 1 } }
        skipSpaces()
        guard i < line.count, line[i] == "=" else { return nil }
        i += 1
        skipSpaces()
        guard i < line.count, line[i] == "\"" else { return nil }
        i += 1
        let start = i
        while i < line.count, line[i] != "\"" { i += 1 }
        guard i < line.count else { return nil }
        let value = HebrewText.string(line[start..<i])
        i += 1
        skipSpaces()
        guard i == line.count || line[i] == "#" else { return nil }
        return value
    }
}
