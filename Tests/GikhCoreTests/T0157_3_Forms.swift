// Tasks 0157 and 0158, the form check and the derivation of dictionary 2 (BG §11, §9.4; report:
// evidence/W09/0157-0158-tests-report.md). The two new forms are still "forwarding members": the form check
// (`gikh bridge --forms`, check W07.1) accepts exactly them, and the derivation (`gikh bridge
// --verify-dictionary`, W07.3) reads the English name out of them.
//
//   - a getter or a function body of three statements, inside an extension whose `where` clause has `Self ==`:
//       @_transparent func viaProtocol<S: <the extended type>>(_ s: S) -> S[ where S.A == Self.A, …] { s }
//       let member = [try ][await ]viaProtocol(.E)        or  viaProtocol(.E(<the wrapper's own arguments>))
//       return member
//     forwards to `E`;
//   - an accessor `@_transparent [nonmutating ]_modify { yield &<access> }` forwards like `set`: `<access>` is
//     `self.E`, `Self.E`, `M.T.E` or a subscript call passing the wrapper's own parameters.
//
// RED at the head: both forms are `not-forwarding`. The rejections pass at the head and must keep passing: the
// forms are not a door for other code.

import Testing
import GikhCore

@Suite struct T0157_3_Forms {

    static func violations(_ declaration: String) -> [FormViolation] {
        BibliotekFormCheck.violations(in: SourceText(text: "import Kit\n" + declaration + "\n", file: "t.swift"))
    }

    static let helper = "@_transparent func viaProtocol<S: Kit::Style>(_ s: S) -> S where S.Input == Self.Input { s }"

    static func staticWrapper(
        _ statements: [String], extension header: String = "extension Kit::Style where Self == Kit::Ink"
    ) -> String {
        "\(header) {\n    public static var א: Kit::Ink {\n        @_transparent get {\n"
            + statements.map { "            " + $0 + "\n" }.joined() + "        }\n    }\n}"
    }

    static func settable(_ third: String) -> String {
        """
        extension Kit::Shelf {
            public var א: [Swift::Int] {
                @_transparent get {
                    self.items
                }
                @_transparent set {
                    self.items = newValue
                }
                \(third)
            }
        }
        """
    }

    // MARK: Accepted

    @Test func everyGeneratedFileOfTheFixtureHasNoViolation() throws {
        let generation = try T0157.generation()
        #expect(generation.files.count == 2)
        for file in generation.files {
            let violations = BibliotekFormCheck.violations(in: SourceText(text: file.text, file: file.path))
            #expect(violations.map { fp($0) } == [], "\(fp(file.path))")
        }
    }

    @Test func theExpectedWrapperHasNoViolation() throws {
        let text = try T0157.fixture.text("expected/wrapper.swift.txt")
        #expect(BibliotekFormCheck.violations(in: SourceText(text: text, file: "wrapper.swift")).map { fp($0) } == [])
    }

    @Test func theThreeStatementsAreAForwardingGetter() {
        #expect(Self.violations(Self.staticWrapper([Self.helper, "let member = viaProtocol(.red)", "return member"])).map { fp($0) } == [])
        let bare = "@_transparent func viaProtocol<S: Kit::Style>(_ s: S) -> S { s }"
        #expect(Self.violations(Self.staticWrapper([bare, "let member = viaProtocol(.red)", "return member"])).map { fp($0) } == [])
    }

    @Test func theThreeStatementsAreAForwardingFunctionBody() {
        let source = """
            extension Kit::Style where Self == Kit::Ink {
                @_transparent public static func א(_ level: Swift::Int) -> Kit::Ink {
                    \(Self.helper)
                    let member = viaProtocol(.tinted(level))
                    return member
                }
            }
            """
        #expect(Self.violations(source).map { fp($0) } == [])
    }

    @Test func aModifyAccessorThatYieldsTheSettersTargetForwards() {
        #expect(Self.violations(Self.settable("@_transparent _modify {\n            yield &self.items\n        }")).map { fp($0) } == [])
        let subscripted = """
            extension Kit::Shelf {
                public subscript(_ key: Swift::String, א fallback: @autoclosure () -> [Swift::Int]) -> [Swift::Int] {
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
        #expect(Self.violations(subscripted).map { fp($0) } == [])
        let nonmutating = """
            extension Kit::Handle {
                public var א: [Swift::Int] {
                    @_transparent get {
                        self.value
                    }
                    @_transparent nonmutating set {
                        self.value = newValue
                    }
                    @_transparent nonmutating _modify {
                        yield &self.value
                    }
                }
            }
            """
        #expect(Self.violations(nonmutating).map { fp($0) } == [])
    }

    @Test func theDerivationReadsTheEnglishNamesOutOfTheNewForms() throws {
        // Dictionary 2 derived from the generated sources equals the manifest's entries (W07.3's property).
        let generation = try T0157.generation()
        let sources = generation.files.map { SourceText(text: $0.text, file: $0.path) }
        let derived = try BibliotekDictionary.derive(from: sources, config: try T0157.fixture.config("kit"))
        #expect(derived.map { W07.triple($0) } == generation.manifest.dictionaryEntries.map { W07.triple($0) })
        #expect(derived.contains { $0.namespace.path == "Kit.Style" && $0.english.text == "red" })
        #expect(derived.contains { $0.namespace.path == "Kit.Style" && $0.english.text == "tinted(_:)" })
        #expect(derived.contains { $0.namespace.path == "Kit.Mark" && $0.english.text == "dot" })
    }

    // MARK: Rejected (controls: these pass at the head)

    struct Bad: Sendable, CustomTestStringConvertible {
        let name: String
        let source: String
        var testDescription: String { name }
    }

    static let bad: [Bad] = [
        Bad(name: "the helper's body is not its parameter",
            source: staticWrapper(["@_transparent func viaProtocol<S: Kit::Style>(_ s: S) -> S { fatalError() }", "let member = viaProtocol(.red)", "return member"])),
        Bad(name: "the helper is not transparent",
            source: staticWrapper(["func viaProtocol<S: Kit::Style>(_ s: S) -> S { s }", "let member = viaProtocol(.red)", "return member"])),
        Bad(name: "the helper is constrained to another protocol",
            source: staticWrapper(["@_transparent func viaProtocol<S: Kit::Mark>(_ s: S) -> S { s }", "let member = viaProtocol(.red)", "return member"])),
        Bad(name: "another value is returned",
            source: staticWrapper([helper, "let member = viaProtocol(.red)", "return Kit::Ink(origin: \"x\")"])),
        Bad(name: "the helper is not what is called",
            source: staticWrapper([helper, "let member = Kit::Ink(origin: \"x\")", "return member"])),
        Bad(name: "the argument is not an implicit member",
            source: staticWrapper([helper, "let member = viaProtocol(Kit::Ink(origin: \"x\"))", "return member"])),
        Bad(name: "a fourth statement",
            source: staticWrapper([helper, "let member = viaProtocol(.red)", "print(member)", "return member"])),
        Bad(name: "the three statements outside a Self == extension",
            source: staticWrapper(
                ["@_transparent func viaProtocol<S: Kit::Style>(_ s: S) -> S { s }", "let member = viaProtocol(.red)", "return member"],
                extension: "extension Kit::Ink")),
        Bad(name: "a _modify that is not transparent", source: settable("_modify {\n            yield &self.items\n        }")),
        Bad(name: "a _modify that yields a local", source: settable("@_transparent _modify {\n            var copy = self.items\n            yield &copy\n        }")),
        Bad(name: "a _modify that yields no member", source: settable("@_transparent _modify {\n            yield &items\n        }")),
        Bad(name: "a _modify with a second statement",
            source: settable("@_transparent _modify {\n            yield &self.items\n            print(1)\n        }")),
        Bad(name: "a subscript _modify passing another value",
            source: """
                extension Kit::Shelf {
                    public subscript(א index: Swift::Int) -> Swift::Int {
                        @_transparent get {
                            self[at: index]
                        }
                        @_transparent set {
                            self[at: index] = newValue
                        }
                        @_transparent _modify {
                            yield &self[at: 0]
                        }
                    }
                }
                """),
    ]

    @Test(arguments: bad)
    func aMalformedVariantIsNotForwarding(_ c: Bad) {
        let violations = Self.violations(c.source)
        #expect(violations.count == 1, "\(violations.map { fp($0) })")
        #expect(violations.first?.kind == .notForwarding, "\(violations.map { fp($0) })")
    }
}
