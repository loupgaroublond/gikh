// Task 0098, behaviour proof (what task 0227 leaves): SwiftData's three member attributes through the Yiddish macro
// declarations of lib.swift, against the English attributes, in one in-memory container. Nothing is shown on screen.
import SwiftData
import Lib

@Model final class UniqueEN { @Attribute(.unique) var code: Int = 0; init(code: Int) { self.code = code } }
@Model final class UniqueYI { @״אַטריבוט(.unique) var code: Int = 0; init(code: Int) { self.code = code } }

@Model final class ParentEN { @Relationship(deleteRule: .cascade) var kids: [KidEN] = []; @Transient var cache: Int = 0; init() {} }
@Model final class KidEN { var parent: ParentEN?; init() {} }
@Model final class ParentYI { @״באַציִונג(deleteRule: .cascade) var kids: [KidYI] = []; @״דורכגײענדיק var cache: Int = 0; init() {} }
@Model final class KidYI { var parent: ParentYI?; init() {} }

@MainActor func run() throws {
    let schema = Schema([UniqueEN.self, UniqueYI.self, ParentEN.self, KidEN.self, ParentYI.self, KidYI.self])
    for e in schema.entities.sorted(by: { $0.name < $1.name }) {
        print(e.name, "| uniqueness constraints:", e.uniquenessConstraints, "| stored attributes:", e.attributes.map { $0.name }.sorted(),
              "| relationships:", e.relationships.map { "\($0.name) deleteRule=\($0.deleteRule)" })
    }
    let container = try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let ctx = container.mainContext

    // @Attribute(.unique): the second insert with the same value merges into the first.
    ctx.insert(UniqueEN(code: 1)); ctx.insert(UniqueEN(code: 1)); ctx.insert(UniqueYI(code: 1)); ctx.insert(UniqueYI(code: 1))
    try ctx.save()
    let en = try ctx.fetchCount(FetchDescriptor<UniqueEN>()), yi = try ctx.fetchCount(FetchDescriptor<UniqueYI>())
    print("two inserts with code 1: English rows =", en, "| Yiddish rows =", yi)
    if en != yi { print("DIFFERENT: with @Attribute(.unique) the second insert merges (\(en) row); with the Yiddish macro declaration the constraint is lost (\(yi) rows)") }

    // @Relationship(deleteRule: .cascade): deleting the parent deletes the child.
    let pe = ParentEN(), ke = KidEN(); ctx.insert(pe); ctx.insert(ke); pe.kids.append(ke)
    let py = ParentYI(), ky = KidYI(); ctx.insert(py); ctx.insert(ky); py.kids.append(ky)
    try ctx.save(); ctx.delete(pe); ctx.delete(py); try ctx.save()
    let kEN = try ctx.fetchCount(FetchDescriptor<KidEN>()), kYI = try ctx.fetchCount(FetchDescriptor<KidYI>())
    print("children left after deleting the parent: English =", kEN, "| Yiddish =", kYI)
    if kEN != kYI { print("DIFFERENT: @Relationship(deleteRule: .cascade) deletes the child (\(kEN) left); the Yiddish macro declaration loses the rule (\(kYI) left)") }

    // @Transient: the property stays out of the schema.
    let tEN = schema.entitiesByName["ParentEN"]!.attributes.map { $0.name }.contains("cache")
    let tYI = schema.entitiesByName["ParentYI"]!.attributes.map { $0.name }.contains("cache")
    print("`cache` is a stored attribute: English =", tEN, "| Yiddish =", tYI)
    if tEN != tYI { print("DIFFERENT: @Transient keeps `cache` out of the schema (stored: \(tEN)); the Yiddish macro declaration stores it (stored: \(tYI))") }
}
try run()
