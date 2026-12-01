// Internal: the one reader of the compiler's index store (task 0079), on top of the C target
// `CIndexStore` (libIndexStore through dlopen). W06's `CompilerIndex` (docs/a-to-b.md §6.3) uses it
// now; W08's `IndexStoreReader` (docs/tooling.md §3.2.1) is meant to use it too, converting
// `RawIndexOccurrence` into its own `IndexOccurrence`.

import CIndexStore
import Foundation

/// One occurrence exactly as libIndexStore gives it, with the unit and record it came from.
struct RawIndexOccurrence: Sendable {
    /// The module name of the unit that recorded it.
    var module: String
    /// The record's source file path, as the compiler was given it (absolute).
    var file: String
    var line: Int
    /// UTF-8 byte column, 1-based.
    var column: Int
    var roles: UInt64
    var kind: UInt64
    var subkind: UInt64
    var name: String
    var usr: String
    var relations: [(roles: UInt64, usr: String)]
}

/// Why the store could not be read.
enum IndexStoreReadError: Error, Sendable {
    /// No library at `path` (or nil: the toolchain could not be located), or a symbol is missing.
    case libraryUnavailable(path: String?, detail: String)
    case storeUnreadable(path: String, message: String)
}

enum IndexStoreLibrary {

    /// `libIndexStore.dylib` of the active toolchain: `<dir of xcrun --find swift>/../lib/`.
    /// Nil when `xcrun` fails or the file does not exist.
    static func defaultLibraryPath() -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
        process.arguments = ["--find", "swift"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return nil
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0,
            let swift = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
            !swift.isEmpty
        else { return nil }
        let library = URL(fileURLWithPath: swift).deletingLastPathComponent()
            .appendingPathComponent("../lib/libIndexStore.dylib").standardizedFileURL.path
        return FileManager.default.fileExists(atPath: library) ? library : nil
    }

    /// The outcome of loading the library once per process (dlopen is not repeated).
    private static let loadResult: Result<String, IndexStoreReadError> = {
        guard let path = defaultLibraryPath() else {
            return .failure(.libraryUnavailable(path: nil, detail: "xcrun --find swift gave no toolchain with lib/libIndexStore.dylib"))
        }
        switch gis_load(path) {
        case 0: return .success(path)
        case 1: return .failure(.libraryUnavailable(path: path, detail: "dlopen failed"))
        default: return .failure(.libraryUnavailable(path: path, detail: "a libIndexStore function is missing"))
        }
    }()

    /// Loads the library (once). Throws if it is not available.
    static func load() throws(IndexStoreReadError) {
        if case .failure(let error) = loadResult { throw error }
    }

    /// Every occurrence of every record of the store at `storePath`.
    ///
    /// Units are visited in unit-name order (scalar order); with `includeSystemUnits` false, system
    /// units are skipped. Each unit's record dependencies are read in dependency order, every
    /// occurrence in record order. With `deduplicateRecords`, a record that several units depend on
    /// is read once (its first unit's module is the one given).
    static func occurrences(
        storePath: String, includeSystemUnits: Bool, deduplicateRecords: Bool
    ) throws(IndexStoreReadError) -> [RawIndexOccurrence] {
        let store = try open(storePath)
        defer { gis_store_dispose(store) }
        let unitNames = unitNames(of: store)

        var result: [RawIndexOccurrence] = []
        var seenRecords = Set<String>()
        for unitName in unitNames {
            guard let unit = gis_unit_reader_create(store, unitName) else { continue }
            defer { gis_unit_reader_dispose(unit) }
            if !includeSystemUnits, gis_unit_is_system(unit) { continue }
            let module = IndexStoreLibrary.string(gis_unit_module_name(unit))
            let records = Collector<(name: String, file: String)>()
            gis_unit_dependencies_apply(unit, Unmanaged.passUnretained(records).toOpaque()) { context, dependency in
                if gis_dependency_kind(dependency) == 2 {
                    Collector<(name: String, file: String)>.from(context).items.append(
                        (IndexStoreLibrary.string(gis_dependency_name(dependency)), IndexStoreLibrary.string(gis_dependency_filepath(dependency))))
                }
                return true
            }
            for record in records.items {
                if deduplicateRecords, !seenRecords.insert(record.name).inserted { continue }
                guard let reader = gis_record_reader_create(store, record.name) else { continue }
                defer { gis_record_reader_dispose(reader) }
                let collector = OccurrenceCollector(module: module, file: record.file)
                gis_record_occurrences_apply(reader, Unmanaged.passUnretained(collector).toOpaque()) { context, occurrence in
                    OccurrenceCollector.from(context).add(occurrence)
                    return true
                }
                result += collector.items
            }
        }
        return result
    }

    /// The main file of every non-system unit of the store at `storePath`, as the compiler was
    /// given it (absolute), units in unit-name order. A source file the compiler produced output
    /// for has a unit even when it holds no code (a unit without a record); a file that was only
    /// type-checked beside another has none (task 0130, D-0103).
    static func unitMainFiles(storePath: String) throws(IndexStoreReadError) -> [String] {
        let store = try open(storePath)
        defer { gis_store_dispose(store) }
        var result: [String] = []
        for unitName in unitNames(of: store) {
            guard let unit = gis_unit_reader_create(store, unitName) else { continue }
            defer { gis_unit_reader_dispose(unit) }
            if gis_unit_is_system(unit) { continue }
            result.append(IndexStoreLibrary.string(gis_unit_main_file(unit)))
        }
        return result
    }

    /// Loads the library and opens the store. The caller disposes of the store.
    private static func open(_ storePath: String) throws(IndexStoreReadError) -> gis_store {
        try load()
        var message = [CChar](repeating: 0, count: 1024)
        guard let store = gis_store_create(storePath, &message, message.count) else {
            let detail = String(decoding: message.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
            throw .storeUnreadable(path: storePath, message: detail.isEmpty ? "cannot open the index store" : detail)
        }
        return store
    }

    /// The store's unit names in scalar order.
    private static func unitNames(of store: gis_store) -> [String] {
        let units = Collector<String>()
        gis_store_units_apply(store, Unmanaged.passUnretained(units).toOpaque()) { context, name in
            Collector<String>.from(context).items.append(IndexStoreLibrary.string(name))
            return true
        }
        return units.items.sorted { $0.unicodeScalars.lexicographicallyPrecedes($1.unicodeScalars) }
    }

    // MARK: Callback contexts

    fileprivate static func string(_ reference: gis_string_ref) -> String {
        guard let data = reference.data, reference.length > 0 else { return "" }
        return String(decoding: UnsafeRawBufferPointer(start: data, count: reference.length), as: UTF8.self)
    }

    private final class Collector<Item> {
        var items: [Item] = []
        static func from(_ context: UnsafeMutableRawPointer?) -> Collector<Item> {
            Unmanaged<Collector<Item>>.fromOpaque(context!).takeUnretainedValue()
        }
    }

    private final class OccurrenceCollector {
        let module: String
        let file: String
        var items: [RawIndexOccurrence] = []
        var relations: [(roles: UInt64, usr: String)] = []

        init(module: String, file: String) {
            self.module = module
            self.file = file
        }

        static func from(_ context: UnsafeMutableRawPointer?) -> OccurrenceCollector {
            Unmanaged<OccurrenceCollector>.fromOpaque(context!).takeUnretainedValue()
        }

        func add(_ occurrence: gis_occurrence?) {
            let symbol = gis_occurrence_symbol(occurrence)
            var line: UInt32 = 0
            var column: UInt32 = 0
            gis_occurrence_line_col(occurrence, &line, &column)
            relations = []
            gis_occurrence_relations_apply(occurrence, Unmanaged.passUnretained(self).toOpaque()) { context, relation in
                let collector = OccurrenceCollector.from(context)
                collector.relations.append(
                    (gis_relation_roles(relation), IndexStoreLibrary.string(gis_symbol_usr(gis_relation_symbol(relation)))))
                return true
            }
            items.append(
                RawIndexOccurrence(
                    module: module, file: file, line: Int(line), column: Int(column),
                    roles: gis_occurrence_roles(occurrence), kind: gis_symbol_kind(symbol),
                    subkind: gis_symbol_subkind(symbol), name: IndexStoreLibrary.string(gis_symbol_name(symbol)),
                    usr: IndexStoreLibrary.string(gis_symbol_usr(symbol)), relations: relations))
        }
    }
}
