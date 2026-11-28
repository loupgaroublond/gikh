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
        fatalError("unimplemented: W04")
    }

    /// The table compiled into Gikh. Empty in W04, because ביבליאטעק does not exist yet; W07 fills
    /// it from the generator.
    public static var builtIn: FallbackTable {
        fatalError("unimplemented: W04")
    }

    /// The conventional name of a project's fallback file, at the project root.
    public static let projectFileName = "gikh-fallbacks.yaml"

    /// Loads a fallback file (docs/b-to-c.md, "The fallback file"). Every entry gets the location
    /// of its `-` line in `source.file`.
    public static func load(_ source: SourceText) throws(FallbackTableError) -> FallbackTable {
        fatalError("unimplemented: W04")
    }

    /// This table's entries followed by `other`'s. Throws
    /// ``FallbackTableError/duplicate(first:second:)`` as ``init(entries:)`` does.
    public func merged(with other: FallbackTable) throws(FallbackTableError) -> FallbackTable {
        fatalError("unimplemented: W04")
    }

    /// For each entry, in order, at most one problem with the task file it names in
    /// `tasksDirectory`. Empty when every entry names exactly one task file whose frontmatter says
    /// `kind = "fallback"`.
    public func taskProblems(tasksDirectory: URL) -> [FallbackTaskProblem] {
        fatalError("unimplemented: W04")
    }
}
