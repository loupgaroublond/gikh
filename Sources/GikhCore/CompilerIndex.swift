// W06: reading the compiler's index store (design doc, "A↔B": "Gikh resolves it with the
// compiler's index, which records which declaration each occurrence refers to").
// Specification: docs/a-to-b.md §6.3 (cited as AB). Tests: docs/w06-test-plan.md.
//
// libIndexStore's C API is called through `dlopen`/`dlsym` (no link-time dependency, no unsafe
// flags; a package with unsafe flags cannot be a dependency of the example apps): the C target
// `CIndexStore` and the shared reader in IndexStoreLibrary.swift (task 0079), which W08 reuses.

import Foundation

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

    /// Indices into `occurrences`: non-implicit ones by (file, line, column), and the first
    /// definition or declaration of each USR.
    private let byPosition: [PositionKey: [Int]]
    private let definitionByUSR: [String: Int]

    private struct PositionKey: Hashable {
        var file: [Unicode.Scalar]
        var line: Int
        var column: Int
    }

    private static let implicitRole: UInt64 = 1 << 8
    private static let definitionRoles: UInt64 = 0b11
    private static let callRole: UInt64 = 1 << 5
    private static let childOfRole: UInt64 = 1 << 9

    public init(occurrences: [CompilerIndexOccurrence]) {
        self.occurrences = occurrences
        var byPosition: [PositionKey: [Int]] = [:]
        var definitionByUSR: [String: Int] = [:]
        for (index, occurrence) in occurrences.enumerated() {
            if occurrence.roles & Self.implicitRole == 0 {
                byPosition[
                    PositionKey(file: Array(occurrence.file.unicodeScalars), line: occurrence.line, column: occurrence.column),
                    default: []
                ].append(index)
            }
            if occurrence.roles & Self.definitionRoles != 0, definitionByUSR[occurrence.usr] == nil {
                definitionByUSR[occurrence.usr] = index
            }
        }
        self.byPosition = byPosition
        self.definitionByUSR = definitionByUSR
    }

    /// Reads the store at `storePath` (the directory that contains `v5`: SwiftPM 6.4's
    /// `.build/out`, Xcode's `<DerivedData>/Index.noindex/DataStore`, or a `-index-store-path`).
    /// Records of units whose module is `Swift`, `_Concurrency` or another SDK module are read
    /// too (definitions of framework symbols live there).
    public static func load(storePath: String) throws(CompilerIndexError) -> CompilerIndex {
        let raw: [RawIndexOccurrence]
        do {
            raw = try IndexStoreLibrary.occurrences(storePath: storePath, includeSystemUnits: true, deduplicateRecords: true)
        } catch {
            switch error {
            case .libraryUnavailable(let path, let detail):
                throw .libraryNotFound(detail: path.map { "\($0): \(detail)" } ?? detail)
            case .storeUnreadable(let path, let message):
                throw .storeUnreadable(path: path, message: message)
            }
        }
        return CompilerIndex(
            occurrences: raw.map { occurrence in
                CompilerIndexOccurrence(
                    file: occurrence.file, module: occurrence.module, line: occurrence.line, column: occurrence.column,
                    roles: occurrence.roles, usr: occurrence.usr, name: occurrence.name, kind: Int(occurrence.kind),
                    childOf: occurrence.relations.filter { $0.roles & childOfRole != 0 }.map(\.usr))
            })
    }

    /// `libIndexStore.dylib` of the active toolchain: `$(xcrun --find swift)/../../lib/libIndexStore.dylib`.
    public static func libraryPath() -> String? {
        IndexStoreLibrary.defaultLibraryPath()
    }

    /// The Mode C files in the store whose `.gikhmap` (next to the file,
    /// `SourceMap.fileName(forSwiftFile:)`) names `gikhPath`, with their parsed maps.
    /// Empty when there is none or a map cannot be read.
    ///
    /// The map's `gikh` path matches when it has exactly the scalars of `gikhPath`, or when both
    /// name the same existing file once symbolic links are resolved (`/var` and `/private/var`).
    public func modeCFiles(forGikhPath gikhPath: String) -> [(swiftPath: String, map: SourceMap)] {
        var files: [String] = []
        var seen = Set<[Unicode.Scalar]>()
        for occurrence in occurrences where seen.insert(Array(occurrence.file.unicodeScalars)).inserted {
            files.append(occurrence.file)
        }
        let resolvedGikhPath = Self.resolved(gikhPath)
        var result: [(swiftPath: String, map: SourceMap)] = []
        for file in files where file.hasSuffix(".swift") {
            let url = URL(fileURLWithPath: file)
            let mapURL = url.deletingLastPathComponent().appendingPathComponent(SourceMap.fileName(forSwiftFile: url.lastPathComponent))
            guard let data = FileManager.default.contents(atPath: mapURL.path),
                let text = String(validating: data, as: UTF8.self),
                let map = try? SourceMap.parse(text)
            else { continue }
            if HebrewText.sameScalars(map.gikhPath, gikhPath)
                || (resolvedGikhPath != nil && HebrewText.sameScalars(Self.resolved(map.gikhPath) ?? "", resolvedGikhPath!))
            {
                result.append((file, map))
            }
        }
        return result
    }

    /// The path with symbolic links resolved, if the file exists.
    private static func resolved(_ path: String) -> String? {
        guard FileManager.default.fileExists(atPath: path) else { return nil }
        return URL(fileURLWithPath: path).resolvingSymlinksInPath().standardizedFileURL.path
    }

    /// The non-implicit occurrence that starts at (`line`, `column`) of `file`, preferring one
    /// with the call role; nil if there is none.
    public func occurrence(file: String, line: Int, column: Int) -> CompilerIndexOccurrence? {
        guard let indices = byPosition[PositionKey(file: Array(file.unicodeScalars), line: line, column: column)] else {
            return nil
        }
        let found = indices.map { occurrences[$0] }
        return found.first { $0.roles & Self.callRole != 0 } ?? found.first
    }

    /// The first occurrence of `usr` with the definition or declaration role, or nil.
    public func definition(usr: String) -> CompilerIndexOccurrence? {
        definitionByUSR[usr].map { occurrences[$0] }
    }
}
