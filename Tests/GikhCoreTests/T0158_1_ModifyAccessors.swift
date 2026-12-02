// Task 0158, the generator (report: evidence/W09/0157-0158-tests-report.md). A settable wrapper has `get` and `set`
// only, so a compound assignment or an in-place mutation through it reads a copy and writes it back: the default
// expression of `Dictionary.subscript(_:default:)` runs twice under `+=` where the original runs it once, and
// `append` on an array reached through a wrapper copies the array's buffer every time.
//
// The rule these tests pin, on the fixture library `Kit` (no SDK, no subprocess): every wrapper that has `set`
// has a third accessor after it,
//
//     @_transparent [nonmutating ]_modify {
//         yield &<access>
//     }
//
// with `<access>` exactly the text the setter assigns to, and `nonmutating` exactly when `set` has it. `get` and
// `set` stay as they are (an original with a real setter is still assigned without being read). A wrapper
// without `set` gets nothing. One exception cannot be shown on a fixture and is pinned on the real library
// (T0158_3_Library): a declaration with a type correction (D-0074 item 5) keeps `get` and `set` only.
//
// RED at the head: no wrapper has `_modify`. The controls pass at the head.

import Testing
import GikhCore

@Suite struct T0158_1_ModifyAccessors {

    static func yiddish(_ generation: BibliotekGeneration, _ namespace: String, _ english: String) throws -> Signature {
        try T0157.entry(generation.manifest, namespace, english).yiddish
    }

    struct Property: Sendable, CustomTestStringConvertible {
        let type: String
        let english: String
        let declaration: String
        let access: String
        var nonmutating = false
        var testDescription: String { "\(type).\(english)" }
    }

    static let properties: [Property] = [
        Property(type: "Shelf", english: "items", declaration: "public var %: [Swift::Int]", access: "self.items"),
        Property(type: "Shelf", english: "label", declaration: "public var %: Swift::String", access: "self.label"),
        Property(type: "Shelf", english: "limit", declaration: "public static var %: [Swift::Int]", access: "Self.limit"),
        Property(type: "Handle", english: "value", declaration: "public var %: [Swift::Int]", access: "self.value", nonmutating: true),
        Property(type: "Drawer", english: "contents", declaration: "public var %: [Swift::Int]", access: "self.contents"),
    ]

    @Test(arguments: properties)
    func aSettablePropertyHasGetSetAndModify(_ p: Property) throws {
        let generation = try T0157.generation()
        let text = try T0157.wrapper(generation).text
        let name = try Self.yiddish(generation, "Kit.\(p.type)", p.english).baseName
        let word = p.nonmutating ? "nonmutating " : ""
        let expected = """
            extension Kit::\(p.type) {
                \(p.declaration.replacingOccurrences(of: "%", with: name)) {
                    @_transparent get {
                        \(p.access)
                    }
                    @_transparent \(word)set {
                        \(p.access) = newValue
                    }
                    @_transparent \(word)_modify {
                        yield &\(p.access)
                    }
                }
            }
            """
        #expect(T0157.blocks(text, containing: expected).count == 1, "\(T0157.blocks(text, containing: p.access))")
    }

    @Test func theSubscriptWithADefaultYieldsTheOriginalsElement() throws {
        // The shape of `Dictionary.subscript(_:default:)`: the original has `get` and `_modify`.
        let generation = try T0157.generation()
        let text = try T0157.wrapper(generation).text
        let labels = try Self.yiddish(generation, "Kit.Shelf", "subscript(_:default:)").argumentLabels ?? []
        #expect(labels.count == 2)
        let expected = """
            extension Kit::Shelf {
                public subscript(_ key: Swift::String, \(labels.last ?? "") fallback: @autoclosure () -> [Swift::Int]) -> [Swift::Int] {
                    @_transparent get {
                        self[key, default: fallback()]
                    }
                    @_transparent set {
                        self[key, default: fallback()] = newValue
                    }
                    @_transparent _modify {
                        yield &self[key, default: fallback()]
                    }
                }
            }
            """
        #expect(T0157.blocks(text, containing: expected).count == 1, "\(T0157.blocks(text, containing: "default: fallback()"))")
    }

    @Test func aSubscriptWithGetAndSetHasModifyToo() throws {
        let generation = try T0157.generation()
        let text = try T0157.wrapper(generation).text
        let labels = try Self.yiddish(generation, "Kit.Shelf", "subscript(at:)").argumentLabels ?? []
        let expected = """
            extension Kit::Shelf {
                public subscript(\(labels.first ?? "") index: Swift::Int) -> Swift::Int {
                    @_transparent get {
                        self[at: index]
                    }
                    @_transparent set {
                        self[at: index] = newValue
                    }
                    @_transparent _modify {
                        yield &self[at: index]
                    }
                }
            }
            """
        #expect(T0157.blocks(text, containing: expected).count == 1, "\(T0157.blocks(text, containing: "self[at: index]"))")
    }

    @Test func everySetHasItsModifyAndNothingElseHasOne() throws {
        let text = try T0157.wrapper(try T0157.generation()).text
        #expect(W07Review.count("set {\n", in: text) == 7)
        #expect(W07Review.count("_modify {\n", in: text) == 7)
        #expect(W07Review.count("nonmutating _modify {\n", in: text) == 1)
        #expect(W07Review.count("yield &", in: text) == 7)
        for block in T0157.blocks(text, containing: "extension ") {
            #expect(block.contains("set {\n") == block.contains("_modify {\n"), "\(block)")
        }
    }

    // MARK: Control (passes at the head)

    @Test func aPropertyWithoutASetterHasGetOnly() throws {
        let generation = try T0157.generation()
        let text = try T0157.wrapper(generation).text
        let expected = """
            extension Kit::Shelf {
                public var \(try Self.yiddish(generation, "Kit.Shelf", "count").baseName): Swift::Int {
                    @_transparent get {
                        self.count
                    }
                }
            }
            """
        #expect(T0157.blocks(text, containing: expected).count == 1, "\(T0157.blocks(text, containing: "self.count"))")
    }
}
