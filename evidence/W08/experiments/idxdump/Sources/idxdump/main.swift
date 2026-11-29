import CIndexStore
import Foundation
func s(_ r: gis_string_ref) -> String {
    guard let d = r.data else { return "" }
    return String(decoding: UnsafeRawBufferPointer(start: d, count: r.length), as: UTF8.self)
}
final class Box<T> { var v: T; init(_ v: T) { self.v = v } }
let args = CommandLine.arguments
guard gis_load(args[1]) == 0 else { fatalError("load") }
guard let store = gis_store_create(args[2]) else { fatalError("store") }
let root = args[3].hasSuffix("/") ? args[3] : args[3] + "/"
print("# index-dump 1")
let units = Box<[String]>([])
gis_store_units_apply(store, Unmanaged.passUnretained(units).toOpaque()) { c, n in
    Unmanaged<Box<[String]>>.fromOpaque(c!).takeUnretainedValue().v.append(s(n)); return true }
for unit in units.v {
    guard let r = gis_unit_reader_create(store, unit), !gis_unit_is_system(r), s(gis_unit_main_file(r)).hasPrefix(root) else { continue }
    let module = s(gis_unit_module_name(r))
    let deps = Box<[(String, String)]>([])
    gis_unit_dependencies_apply(r, Unmanaged.passUnretained(deps).toOpaque()) { c, d in
        if gis_dependency_kind(d) == 2 { Unmanaged<Box<[(String, String)]>>.fromOpaque(c!).takeUnretainedValue().v.append((s(gis_dependency_name(d)), s(gis_dependency_filepath(d)))) }
        return true }
    for (record, file) in deps.v {
        guard let rr = gis_record_reader_create(store, record) else { continue }
        let file = file.hasPrefix(root) ? String(file.dropFirst(root.count)) : file
        let out = Box<[String]>([])
        gis_record_occurrences_apply(rr, Unmanaged.passUnretained(out).toOpaque()) { c, o in
            let sym = gis_occurrence_symbol(o)
            var l: UInt32 = 0, col: UInt32 = 0; gis_occurrence_line_col(o, &l, &col)
            let rels = Box<[String]>([])
            gis_occurrence_relations_apply(o, Unmanaged.passUnretained(rels).toOpaque()) { c2, rel in
                let rs = gis_relation_symbol(rel)
                Unmanaged<Box<[String]>>.fromOpaque(c2!).takeUnretainedValue().v.append("\(gis_relation_roles(rel)):\(s(gis_symbol_usr(rs)))")
                return true }
            Unmanaged<Box<[String]>>.fromOpaque(c!).takeUnretainedValue().v.append(
                "\(l)\t\(col)\t\(gis_occurrence_roles(o))\t\(gis_symbol_kind(sym))\t\(gis_symbol_subkind(sym))\t\(s(gis_symbol_name(sym)))\t\(s(gis_symbol_usr(sym)))\t\(rels.v.joined(separator: ";"))")
            return true }
        for line in out.v { print("\(module)\t\(file)\t\(line)") }
    }
}
