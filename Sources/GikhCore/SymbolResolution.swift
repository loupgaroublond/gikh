// W08 skeleton: finding the framework symbols a Mode A project (or a Mode C build) uses.
// Specification: docs/tooling.md §3.2–§3.4 (cited as TL §N). Test plan: docs/w08-test-plan.md.
//
// The one dependency `gikh scan` and `gikh audit` have on "the compiler's index" is
// ``FrameworkSymbolResolver``: given a project and its build, list the framework symbols its
// sources use, with module, namespace and signature. Everything after that is pure.

import Foundation

// MARK: - Errors

/// Every error the W08 tools throw. A separate family from ``GikhError`` and ``BibliotekError``.
public enum ToolingError: Error, Hashable, Sendable {
    /// `--built`/`--compiled` names a directory with no index store (no `v5/units` and
    /// `v5/records` below it), or with more than one (TL §3.2).
    case noIndexStore(directory: String)
    case severalIndexStores(directory: String, candidates: [String])
    /// libIndexStore.dylib could not be loaded from the toolchain (`xcrun --find swift`).
    case indexStoreLibraryUnavailable(path: String)
    /// An index dump text (TL §3.2.3) is malformed at `line` (1-based).
    case malformedIndexDump(line: Int, reason: String)
    /// A symbol graph JSON text could not be decoded.
    case malformedSymbolGraph(file: String, reason: String)
    /// `swift-symbolgraph-extract` failed for `module`.
    case symbolGraphExtractionFailed(module: String, status: Int32, standardError: String)
    /// An input file could not be read.
    case unreadable(path: String)
    /// A YAML input failed to load (the message is the loader's error, already described).
    case invalidInput(file: String, message: String)
}

// MARK: - Raw index data (TL §3.2)

/// Index symbol roles, the bits of `indexstore_symbol_role_t` that Gikh reads.
public struct IndexRoles: OptionSet, Hashable, Sendable {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }

    public static let declaration = IndexRoles(rawValue: 1 << 0)
    public static let definition = IndexRoles(rawValue: 1 << 1)
    public static let reference = IndexRoles(rawValue: 1 << 2)
    public static let read = IndexRoles(rawValue: 1 << 3)
    public static let write = IndexRoles(rawValue: 1 << 4)
    public static let call = IndexRoles(rawValue: 1 << 5)
    public static let implicit = IndexRoles(rawValue: 1 << 8)
    /// Relation role: the occurrence's declaration implements or overrides the related symbol.
    public static let overrideOf = IndexRoles(rawValue: 1 << 11)
    /// Relation role: the receiver type of a dynamic call.
    public static let receivedBy = IndexRoles(rawValue: 1 << 12)
}

/// One relation of an occurrence: its roles and the related symbol's USR.
public struct IndexRelation: Hashable, Sendable {
    public var roles: IndexRoles
    public var usr: String

    public init(roles: IndexRoles, usr: String) {
        self.roles = roles
        self.usr = usr
    }
}

/// One symbol occurrence read from an index store, or from an index dump (TL §3.2.3).
public struct IndexOccurrence: Hashable, Sendable {
    /// The module name of the unit the occurrence was recorded in.
    public var module: String
    /// The source file: relative to the root the reader was given when the file is inside it
    /// (`Sources/NoteTool/NoteTool.swift`), absolute otherwise. A relative path means "inside".
    public var file: String
    /// 1-based line and column, as the index records them (UTF-8 columns).
    public var line: Int
    public var column: Int
    public var roles: IndexRoles
    /// `indexstore_symbol_kind_t` and `indexstore_symbol_subkind_t` (TL §3.3, step 2).
    public var kind: UInt64
    public var subkind: UInt64
    /// The symbol's Swift name as the index records it: `fileExists(atPath:)`, `URL`,
    /// `getter:path` for an accessor.
    public var name: String
    public var usr: String
    public var relations: [IndexRelation]

    public init(
        module: String, file: String, line: Int, column: Int, roles: IndexRoles, kind: UInt64,
        subkind: UInt64, name: String, usr: String, relations: [IndexRelation]
    ) {
        self.module = module
        self.file = file
        self.line = line
        self.column = column
        self.roles = roles
        self.kind = kind
        self.subkind = subkind
        self.name = name
        self.usr = usr
        self.relations = relations
    }
}

/// The index dump text format (TL §3.2.3): the occurrences of an index store as UTF-8 text, one
/// per line, so that fixtures and `gikh scan --dump-index` can hold them.
public enum IndexDump {
    /// The first line of every dump.
    public static let header = "# index-dump 1"

    /// Parses a dump. Lines after the header have exactly ten tab-separated fields: module,
    /// file, line, column, roles, kind, subkind, name, usr, relations (`<roles>:<usr>` items
    /// joined by `;`, or empty). An empty last line is allowed.
    public static func parse(_ text: String) throws(ToolingError) -> [IndexOccurrence] {
        try IndexDumpCodec.parse(text)
    }

    /// The dump of `occurrences`, in the order given: `header`, then one line per occurrence,
    /// each ending in `\n`.
    public static func text(of occurrences: [IndexOccurrence]) -> String {
        IndexDumpCodec.text(of: occurrences)
    }
}

/// Reads an index store through `libIndexStore.dylib` (TL §3.2.1). Needs the toolchain; used by
/// the CLI and the script checks only, never by locked tests.
public struct IndexStoreReader: Sendable {
    /// The store root: the directory that contains `v5/`.
    public let storePath: String

    /// Finds the store under `directory` (TL §3.2.2): `directory` itself if it contains
    /// `v5/units` and `v5/records`, otherwise the unique directory at most six levels below it
    /// that does.
    public static func locate(in directory: String) throws(ToolingError) -> IndexStoreReader {
        IndexStoreReader(storePath: try IndexStoreLocator.locate(in: directory))
    }

    /// Every occurrence of every non-system unit, units in name order, records in dependency
    /// order, occurrences in record order. A file under `root` is given relative to it, any
    /// other file absolutely (TL §3.2.1).
    public func occurrences(root: String) throws(ToolingError) -> [IndexOccurrence] {
        try IndexStoreLocator.occurrences(storePath: storePath, root: root)
    }

    /// The main file of every non-system unit: the source files the store was written for. A
    /// file under `root` is given relative to it, any other file absolutely. A file without code
    /// has a unit (and no occurrence); a file the compiler only type-checked beside another has
    /// none (TL §3.2.4).
    public func unitFiles(root: String) throws(ToolingError) -> Set<String> {
        try IndexStoreLocator.unitFiles(storePath: storePath, root: root)
    }
}

/// Whether an index store covers the sources it is read for (TL §3.2.4, D-0103).
public enum IndexStoreCompleteness {
    /// The files of `sources` (paths relative to the scan root, in the order given) that the
    /// store must have a unit for and has none, given `unitFiles`, the units' main files relative
    /// to the same root.
    ///
    /// A file without a unit is missing when its top-level directory under the root (its first
    /// path component; the root itself for a file directly in it) holds, at any depth, a source
    /// that has a unit. When no source has a unit, every source is missing. A directory none of
    /// whose sources has a unit beside one that has is a target the build did not compile, and
    /// its files are not missing.
    public static func missing(sources: [String], unitFiles: Set<String>) -> [String] {
        func topLevel(_ path: String) -> Substring {
            guard let slash = path.firstIndex(of: "/") else { return "" }
            return path[..<slash]
        }
        let built = Set(sources.filter(unitFiles.contains).map(topLevel))
        if built.isEmpty { return sources }
        return sources.filter { !unitFiles.contains($0) && built.contains(topLevel($0)) }
    }

    /// The list of `missing` for a message: the first three, then ` and <n> more`.
    public static func list(_ missing: [String]) -> String {
        missing.prefix(3).joined(separator: ", ") + (missing.count > 3 ? " and \(missing.count - 3) more" : "")
    }
}

// MARK: - The symbol table (TL §3.3)

/// One public declaration of a module, read from a symbol graph (`swift-symbolgraph-extract`).
public struct GraphSymbol: Hashable, Sendable {
    /// The module whose graph lists it (`module.name` of the graph file).
    public var module: String
    /// `swiftExtension.extendedModule`, when the symbol is declared in an extension.
    public var extendedModule: String?
    /// `pathComponents`: `["FileManager", "fileExists(atPath:)"]`, `["NSString", "CompareOptions",
    /// "caseInsensitive"]`, `["print(_:separator:terminator:)"]`.
    public var pathComponents: [String]
    /// `kind.identifier`: `swift.method`, `swift.struct`, ….
    public var kindIdentifier: String
    /// True if the graph has a `requirementOf` or `optionalRequirementOf` relationship whose
    /// source is this symbol.
    public var isRequirement: Bool

    public init(
        module: String, extendedModule: String?, pathComponents: [String], kindIdentifier: String,
        isRequirement: Bool
    ) {
        self.module = module
        self.extendedModule = extendedModule
        self.pathComponents = pathComponents
        self.kindIdentifier = kindIdentifier
        self.isRequirement = isRequirement
    }
}

/// USR → declaration, from symbol graph JSON files (TL §3.3, step 3).
public struct SymbolGraphTable: Sendable {
    var symbols: [String: GraphSymbol] = [:]
    var requirementUSRs: Set<String> = []
    var clangTypes: [String: GraphSymbol] = [:]
    /// Graph module + path components → the first symbol with that path (for the enclosing types).
    var byPath: [String: GraphSymbol] = [:]

    /// Loads graphs in the order given (callers sort by file name, Unicode scalars). The first
    /// graph that lists a USR wins.
    public init(graphs: [SourceText]) throws(ToolingError) {
        try add(graphs: graphs)
    }

    /// Adds more graphs after those already loaded (TL §3.3 step 3c, modules extracted on
    /// demand): a USR already in the table keeps its first declaration.
    public mutating func add(graphs: [SourceText]) throws(ToolingError) {
        for graph in graphs { try SymbolGraphReader.add(graph, to: &self) }
    }

    /// The number of USRs in the table.
    public var count: Int { symbols.count }

    public func symbol(usr: String) -> GraphSymbol? {
        guard var symbol = symbols[usr] else { return nil }
        symbol.isRequirement = requirementUSRs.contains(usr)
        return symbol
    }

    /// The symbol whose USR starts with `c:` and whose `pathComponents` is exactly `[name]`
    /// (the Clang type an `s:So…` USR names, TL §3.3 step 3b), or nil.
    public func clangType(named name: String) -> GraphSymbol? {
        clangTypes[name]
    }

    /// The module whose group a symbol's namespace takes (BG §6.2, TL §3.3 step 4): the extended
    /// module of the symbol's extension, or of the extension that declares an enclosing type
    /// (`String.Encoding.utf8`, declared by Foundation inside `extension String`, belongs to
    /// `Swift.String.Encoding`); otherwise the graph's module.
    public func homeModule(of symbol: GraphSymbol) -> String {
        if let extended = symbol.extendedModule { return extended }
        var path = symbol.pathComponents.dropLast()
        while !path.isEmpty {
            if let parent = byPath[SymbolGraphReader.pathKey(symbol.module, Array(path))], let extended = parent.extendedModule {
                return extended
            }
            path = path.dropLast()
        }
        return symbol.module
    }
}

// MARK: - Resolved symbols

/// What kind of declaration a used symbol is. The ``DeclarationKind`` values plus `macro`.
public enum ScanKind: String, Hashable, Sendable, CaseIterable, Comparable {
    case type
    case function = "func"
    case variable = "var"
    case initializer = "init"
    case `subscript`
    case enumCase = "case"
    case macro

    /// Order by raw value, Unicode scalars (TL §3.5 sorting).
    public static func < (lhs: ScanKind, rhs: ScanKind) -> Bool {
        BibliotekRules.scalarLess(lhs.rawValue, rhs.rawValue)
    }
}

/// How a project uses a framework symbol besides referring to it (TL §3.3, step 1).
public enum SymbolUseContext: String, Hashable, Sendable, CaseIterable, Comparable {
    /// A project declaration implements the symbol, a protocol requirement (`body`, `run()`).
    case requirement
    /// A project declaration overrides the symbol, a class member (`loadView()`).
    case override

    public static func < (lhs: SymbolUseContext, rhs: SymbolUseContext) -> Bool {
        BibliotekRules.scalarLess(lhs.rawValue, rhs.rawValue)
    }
}

/// One place a symbol is used: a file (relative to the project) and a 1-based line.
public struct SymbolUse: Hashable, Sendable, Comparable {
    public var file: String
    public var line: Int

    public init(file: String, line: Int) {
        self.file = file
        self.line = line
    }

    /// File (Unicode scalars), then line.
    public static func < (lhs: SymbolUse, rhs: SymbolUse) -> Bool {
        if !BibliotekRules.sameScalars(lhs.file, rhs.file) { return BibliotekRules.scalarLess(lhs.file, rhs.file) }
        return lhs.line < rhs.line
    }
}

/// A framework symbol a project uses, placed in a dictionary-2 namespace (TL §3.3, step 4).
public struct ResolvedSymbol: Hashable, Sendable {
    /// The group (`bibliotek/config.yaml`) of the module the namespace belongs to; nil when that
    /// module is in no group, or for an unresolved symbol.
    public var group: String?
    /// The module the namespace belongs to: the extended module of an extension member,
    /// otherwise the declaring module. `?` for an unresolved symbol.
    public var module: String
    /// `Foundation.FileManager`, `Swift`, `#macro`; `?` (unresolved, or syntactic with no known
    /// type) or `?.URL` (syntactic, initializer of a type written `URL`).
    public var namespace: Namespace
    public var english: Signature
    public var kind: ScanKind
    /// Empty for a plain reference.
    public var contexts: Set<SymbolUseContext>
    /// Every use, sorted.
    public var uses: [SymbolUse]
    /// True if the symbol could not be found in the symbol table (TL §3.3, step 3c).
    public var unresolved: Bool

    public init(
        group: String?, module: String, namespace: Namespace, english: Signature, kind: ScanKind,
        contexts: Set<SymbolUseContext>, uses: [SymbolUse], unresolved: Bool
    ) {
        self.group = group
        self.module = module
        self.namespace = namespace
        self.english = english
        self.kind = kind
        self.contexts = contexts
        self.uses = uses
        self.unresolved = unresolved
    }
}

/// Where the symbols came from: the compiler's index, or syntax only (TL §3.4).
public enum ResolutionPrecision: String, Hashable, Sendable {
    case index
    case syntactic
}

/// The result of a resolver: one ``ResolvedSymbol`` per (namespace, English signature, kind),
/// sorted by group label (``ScanReport/groupLabel(of:)``), namespace, signature, kind.
public struct SymbolResolution: Hashable, Sendable {
    public var precision: ResolutionPrecision
    public var symbols: [ResolvedSymbol]

    public init(precision: ResolutionPrecision, symbols: [ResolvedSymbol]) {
        self.precision = precision
        self.symbols = symbols
    }
}

/// The dependency of `gikh scan` and `gikh audit` on name resolution: "given a Mode A source file
/// and its build, list the framework symbols it uses with module, namespace and signature"
/// (TL §3.1). W06 may provide another implementation; W08's are ``IndexResolution`` (with a
/// build) and ``SyntacticResolution`` (without one).
public protocol FrameworkSymbolResolver {
    func resolve() throws(ToolingError) -> SymbolResolution
}

// MARK: - Resolution from the index (pure)

/// TL §3.3: from index occurrences and the symbol table to resolved symbols. Pure.
public enum IndexResolution {
    /// The uses in `occurrences` of symbols not declared in the project.
    ///
    /// - `isProjectFile`: which occurrence files are the project's sources (for `gikh scan`, a
    ///   relative path; for `gikh audit`, a Mode C file).
    /// - `excludedUSRs`: USRs declared by the project, and (for audit) by ביבליאטעק's modules.
    /// - `config`: maps modules to groups.
    public static func resolve(
        occurrences: [IndexOccurrence], isProjectFile: (String) -> Bool, excludedUSRs: Set<String>,
        table: SymbolGraphTable, config: BibliotekConfig
    ) -> [ResolvedSymbol] {
        IndexResolver.resolve(
            occurrences: occurrences, isProjectFile: isProjectFile, excludedUSRs: excludedUSRs, table: table,
            config: config)
    }

    /// USRs that have a declaration or definition occurrence in a file `isProjectFile` accepts.
    public static func declaredUSRs(
        in occurrences: [IndexOccurrence], isProjectFile: (String) -> Bool
    ) -> Set<String> {
        var result: Set<String> = []
        for occurrence in occurrences
        where !occurrence.roles.isDisjoint(with: [.declaration, .definition]) && isProjectFile(occurrence.file) {
            result.insert(occurrence.usr)
        }
        return result
    }

    /// USRs that have a declaration or definition occurrence in a unit whose module is one of
    /// `modules` (audit: ביבליאטעק's compiled module names).
    public static func declaredUSRs(
        in occurrences: [IndexOccurrence], modules: Set<String>
    ) -> Set<String> {
        var result: Set<String> = []
        for occurrence in occurrences
        where !occurrence.roles.isDisjoint(with: [.declaration, .definition]) && modules.contains(occurrence.module) {
            result.insert(occurrence.usr)
        }
        return result
    }
}

// MARK: - Resolution from syntax only (pure)

/// TL §3.4: what `gikh scan` does without a build. Parses Mode A sources with swift-syntax and
/// lists the names a framework may declare; namespaces are `?` or `?.<Type>`. Pure.
public struct SyntacticResolution: FrameworkSymbolResolver {
    /// The project's Mode A sources; `file` labels are paths relative to the project.
    public var sources: [SourceText]

    public init(sources: [SourceText]) {
        self.sources = sources
    }

    public func resolve() throws(ToolingError) -> SymbolResolution {
        SymbolResolution(precision: .syntactic, symbols: SyntacticScanner.resolve(sources))
    }
}
