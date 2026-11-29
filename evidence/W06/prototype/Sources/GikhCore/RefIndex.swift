// W06 design scratch: reading the compiler's index store through libIndexStore (dlopen).

import CIndexStore
import Foundation

private nonisolated(unsafe) var libHandle: UnsafeMutableRawPointer? = nil
private func sym<T>(_ n: String, _ t: T.Type) -> T {
    if libHandle == nil {
        let dir = "/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib"
        libHandle = dlopen(dir + "/libIndexStore.dylib", RTLD_NOW)
    }
    return unsafeBitCast(dlsym(libHandle, "indexstore_" + n)!, to: T.self)
}
private func str(_ r: indexstore_string_ref_t) -> String {
    guard let d = r.data else { return "" }
    return String(decoding: UnsafeRawBufferPointer(start: d, count: r.length), as: UTF8.self)
}
private final class Box<T> { var v: T; init(_ v: T) { self.v = v } }

nonisolated(unsafe) private let create = sym("store_create", fn_store_create.self)
nonisolated(unsafe) private let unitsApply = sym("store_units_apply_f", fn_store_units_apply_f.self)
nonisolated(unsafe) private let unitCreate = sym("unit_reader_create", fn_unit_reader_create.self)
nonisolated(unsafe) private let unitModule = sym("unit_reader_get_module_name", fn_unit_reader_get_string.self)
nonisolated(unsafe) private let depsApply = sym("unit_reader_dependencies_apply_f", fn_unit_reader_dependencies_apply_f.self)
nonisolated(unsafe) private let depKind = sym("unit_dependency_get_kind", fn_unit_dependency_get_kind.self)
nonisolated(unsafe) private let depName = sym("unit_dependency_get_name", fn_unit_dependency_get_string.self)
nonisolated(unsafe) private let depPath = sym("unit_dependency_get_filepath", fn_unit_dependency_get_string.self)
nonisolated(unsafe) private let recordCreate = sym("record_reader_create", fn_record_reader_create.self)
nonisolated(unsafe) private let occApply = sym("record_reader_occurrences_apply_f", fn_record_reader_occurrences_apply_f.self)
nonisolated(unsafe) private let occSymbol = sym("occurrence_get_symbol", fn_occurrence_get_symbol.self)
nonisolated(unsafe) private let occRoles = sym("occurrence_get_roles", fn_occurrence_get_roles.self)
nonisolated(unsafe) private let occLineCol = sym("occurrence_get_line_col", fn_occurrence_get_line_col.self)
nonisolated(unsafe) private let relApply = sym("occurrence_relations_apply_f", fn_occurrence_relations_apply_f.self)
nonisolated(unsafe) private let relRoles = sym("symbol_relation_get_roles", fn_symbol_relation_get_roles.self)
nonisolated(unsafe) private let relSymbol = sym("symbol_relation_get_symbol", fn_symbol_relation_get_symbol.self)
nonisolated(unsafe) private let symUSR = sym("symbol_get_usr", fn_symbol_get_string.self)
nonisolated(unsafe) private let symName = sym("symbol_get_name", fn_symbol_get_string.self)
nonisolated(unsafe) private let symKind = sym("symbol_get_kind", fn_symbol_get_kind.self)

public struct RefOccurrence: Hashable {
    public var file: String
    public var module: String
    public var line: Int
    public var column: Int      // UTF-8 bytes, 1-based
    public var roles: UInt64
    public var usr: String
    public var name: String
    public var kind: Int32
    /// (relation roles, related symbol USR, related symbol name)
    public var relations: [RefRelation]
    public var isDefinition: Bool { roles & 0b11 != 0 }
    public var isImplicit: Bool { roles & (1 << 8) != 0 }
}
public struct RefRelation: Hashable { public var roles: UInt64; public var usr: String; public var name: String }

public struct RefIndex {
    public var occurrences: [RefOccurrence] = []

    public init(storePath: String) throws {
        var err: indexstore_error_t? = nil
        guard let store = create(storePath, &err) else { throw NSError(domain: "index", code: 1) }
        let units = Box<[String]>([])
        _ = unitsApply(store, 1, Unmanaged.passUnretained(units).toOpaque()) { ctx, name in
            Unmanaged<Box<[String]>>.fromOpaque(ctx!).takeUnretainedValue().v.append(str(name)); return true
        }
        var seen = Set<String>()
        for u in units.v {
            guard let ur = unitCreate(store, u, &err) else { continue }
            let module = str(unitModule(ur))
            let deps = Box<[(Int32, String, String)]>([])
            _ = depsApply(ur, Unmanaged.passUnretained(deps).toOpaque()) { ctx, d in
                Unmanaged<Box<[(Int32, String, String)]>>.fromOpaque(ctx!).takeUnretainedValue().v.append(
                    (depKind(d), str(depName(d)), str(depPath(d))))
                return true
            }
            for (kind, record, path) in deps.v where kind == 2 && seen.insert(record).inserted {
                guard let rr = recordCreate(store, record, &err) else { continue }
                // Context: (sym functions, file, module, output)
                final class Ctx {
                    var out: [RefOccurrence] = []
                    let file: String, module: String
                    var rels: [RefRelation] = []
                    init(file: String, module: String) { self.file = file; self.module = module }
                }
                let ctx = Ctx(file: path, module: module)
                _ = occApply(rr, Unmanaged.passUnretained(ctx).toOpaque()) { p, o in
                    let c = Unmanaged<Ctx>.fromOpaque(p!).takeUnretainedValue()
                    var l: UInt32 = 0, col: UInt32 = 0
                    occLineCol(o, &l, &col)
                    let s = occSymbol(o)
                    c.rels = []
                    _ = relApply(o, p) { p2, r in
                        let c2 = Unmanaged<Ctx>.fromOpaque(p2!).takeUnretainedValue()
                        let rs = relSymbol(r)
                        c2.rels.append(RefRelation(roles: relRoles(r), usr: str(symUSR(rs)), name: str(symName(rs))))
                        return true
                    }
                    c.out.append(RefOccurrence(file: c.file, module: c.module, line: Int(l), column: Int(col), roles: occRoles(o),
                                               usr: str(symUSR(s)), name: str(symName(s)), kind: symKind(s), relations: c.rels))
                    return true
                }
                occurrences += ctx.out
            }
        }
    }

    /// The first non-implicit occurrence that starts at (line, column) of `file`, preferring calls.
    public func occurrence(file: String, line: Int, column: Int) -> RefOccurrence? {
        let at = occurrences.filter { $0.file == file && $0.line == line && $0.column == column && !$0.isImplicit }
        return at.first { $0.roles & (1 << 5) != 0 } ?? at.first
    }

    public func definition(usr: String) -> RefOccurrence? {
        occurrences.first { $0.usr == usr && $0.isDefinition }
    }

    /// Container chain names, innermost first, following childOf (1<<9) relations of definitions.
    /// An extension (kind 9) is replaced by its extended type's definition (USR after "s:e:" … ).
    public func containerNames(of def: RefOccurrence) -> (module: String, names: [String]) {
        var names: [String] = []
        var current = def
        var module = def.module
        for _ in 0..<16 {
            guard let parent = current.relations.first(where: { $0.roles & (1 << 9) != 0 }),
                  let pdef = definition(usr: parent.usr) else { break }
            names.append(pdef.name)
            module = pdef.module
            current = pdef
        }
        return (module, names)
    }
}
