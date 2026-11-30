// Task 0106, F6 (evidence/W07/review.md): `gikh bridge --forms` (BibliotekFormCheck) refuses a forwarding body
// whose call does not pass exactly the wrapper's own parameters, in order. The reviewer's file passed with
// `self.append(self[0])`, `self.advanced(by: x > 0 ? x * 2 : x)` and a getter running a `for` loop inside a
// closure: the check read only the labels of the call.
//
// The rule tested (the generator's own argument form, BG §7.3, `BibliotekGenerating.arguments`): the call of a
// forwarding function, initializer, subscript accessor or enum-case function has exactly one argument per
// parameter of the wrapper, in the wrapper's order, and the value of the i-th argument is the i-th parameter's
// internal name, written as the generator writes it: `&name` exactly when the parameter is `inout`,
// `repeat each name` exactly when it is a pack expansion, `name()` exactly when it is an `@autoclosure`, the
// bare `name` otherwise (backticks kept as declared). A property's getter or setter passes no argument at all.
// Argument labels are not checked here (they are English; the compiler checks them). A violation has the kind
// `notForwarding` and the line of the wrapper's declaration, like every other non-forwarding body.
//
// Fixtures: none on disk; every case is one declaration in an extension, as in W07_1_Forms.

import Testing
import GikhCore

@Suite struct W07_10_FormArguments {

    struct Case: Sendable, CustomTestStringConvertible {
        let why: String
        let declaration: String
        var testDescription: String { why }
    }

    /// Each declaration forwards to a member with the right name but passes something other than its own
    /// parameters: one `notForwarding` violation on line 2. All of them pass the check today.
    static let refused: [Case] = [
        // The reviewer's three (forms-t/t.swift).
        Case(why: "an argument that is an expression over self (reviewer)",
             declaration: "extension Kit::Box { @_transparent public mutating func א(_ x: Swift::Int) { self.append(self[0]) } }"),
        Case(why: "an argument that computes (reviewer)",
             declaration: "extension Kit::Box { @_transparent public func א(ב x: Swift::Int) -> Swift::Int { self.advanced(by: x > 0 ? x * 2 : x) } }"),
        Case(why: "a getter that passes a closure running a loop (reviewer)",
             declaration: "extension Kit::Box { public var א: Swift::Int { @_transparent get { self.reduce(0, { r, e in for _ in 0..<1 {}; return r }) } } }"),
        // Order, count, repetition.
        Case(why: "two parameters swapped",
             declaration: "extension Kit::Box { @_transparent public func א(ב a: Swift::Int, ג b: Swift::Int) { self.f(a: b, b: a) } }"),
        Case(why: "a parameter left out",
             declaration: "extension Kit::Box { @_transparent public func א(ב a: Swift::Int, ג b: Swift::Int) { self.f(a: a) } }"),
        Case(why: "an argument added (a literal)",
             declaration: "extension Kit::Box { @_transparent public func א(ב a: Swift::Int) { self.f(a: a, b: 1) } }"),
        Case(why: "a parameter passed twice",
             declaration: "extension Kit::Box { @_transparent public func א(ב a: Swift::Int, ג b: Swift::Int) { self.f(a: a, b: a) } }"),
        Case(why: "an argument to a function without parameters",
             declaration: "extension Kit::Box { @_transparent public func א() { self.f(a: 1) } }"),
        Case(why: "a member of a parameter",
             declaration: "extension Kit::Box { @_transparent public func א(ב a: Swift::String) -> Swift::Int { self.f(a: a.count) } }"),
        // The decorations the generator writes, where it would not write them.
        Case(why: "a closure parameter called (not an autoclosure)",
             declaration: "extension Kit::Box { @_transparent public func א(ב a: () -> Swift::Int) -> Swift::Int { self.f(a: a()) } }"),
        Case(why: "an autoclosure parameter not called",
             declaration: "extension Kit::Box { @_transparent public func א(ב a: @autoclosure () -> Swift::Int) -> Swift::Int { self.f(a: a) } }"),
        // Every forwarding form: initializer, subscript getter and setter, enum case, top level, class static.
        Case(why: "an initializer passing an expression",
             declaration: "extension Kit::Box { @_transparent public init(ב a: Swift::Int) { self.init(a: a + 1) } }"),
        Case(why: "a subscript getter passing an expression",
             declaration: "extension Kit::Box { public subscript(ב i: Swift::Int) -> Swift::Int { @_transparent get { self[slot: i + 1] } } }"),
        Case(why: "a subscript setter passing a literal",
             declaration: "extension Kit::Box { public subscript(ב i: Swift::Int) -> Swift::Int { @_transparent get { self[slot: i] } @_transparent set { self[slot: 0] = newValue } } }"),
        Case(why: "an enum-case function passing an expression",
             declaration: "extension Kit::Side { @_transparent public static func א(_ p0: Swift::Int) -> Self { .custom(p0 * 2) } }"),
        Case(why: "a top-level function passing a literal",
             declaration: "@_transparent public func א(ב value: Swift::Int) -> Kit::Box<Swift::Int> { Kit::makeBox(value: 0) }"),
        Case(why: "a class-static function (D-0058 receiver) passing a literal",
             declaration: "extension Kit::Store { @_transparent public static func א(ב a: Swift::Int) -> Swift::Int { Kit.Store.make(a: 0) } }"),
        Case(why: "a property getter passing an argument",
             declaration: "extension Kit::Box { public var א: Swift::Int { @_transparent get { self.count(of: 1) } } }"),
    ]

    @Test(arguments: refused)
    func aForwardingCallThatDoesNotPassItsOwnParametersIsRefused(_ c: Case) {
        let source = SourceText(text: "import Kit\n" + c.declaration + "\n", file: "t.swift")
        let violations = BibliotekFormCheck.violations(in: source)
        #expect(violations.count == 1, "\(c.why): \(violations.map { fp($0) })")
        guard let v = violations.first else { return }
        #expect(v.kind == .notForwarding, "\(c.why): kind \(v.kind.rawValue)")
        #expect(fp(v.location) == fp(Loc(file: "t.swift", line: 2)), "\(c.why): location \(fp(v.location))")
    }

    /// The argument forms the generator writes: no violation (guards; they pass today and must keep passing).
    static let accepted: [Case] = [
        Case(why: "no parameter", declaration: "extension Kit::Box { @_transparent public func א() -> Swift::Int { self.f() } }"),
        Case(why: "labelled parameters in order",
             declaration: "extension Kit::Box { @_transparent public func א(ב a: Swift::Int, ג b: Swift::Int) { self.f(a: a, b: b) } }"),
        Case(why: "an unlabelled parameter named p0, then a labelled one",
             declaration: "extension Kit::Box { @_transparent public func א(_ p0: Swift::Int, ב b: Swift::Int) { self.f(p0, b: b) } }"),
        Case(why: "an inout parameter passed with &",
             declaration: "extension Kit::Box { @_transparent public func א(ב a: inout Swift::Int) { self.f(a: &a) } }"),
        Case(why: "an autoclosure parameter called",
             declaration: "extension Kit::Box { @_transparent public func א(ב a: @autoclosure () -> Swift::Int) -> Swift::Int { self.f(a: a()) } }"),
        Case(why: "a pack expansion",
             declaration: "extension Kit::Box { @_transparent public func א<each T>(ב a: repeat each T) { self.f(a: repeat each a) } }"),
        Case(why: "a backticked internal name",
             declaration: "extension Kit::Box { @_transparent public func א(ב `in`: Swift::Int) { self.f(in: `in`) } }"),
        Case(why: "try and await",
             declaration: "extension Kit::Box { @_transparent public func א(ב a: Swift::Int) async throws -> Swift::Int { try await self.f(a: a) } }"),
        Case(why: "an initializer",
             declaration: "extension Kit::Box { @_transparent public init(ב a: Swift::Int, ג b: Swift::Int) { self.init(a: a, b: b) } }"),
        Case(why: "a subscript getter and setter",
             declaration: "extension Kit::Box { public subscript(ב i: Swift::Int, _ j: Swift::Int) -> Swift::Int { @_transparent get { self[slot: i, j] } @_transparent set { self[slot: i, j] = newValue } } }"),
        Case(why: "an autoclosure subscript getter (Dictionary.subscript(_:default:))",
             declaration: "extension Kit::Box { public subscript(_ key: Swift::Int, ב defaultValue: @autoclosure () -> Swift::Int) -> Swift::Int { @_transparent get { self[key, default: defaultValue()] } } }"),
        Case(why: "an enum-case function",
             declaration: "extension Kit::Side { @_transparent public static func א(_ p0: Swift::Int) -> Self { .custom(p0) } }"),
        Case(why: "a top-level function",
             declaration: "@_transparent public func א(ב value: Swift::Int) -> Kit::Box<Swift::Int> { Kit::makeBox(value: value) }"),
        Case(why: "a class-static function (D-0058 receiver)",
             declaration: "extension Kit::Store { @_transparent public static func א(ב a: Swift::Int) -> Swift::Int { Kit.Store.make(a: a) } }"),
        Case(why: "a property",
             declaration: "extension Kit::Box { public var א: Swift::Int { @_transparent get { self.value } @_transparent set { self.value = newValue } } }"),
    ]

    @Test(arguments: accepted)
    func theGeneratorsOwnArgumentFormsAreAccepted(_ c: Case) {
        let source = SourceText(text: "import Kit\n" + c.declaration + "\n", file: "t.swift")
        let violations = BibliotekFormCheck.violations(in: source)
        #expect(violations.isEmpty, "\(c.why): \(violations.map { fp($0) })")
    }

    @Test func theExpectedWrapperFilesStayFree() throws {
        for (text, path) in [
            (try W07.expectedWrapper(), W07.wrapperPath), (try W07.pileExpectedWrapper(), W07.pileWrapperPath),
        ] {
            #expect(BibliotekFormCheck.violations(in: SourceText(text: text, file: path)).map { fp($0) } == [], "\(fp(path))")
        }
    }
}
