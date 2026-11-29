// W06 skeleton: reading the compiler's index store (design doc, "A↔B": "Gikh resolves it with the
// compiler's index, which records which declaration each occurrence refers to").
// Specification: docs/a-to-b.md §6.3 (cited as AB). Tests: docs/w06-test-plan.md.
//
// The implementation calls libIndexStore's C API through `dlopen`/`dlsym` (no link-time
// dependency, no unsafe flags; a package with unsafe flags cannot be a dependency of the example
// apps). The C declarations live in a new header-only C target `CIndexStore` (AB §6.3.1, a change
// to Package.swift the implementer makes).

/// Why an index store could not be read.
public enum CompilerIndexError: Error, Hashable, Sendable {
    /// `libIndexStore.dylib` was not found or could not be loaded; `detail` says where it looked.
    case libraryNotFound(detail: String)
    /// `indexstore_store_create` failed (no `v5` directory at that path, or an unreadable store).
    case storeUnreadable(path: String, message: String)
}

/// One symbol occurrence from the index store, as libIndexStore reports it.
public struct CompilerIndexOccurrence: Hashable, Sendable {
    /// The source file of the record: for a Gikh build, the Mode C file in the plugin work
    /// directory (the index ignores `#sourceLocation`).
    public var file: String
    /// The unit's module name (for Gikh modules, the compiled name: `_יסוד`).
    public var module: String
    /// Physical line in `file`, 1-based.
    public var line: Int
    /// UTF-8 byte column in `file`, 1-based (the source map's `swiftColumn` unit).
    public var column: Int
    /// libIndexStore's role bits (declaration 1, definition 2, reference 4, call 32, implicit 256,
    /// child-of relation 512, …).
    public var roles: UInt64
    /// The symbol's USR.
    public var usr: String
    /// The symbol's name with its argument labels as declared (`לאדן(פון:)`, `init(name:)`).
    public var name: String
    /// libIndexStore's symbol kind number (struct 6, extension 9, instance method 16, …).
    public var kind: Int
    /// The USRs of the symbols this occurrence is a child of (role bit 512), in store order.
    public var childOf: [String]

    public init(
        file: String, module: String, line: Int, column: Int, roles: UInt64, usr: String, name: String, kind: Int,
        childOf: [String]
    ) {
        self.file = file
        self.module = module
        self.line = line
        self.column = column
        self.roles = roles
        self.usr = usr
        self.name = name
        self.kind = kind
        self.childOf = childOf
    }
}

/// An index store, read once (AB §6.3).
public struct CompilerIndex: Sendable {

    /// Every occurrence of every record of every unit, in store order.
    public let occurrences: [CompilerIndexOccurrence]

    public init(occurrences: [CompilerIndexOccurrence]) {
        self.occurrences = occurrences
    }

    /// Reads the store at `storePath` (the directory that contains `v5`: SwiftPM 6.4's
    /// `.build/out`, Xcode's `<DerivedData>/Index.noindex/DataStore`, or a `-index-store-path`).
    /// Records of units whose module is `Swift`, `_Concurrency` or another SDK module are read
    /// too (definitions of framework symbols live there).
    public static func load(storePath: String) throws(CompilerIndexError) -> CompilerIndex {
        fatalError("unimplemented: W06")
    }

    /// `libIndexStore.dylib` of the active toolchain: `$(xcrun --find swift)/../../lib/libIndexStore.dylib`.
    public static func libraryPath() -> String? {
        fatalError("unimplemented: W06")
    }

    /// The Mode C files in the store whose `.gikhmap` (next to the file,
    /// `SourceMap.fileName(forSwiftFile:)`) names `gikhPath`, with their parsed maps.
    /// Empty when there is none or a map cannot be read.
    public func modeCFiles(forGikhPath gikhPath: String) -> [(swiftPath: String, map: SourceMap)] {
        fatalError("unimplemented: W06")
    }

    /// The non-implicit occurrence that starts at (`line`, `column`) of `file`, preferring one
    /// with the call role; nil if there is none.
    public func occurrence(file: String, line: Int, column: Int) -> CompilerIndexOccurrence? {
        fatalError("unimplemented: W06")
    }

    /// The first occurrence of `usr` with the definition or declaration role, or nil.
    public func definition(usr: String) -> CompilerIndexOccurrence? {
        fatalError("unimplemented: W06")
    }
}
