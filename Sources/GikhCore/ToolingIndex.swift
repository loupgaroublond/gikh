// Internal: the index dump format, the index store reader and locator, the symbol graph reader and
// index resolution (docs/tooling.md §3.2–§3.3, cited as TL §N). The public API is in
// SymbolResolution.swift.

import Foundation

// MARK: - Text helpers

enum ToolingText {
    /// `text` split at every `separator` scalar (empty pieces kept). Scalar-level, so that a
    /// combining mark after a separator never merges with it.
    static func split(_ text: String, on separator: Unicode.Scalar) -> [String] {
        var pieces: [String] = []
        var current = String.UnicodeScalarView()
        for scalar in text.unicodeScalars {
            if scalar == separator {
                pieces.append(String(current))
                current = String.UnicodeScalarView()
            } else {
                current.append(scalar)
            }
        }
        pieces.append(String(current))
        return pieces
    }

    /// Splits at the first `separator` scalar; nil if there is none.
    static func splitOnce(_ text: String, on separator: Unicode.Scalar) -> (String, String)? {
        let scalars = Array(text.unicodeScalars)
        guard let index = scalars.firstIndex(of: separator) else { return nil }
        return (HebrewText.string(scalars[..<index]), HebrewText.string(scalars[(index + 1)...]))
    }

    /// A non-empty run of ASCII digits as an integer.
    static func decimal(_ text: String) -> UInt64? {
        guard !text.isEmpty, text.unicodeScalars.allSatisfy(HebrewText.isASCIIDigit) else { return nil }
        return UInt64(text)
    }

    /// `[A-Za-z_][A-Za-z0-9_]*`.
    static func isIdentifier(_ text: String) -> Bool { SignatureGrammar.isASCIIIdentifier(text) }

    /// The base name of a signature text: everything before the first `(`.
    static func baseName(_ text: String) -> String {
        guard let (base, _) = splitOnce(text, on: "(") else { return text }
        return base
    }

    /// Pads `text` with spaces on the right to `width` Unicode scalars.
    static func padded(_ text: String, _ width: Int) -> String {
        let count = text.unicodeScalars.count
        return count >= width ? text : text + String(repeating: " ", count: width - count)
    }

    /// Removes trailing spaces.
    static func trimmingTrailingSpaces(_ text: String) -> String {
        var scalars = Array(text.unicodeScalars)
        while scalars.last == " " { scalars.removeLast() }
        return HebrewText.string(scalars[...])
    }

    /// Rows of cells: the first `padded` columns padded to their widest value over all rows,
    /// columns joined by two spaces, trailing spaces removed (TL §3.6.1, §4.4).
    static func table(_ rows: [[String]], padded paddedColumns: Int) -> [String] {
        var widths = [Int](repeating: 0, count: paddedColumns)
        for row in rows {
            for column in 0..<paddedColumns { widths[column] = max(widths[column], row[column].unicodeScalars.count) }
        }
        return rows.map { row in
            let cells = (0..<row.count).map { column in
                column < paddedColumns ? padded(row[column], widths[column]) : row[column]
            }
            return trimmingTrailingSpaces(cells.joined(separator: "  "))
        }
    }
}

// MARK: - The index dump (TL §3.2.3)

enum IndexDumpCodec {
    static func parse(_ text: String) throws(ToolingError) -> [IndexOccurrence] {
        let lines = ToolingText.split(text, on: "\n")
        guard let first = lines.first, BibliotekRules.sameScalars(first, IndexDump.header) else {
            throw .malformedIndexDump(line: 1, reason: "the first line is not '\(IndexDump.header)'")
        }
        var occurrences: [IndexOccurrence] = []
        for (index, line) in lines.enumerated().dropFirst() {
            let number = index + 1
            if line.isEmpty {
                if index == lines.count - 1 { break }
                throw .malformedIndexDump(line: number, reason: "an empty line")
            }
            let fields = ToolingText.split(line, on: "\t")
            guard fields.count == 10 else {
                throw .malformedIndexDump(line: number, reason: "\(fields.count) fields, expected 10")
            }
            func integer(_ field: Int, _ name: String) throws(ToolingError) -> UInt64 {
                guard let value = ToolingText.decimal(fields[field]) else {
                    throw .malformedIndexDump(line: number, reason: "\(name) '\(fields[field])' is not a decimal integer")
                }
                return value
            }
            let lineValue = try integer(2, "line")
            let column = try integer(3, "column")
            let roles = try integer(4, "roles")
            let kind = try integer(5, "kind")
            let subkind = try integer(6, "subkind")
            var relations: [IndexRelation] = []
            if !fields[9].isEmpty {
                for item in ToolingText.split(fields[9], on: ";") {
                    guard let (rolesText, usr) = ToolingText.splitOnce(item, on: ":"),
                        let relationRoles = ToolingText.decimal(rolesText)
                    else {
                        throw .malformedIndexDump(line: number, reason: "relation '\(item)' is not <roles>:<usr>")
                    }
                    relations.append(IndexRelation(roles: IndexRoles(rawValue: relationRoles), usr: usr))
                }
            }
            occurrences.append(
                IndexOccurrence(
                    module: fields[0], file: fields[1], line: Int(lineValue), column: Int(column),
                    roles: IndexRoles(rawValue: roles), kind: kind, subkind: subkind, name: fields[7], usr: fields[8],
                    relations: relations))
        }
        return occurrences
    }

    static func text(of occurrences: [IndexOccurrence]) -> String {
        var out = IndexDump.header + "\n"
        for o in occurrences {
            let relations = o.relations.map { "\($0.roles.rawValue):\($0.usr)" }.joined(separator: ";")
            let fields: [String] = [
                o.module, o.file, String(o.line), String(o.column), String(o.roles.rawValue), String(o.kind),
                String(o.subkind), o.name, o.usr, relations,
            ]
            out += fields.joined(separator: "\t") + "\n"
        }
        return out
    }
}

// MARK: - Finding and reading the store (TL §3.2.1, §3.2.2)

enum IndexStoreLocator {
    private static func isStore(_ path: String) -> Bool {
        var isDirectory: ObjCBool = false
        let fm = FileManager.default
        return fm.fileExists(atPath: path + "/v5/units", isDirectory: &isDirectory) && isDirectory.boolValue
            && fm.fileExists(atPath: path + "/v5/records", isDirectory: &isDirectory) && isDirectory.boolValue
    }

    private static func trimmed(_ path: String) -> String {
        var path = path
        while path.count > 1, path.hasSuffix("/") { path.removeLast() }
        return path
    }

    static func locate(in directory: String) throws(ToolingError) -> String {
        let root = trimmed(directory)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: root, isDirectory: &isDirectory), isDirectory.boolValue else {
            throw .noIndexStore(directory: directory)
        }
        if isStore(root) { return root }
        var found: [String] = []
        var level: [String] = [root]
        for _ in 1...6 {
            var next: [String] = []
            for parent in level {
                guard let names = try? FileManager.default.contentsOfDirectory(atPath: parent) else { continue }
                for name in names.sorted(by: BibliotekRules.scalarLess) {
                    let path = parent + "/" + name
                    var isDir: ObjCBool = false
                    guard FileManager.default.fileExists(atPath: path, isDirectory: &isDir), isDir.boolValue else { continue }
                    if let attributes = try? FileManager.default.attributesOfItem(atPath: path),
                        attributes[.type] as? FileAttributeType == .typeSymbolicLink
                    {
                        continue
                    }
                    if isStore(path) {
                        found.append(path)
                    } else {
                        next.append(path)
                    }
                }
            }
            level = next
        }
        switch found.count {
        case 0: throw .noIndexStore(directory: directory)
        case 1: return found[0]
        default: throw .severalIndexStores(directory: directory, candidates: found)
        }
    }

    /// The prefixes a file inside `root` may be recorded with: `root` as given and its real path
    /// (a temporary directory under `/var` is recorded as `/private/var`), each ending in `/`.
    static func rootPrefixes(_ root: String) -> [String] {
        let given = trimmed(root)
        var prefixes = [given == "/" ? "/" : given + "/"]
        let real = URL(fileURLWithPath: given).resolvingSymlinksInPath().path
        if real != given { prefixes.append(real + "/") }
        if given.hasPrefix("/private/") {
            prefixes.append(String(given.dropFirst("/private".count)) + "/")
        } else if given.hasPrefix("/var/") || given.hasPrefix("/tmp/") {
            prefixes.append("/private" + given + "/")
        }
        return prefixes
    }

    /// `path` relative to `root` when inside it, otherwise unchanged.
    static func relative(_ path: String, prefixes: [String]) -> String {
        for prefix in prefixes where path.hasPrefix(prefix) {
            return String(path.dropFirst(prefix.count))
        }
        return path
    }

    private static func toolingError(_ error: IndexStoreReadError, storePath: String) -> ToolingError {
        switch error {
        case .libraryUnavailable(let path, let detail): .indexStoreLibraryUnavailable(path: path ?? detail)
        case .storeUnreadable: .noIndexStore(directory: storePath)
        }
    }

    /// The main files of the store's non-system units, relative to `root` when inside it.
    static func unitFiles(storePath: String, root: String) throws(ToolingError) -> Set<String> {
        let prefixes = rootPrefixes(root)
        do {
            return Set(try IndexStoreLibrary.unitMainFiles(storePath: storePath).map { relative($0, prefixes: prefixes) })
        } catch {
            throw toolingError(error, storePath: storePath)
        }
    }

    static func occurrences(storePath: String, root: String) throws(ToolingError) -> [IndexOccurrence] {
        let raw: [RawIndexOccurrence]
        do {
            raw = try IndexStoreLibrary.occurrences(storePath: storePath, includeSystemUnits: false, deduplicateRecords: false)
        } catch {
            throw toolingError(error, storePath: storePath)
        }
        let prefixes = rootPrefixes(root)
        return raw.map { r in
            IndexOccurrence(
                module: r.module, file: relative(r.file, prefixes: prefixes), line: r.line, column: r.column,
                roles: IndexRoles(rawValue: r.roles), kind: r.kind, subkind: r.subkind, name: r.name, usr: r.usr,
                relations: r.relations.map { IndexRelation(roles: IndexRoles(rawValue: $0.roles), usr: $0.usr) })
        }
    }
}

// MARK: - Symbol graphs (TL §3.3 step 3)

enum SymbolGraphReader {
    static func pathKey(_ module: String, _ path: [String]) -> String {
        ([module] + path).joined(separator: "\u{0}")
    }

    static func add(_ graph: SourceText, to table: inout SymbolGraphTable) throws(ToolingError) {
        let object: Any
        do {
            object = try JSONSerialization.jsonObject(with: Data(graph.text.utf8))
        } catch {
            throw .malformedSymbolGraph(file: graph.file, reason: "not JSON: \(error.localizedDescription)")
        }
        guard let root = object as? [String: Any], let module = (root["module"] as? [String: Any])?["name"] as? String,
            let symbols = root["symbols"] as? [[String: Any]]
        else {
            throw .malformedSymbolGraph(file: graph.file, reason: "no module.name or no symbols list")
        }
        for symbol in symbols {
            guard let usr = (symbol["identifier"] as? [String: Any])?["precise"] as? String,
                let kind = (symbol["kind"] as? [String: Any])?["identifier"] as? String,
                let path = symbol["pathComponents"] as? [String], !path.isEmpty
            else {
                throw .malformedSymbolGraph(file: graph.file, reason: "a symbol without identifier, kind or pathComponents")
            }
            guard table.symbols[usr] == nil else { continue }
            let extended = (symbol["swiftExtension"] as? [String: Any])?["extendedModule"] as? String
            let entry = GraphSymbol(
                module: module, extendedModule: extended, pathComponents: path, kindIdentifier: kind, isRequirement: false)
            table.symbols[usr] = entry
            let pathKey = pathKey(module, path)
            if table.byPath[pathKey] == nil { table.byPath[pathKey] = entry }
            if usr.hasPrefix("c:"), path.count == 1, table.clangTypes[path[0]] == nil {
                table.clangTypes[path[0]] = entry
            }
        }
        for relationship in root["relationships"] as? [[String: Any]] ?? [] {
            guard let kind = relationship["kind"] as? String, kind == "requirementOf" || kind == "optionalRequirementOf",
                let source = relationship["source"] as? String
            else { continue }
            table.requirementUSRs.insert(source)
        }
    }
}

// MARK: - Index resolution (TL §3.3)

/// One use before resolution: a symbol USR (or a synthesized requirement), with its context.
struct IndexUse {
    enum Context { case reference, implements, synthesized }
    var usr: String
    var name: String
    var kind: UInt64
    var context: Context
    var file: String
    var line: Int
    /// For a symbol the table may not know (implementation choice, docs/tooling.md §9): the types
    /// the index records at the same position (an initializer call `NSRange(…)` records `NSRange`),
    /// then the receiver type (`receivedBy` relation).
    var hostTypes: [String] = []
}

enum IndexResolver {
    /// TL §3.3 step 1d.
    static let synthesized: [String: (type: String, signature: String, kind: ScanKind)] = [
        "allCases": ("CaseIterable", "allCases", .variable),
        "rawValue": ("RawRepresentable", "rawValue", .variable),
        "init(rawValue:)": ("RawRepresentable", "init(rawValue:)", .initializer),
        "hash(into:)": ("Hashable", "hash(into:)", .function),
        "encode(to:)": ("Encodable", "encode(to:)", .function),
        "init(from:)": ("Decodable", "init(from:)", .initializer),
    ]

    /// TL §3.3 step 2.
    static func scanKind(indexKind: UInt64) -> ScanKind? {
        switch indexKind {
        case 5, 6, 7, 8, 11: return .type
        case 12, 16, 17, 18: return .function
        case 13, 19, 20, 21: return .variable
        case 22: return .initializer
        case 15: return .enumCase
        case 4: return .macro
        default: return nil
        }
    }

    /// TL §3.3 step 4.
    static func scanKind(graphKind: String) -> ScanKind? {
        switch graphKind {
        case "swift.struct", "swift.class", "swift.enum", "swift.protocol", "swift.typealias", "swift.associatedtype",
            "swift.actor":
            return .type
        case "swift.func", "swift.method", "swift.type.method": return .function
        case "swift.property", "swift.type.property", "swift.var": return .variable
        case "swift.init": return .initializer
        case "swift.subscript", "swift.type.subscript": return .subscript
        case "swift.enum.case": return .enumCase
        case "swift.macro": return .macro
        default: return nil
        }
    }

    /// `getter:path`, `setter:x`: letters, then `:`.
    static func isAccessorName(_ name: String) -> Bool {
        var sawLetter = false
        for scalar in name.unicodeScalars {
            if HebrewText.isASCIILetter(scalar) {
                sawLetter = true
            } else {
                return sawLetter && scalar == ":"
            }
        }
        return false
    }

    /// TL §3.3 step 1. Identical occurrences recorded by several units count once.
    static func uses(
        occurrences: [IndexOccurrence], isProjectFile: (String) -> Bool, excludedUSRs: Set<String>
    ) -> [IndexUse] {
        let declared = IndexResolution.declaredUSRs(in: occurrences, isProjectFile: isProjectFile)
        struct Key: Hashable {
            var file: String, line: Int, column: Int, roles: UInt64, usr: String, name: String
        }
        var seen: Set<Key> = []
        var result: [IndexUse] = []
        struct Position: Hashable { var file: String, line: Int, column: Int }
        var typesAt: [Position: [String]] = [:]
        for o in occurrences where o.roles.contains(.reference) && scanKind(indexKind: o.kind) == .type {
            typesAt[Position(file: o.file, line: o.line, column: o.column), default: []].append(o.usr)
        }
        for o in occurrences {
            guard isProjectFile(o.file), !o.roles.contains(.implicit) else { continue }
            guard
                seen.insert(Key(file: o.file, line: o.line, column: o.column, roles: o.roles.rawValue, usr: o.usr, name: o.name))
                    .inserted
            else { continue }
            let declares = !o.roles.isDisjoint(with: [.declaration, .definition])
            if o.roles.contains(.reference) && !declares {
                if excludedUSRs.contains(o.usr) {
                    if !declared.contains(o.usr), synthesized[o.name] != nil {
                        result.append(
                            IndexUse(usr: o.usr, name: o.name, kind: o.kind, context: .synthesized, file: o.file, line: o.line))
                    }
                    continue
                }
                if o.kind == 1 || o.kind == 25 || o.subkind == 1013 || isAccessorName(o.name) { continue }
                // An instance property referenced with neither `read` nor `write` is an argument
                // label of a memberwise initializer call (`CGPoint(x:y:)`), not a use of the
                // property (D-0072 item 4, task 0116 F5; measured in the W08R tests report §1).
                if o.kind == 19, o.roles.isDisjoint(with: [.read, .write]) { continue }
                var hosts = o.kind == 22 ? typesAt[Position(file: o.file, line: o.line, column: o.column)] ?? [] : []
                hosts += o.relations.filter { $0.roles.contains(.receivedBy) }.map(\.usr)
                result.append(
                    IndexUse(
                        usr: o.usr, name: o.name, kind: o.kind, context: .reference, file: o.file, line: o.line,
                        hostTypes: hosts))
            }
            if declares {
                for relation in o.relations where relation.roles.contains(.overrideOf) && !excludedUSRs.contains(relation.usr) {
                    result.append(
                        IndexUse(usr: relation.usr, name: o.name, kind: o.kind, context: .implements, file: o.file, line: o.line))
                }
            }
        }
        return result
    }

    /// The modules TL §3.3 step 3c extracts on demand: from each unknown `s:<n><identifier>…` USR
    /// of a use, the identifier, unless it is in `known`.
    static func missingModules(uses: [IndexUse], table: SymbolGraphTable, known: Set<String>) -> [String] {
        var result: [String] = []
        for use in uses where use.context != .synthesized && table.symbol(usr: use.usr) == nil {
            guard let module = mangledModule(use.usr), !known.contains(module), !result.contains(module) else { continue }
            result.append(module)
        }
        return result
    }

    /// `s:7Symbols…` → `Symbols`; nil when the USR does not start with a length and an identifier.
    static func mangledModule(_ usr: String) -> String? {
        let scalars = Array(usr.unicodeScalars)
        guard scalars.count > 2, scalars[0] == "s", scalars[1] == ":" else { return nil }
        var i = 2
        var length = 0
        while i < scalars.count, HebrewText.isASCIIDigit(scalars[i]) {
            length = length * 10 + Int(scalars[i].value - 48)
            i += 1
            if length > 200 { return nil }
        }
        guard i > 2, length > 0, i + length <= scalars.count else { return nil }
        let identifier = HebrewText.string(scalars[i..<(i + length)])
        return ToolingText.isIdentifier(identifier) ? identifier : nil
    }

    struct Row {
        var group: String?
        var module: String
        var namespace: String
        var signature: String
        var kind: ScanKind
        var contexts: Set<SymbolUseContext> = []
        var uses: [SymbolUse] = []
        var unresolved: Bool
    }

    /// TL §3.3 steps 2–5 for one use: nil if the symbol is dropped.
    static func place(_ use: IndexUse, table: SymbolGraphTable, config: BibliotekConfig) -> Row? {
        func prefix(_ home: String) -> (group: String?, prefix: String) {
            let group = config.group(ofModule: home)?.english
            return (group, group ?? home)
        }
        if use.context == .synthesized, let synthesized = synthesized[use.name] {
            let (group, p) = prefix("Swift")
            return Row(
                group: group, module: "Swift", namespace: p + "." + synthesized.type, signature: synthesized.signature,
                kind: synthesized.kind, unresolved: false)
        }
        if let symbol = table.symbol(usr: use.usr) {
            guard let kind = scanKind(graphKind: symbol.kindIdentifier), let last = symbol.pathComponents.last else {
                return nil
            }
            guard isNameSignature(last) else { return nil }
            let home = table.homeModule(of: symbol)
            let (group, p) = prefix(home)
            let namespace: String
            if kind == .macro {
                namespace = MacroSelectorDictionary.macroNamespace.path
            } else if symbol.pathComponents.count > 1 {
                namespace = p + "." + symbol.pathComponents.dropLast().joined(separator: ".")
            } else {
                namespace = p
            }
            return Row(group: group, module: home, namespace: namespace, signature: last, kind: kind, unresolved: false)
        }
        guard let kind = scanKind(indexKind: use.kind), isNameSignature(use.name) else { return nil }
        if let clangName = importedCTypeName(use.usr), let type = table.clangType(named: clangName) {
            let (group, p) = prefix(type.module)
            return Row(
                group: group, module: type.module, namespace: p + "." + clangName, signature: use.name, kind: kind,
                unresolved: false)
        }
        for host in use.hostTypes {
            guard let type = table.symbol(usr: host), scanKind(graphKind: type.kindIdentifier) == .type else { continue }
            let (group, p) = prefix(table.homeModule(of: type))
            return Row(
                group: group, module: table.homeModule(of: type),
                namespace: p + "." + type.pathComponents.joined(separator: "."), signature: use.name, kind: kind,
                unresolved: false)
        }
        return Row(group: nil, module: "?", namespace: "?", signature: use.name, kind: kind, unresolved: true)
    }

    /// A signature text whose base name is an identifier (or empty: `init`), and that parses.
    static func isNameSignature(_ text: String) -> Bool {
        let base = ToolingText.baseName(text)
        guard base.isEmpty || ToolingText.isIdentifier(base) else { return false }
        return (try? Signature(parsing: text)) != nil
    }

    /// `s:So7CGPointV…` → `CGPoint`.
    static func importedCTypeName(_ usr: String) -> String? {
        guard usr.hasPrefix("s:So") else { return nil }
        let scalars = Array(usr.unicodeScalars.dropFirst(4))
        var i = 0
        var length = 0
        while i < scalars.count, HebrewText.isASCIIDigit(scalars[i]) {
            length = length * 10 + Int(scalars[i].value - 48)
            i += 1
            if length > 200 { return nil }
        }
        guard i > 0, length > 0, i + length <= scalars.count else { return nil }
        return HebrewText.string(scalars[i..<(i + length)])
    }

    static func aggregate(
        uses: [IndexUse], table: SymbolGraphTable, config: BibliotekConfig, fileLabel: (String) -> String = { $0 },
        lineOffset: Int = 0
    ) -> [ResolvedSymbol] {
        var rows: [String: Row] = [:]
        var order: [String] = []
        for use in uses {
            guard var row = place(use, table: table, config: config) else { continue }
            let key = row.namespace + "\u{0}" + row.signature + "\u{0}" + row.kind.rawValue
            if let existing = rows[key] { row = existing } else { order.append(key) }
            switch use.context {
            case .reference: break
            case .synthesized: row.contexts.insert(.requirement)
            case .implements:
                let requirement = table.symbol(usr: use.usr)?.isRequirement ?? true
                row.contexts.insert(requirement ? .requirement : .override)
            }
            row.uses.append(SymbolUse(file: fileLabel(use.file), line: use.line + lineOffset))
            rows[key] = row
        }
        let symbols = order.compactMap { rows[$0] }.map { row in
            ResolvedSymbol(
                group: row.group, module: row.module, namespace: Namespace(row.namespace),
                english: (try? Signature(parsing: row.signature)) ?? Signature(baseName: row.signature, argumentLabels: nil),
                kind: row.kind, contexts: row.contexts, uses: row.uses.sorted(), unresolved: row.unresolved)
        }
        return ResolvedOrder.sorted(symbols)
    }

    static func resolve(
        occurrences: [IndexOccurrence], isProjectFile: (String) -> Bool, excludedUSRs: Set<String>,
        table: SymbolGraphTable, config: BibliotekConfig
    ) -> [ResolvedSymbol] {
        aggregate(
            uses: uses(occurrences: occurrences, isProjectFile: isProjectFile, excludedUSRs: excludedUSRs), table: table,
            config: config)
    }
}

enum ResolvedOrder {
    /// TL §3.5.4: group label, namespace, signature text, kind, all by Unicode scalars.
    static func less(_ a: ResolvedSymbol, _ b: ResolvedSymbol, byGroup: Bool = true) -> Bool {
        var keys: [(String, String)] = []
        if byGroup { keys.append((ScanReport.groupLabel(of: a), ScanReport.groupLabel(of: b))) }
        keys += [(a.namespace.path, b.namespace.path), (a.english.text, b.english.text), (a.kind.rawValue, b.kind.rawValue)]
        for (x, y) in keys where !BibliotekRules.sameScalars(x, y) {
            return BibliotekRules.scalarLess(x, y)
        }
        return false
    }

    static func sorted(_ symbols: [ResolvedSymbol], byGroup: Bool = true) -> [ResolvedSymbol] {
        symbols.sorted { less($0, $1, byGroup: byGroup) }
    }
}

extension IndexResolution {
    /// The modules TL §3.3 step 3c extracts on demand for `occurrences`: the module identifier of
    /// each `s:<n><identifier>…` USR used by the project that `table` does not know, leaving out
    /// `known` (the project's modules and the modules already extracted), in order of first use.
    public static func modulesToExtract(
        occurrences: [IndexOccurrence], isProjectFile: (String) -> Bool, excludedUSRs: Set<String>,
        table: SymbolGraphTable, known: Set<String>
    ) -> [String] {
        IndexResolver.missingModules(
            uses: IndexResolver.uses(occurrences: occurrences, isProjectFile: isProjectFile, excludedUSRs: excludedUSRs),
            table: table, known: known)
    }

    /// The project symbols of TL §3.3 ("Project symbols"): the USRs declared in a project file, plus
    /// every USR (relation USRs too) that starts with `s:` + the length + the name of the module of
    /// a project file's unit, for ASCII module names.
    public static func projectUSRs(in occurrences: [IndexOccurrence], isProjectFile: (String) -> Bool) -> Set<String> {
        var result = declaredUSRs(in: occurrences, isProjectFile: isProjectFile)
        var modules: Set<String> = []
        for o in occurrences where isProjectFile(o.file) { modules.insert(o.module) }
        let prefixes = modules.filter { $0.unicodeScalars.allSatisfy(\.isASCII) }.map { "s:\($0.utf8.count)\($0)" }
        guard !prefixes.isEmpty else { return result }
        for o in occurrences {
            for usr in [o.usr] + o.relations.map(\.usr) where prefixes.contains(where: { usr.hasPrefix($0) }) {
                result.insert(usr)
            }
        }
        return result
    }
}

/// Paths recorded by a build, relative to a directory (TL §3.2.1, §4.2), for the CLI.
public enum IndexStorePaths {
    /// The prefixes a path inside `root` may be recorded with (`root` as given and its real path,
    /// `/var/…` and `/private/var/…`), each ending in `/`.
    public static func prefixes(of root: String) -> [String] { IndexStoreLocator.rootPrefixes(root) }

    /// `path` relative to the root whose `prefixes` are given, or `path` unchanged when outside it.
    public static func relative(_ path: String, prefixes: [String]) -> String {
        IndexStoreLocator.relative(path, prefixes: prefixes)
    }
}
