// Task 0204, second point (review of 0193/0194/0197, "Observation"; docs/b-to-c.md §4.9 item 3
// and the last sentence of §3.1): the memberwise initializer of a type with a renamed property
// (`id` of an `Identifiable`), named by a compound name. Mode C writes the property's declaration
// in English (class `requirement`) and the label of a call `Item(id: …)` too, but the compound
// name `Item.init(id:name:)` keeps the Yiddish label, and the compiler refuses it.
//
// Pinned: the English program and its Mode C compile and print the same; B→C→B and B→A are
// byte-exact; the compound name has the labels of the call of the same initializer; an English
// label that B→C writes has its report row. Not pinned: the class of that row.
//
// Measured on `a387fab4` (evidence/W09/0204-red-run.log): the tests under "the defect" fail, the
// controls pass. Corrected afterwards, not re-run by the tests' author: the former
// `withoutTargetFactsToo` required the program to compile under `--no-target-facts`, which the
// documented opt-out never gave (the plain memberwise call is refused there too); it is now
// `control_withoutTargetFactsTheCompilerRefuses`.

import Foundation
import Testing

enum T0204Memberwise {
    /// The defect: Mode C does not compile today.
    static let failing: [T0204Case] = [
        // The review's observation. Lines 2 and 3 are read by `theNameHasTheLabelsOfTheCall`.
        T0204Case(
            program: T0193Program(
                name: "review-observation",
                files: [
                    "main": #"""
                    struct Item: Identifiable { var id: Int; var name: String }
                    let make = Item.init(id:name:)
                    let made = Item.init(id: 3, name: "c")
                    print(make(2, "b").name, made.id, Item(id: 4, name: "d").name)

                    """#
                ], prints: "b 3 d\n"),
            labels: ["id"]),
        // The name applied at once, passed to `map`, on `Self`, and on a generic type.
        T0204Case(
            program: T0193Program(
                name: "forms",
                files: [
                    "main": #"""
                    struct Item: Identifiable {
                        var id: Int
                        var name: String
                        static func build() -> Item { Self.init(id:name:)(7, "g") }
                    }
                    struct Box<Value>: Identifiable { var id: Int; var value: Value }
                    print(Item.init(id:name:)(5, "e").id, [(4, "d")].map(Item.init(id:name:)).map { $0.name }, Item.build().name)
                    print(Box<String>.init(id:value:)(6, "f").value, Box(id: 8, value: 9).id)

                    """#
                ], prints: "5 [\"d\"] g\nf 8\n"),
            labels: ["id"]),
        // The type in one file, the conformance in a second, the name in a third.
        T0204Case(
            program: T0193Program(
                name: "three-files",
                files: [
                    "Conformance": "extension Item: Identifiable {}\n",
                    "Model": "struct Item { var name: String; var id: Int }\n",
                    "main": #"""
                    let make = Item.init(name:id:)
                    print(make("b", 2).id, Item(name: "c", id: 3).name)

                    """#,
                ], prints: "2 c\n"),
            labels: ["id"]),
    ]

    static let controls: [T0193Program] = [
        // An `init` in an extension whose labels cannot be the memberwise call: its declaration
        // stays Yiddish (§4.9 item 3, D-0100), so its compound name and its call must too.
        T0193Program(
            name: "control-extension-init",
            files: [
                "main": #"""
                struct Item: Identifiable { var id: Int; var name: String }
                extension Item {
                    init(id: Double) { self = Item(id: Int(id), name: "x") }
                }
                let make = Item.init(id:)
                print(make(2.5).id, Item(id: 3.5).name, Item.init(id: 4.5).id)

                """#
            ], prints: "2 x 4\n"),
        // A type that declares its own `init`: nothing of it is memberwise.
        T0193Program(
            name: "control-own-init",
            files: [
                "main": #"""
                struct Tag: Identifiable {
                    var id: Int
                    init(id: Int) { self.id = id + 1 }
                }
                print(Tag.init(id:)(3).id, Tag(id: 4).id, [5].map(Tag.init(id:)).map { $0.id })

                """#
            ], prints: "4 5 [6]\n"),
        // A memberwise type without a renamed property.
        T0193Program(
            name: "control-no-renamed-property",
            files: [
                "main": #"""
                struct Pair { var left: Int; var right: Int }
                let make = Pair.init(left:right:)
                print(make(1, 2).right, Pair(left: 3, right: 4).left)

                """#
            ], prints: "2 3\n"),
    ]
}

@Suite(.serialized) struct T0204_2_MemberwiseCompoundNames {

    // MARK: the defect (fails today)

    @Test(arguments: T0204Memberwise.failing) func modeCCompilesAndMeansTheSame(_ test: T0204Case) throws {
        try T0204.expectAll(test.program, labels: test.labels)
    }

    /// The compound name `Item.init(id:name:)` has the labels of the call `Item.init(id: 3,
    /// name: "c")` of the same initializer, and where a label is English it is reported.
    @Test func theNameHasTheLabelsOfTheCall() throws {
        let test = T0204Memberwise.failing[0]
        let converted = try #require(try T0193.converted(test.program))
        let main = converted.code["main"] ?? []
        try #require(main.count >= 3)
        let name = try #require(T0204.labels(after: ".init(", in: [main[1]]))
        let call = try #require(T0204.labels(after: ".init(", in: [main[2]]))
        #expect(name.count == 2 && name == call, "the name \(name), the call \(call)")
        try T0204.expectEnglishLabelsAreReported(test.program, labels: test.labels)
    }

    // MARK: controls (pass today and must keep passing)

    /// The documented opt-out (docs/b-to-c.md §8.5; D-0116): under `--no-target-facts` the facts
    /// are empty, so nothing of §4.9 applies. The declaration of `id` is still written in English
    /// (the conformance is in the file), but no label of a memberwise call or compound name is,
    /// and the compiler refuses the program, already for the plain call `Item(id: 4, name: "d")`.
    /// The opt-out is not changed by task 0204. Pinned: the conversions succeed and round-trip
    /// (B→C→B, B→A), and Mode C is refused by the compiler: it never compiles into a program
    /// that prints something else. That the same program WITH the facts means what the English
    /// means is `modeCCompilesAndMeansTheSame` (`review-observation`).
    @Test func control_withoutTargetFactsTheCompilerRefuses() throws {
        let program = T0204Memberwise.failing[0].program
        try T0204.expectRoundTrips(program, [T0145.optOut])
        let got = try T0193.outcomes(program, [T0145.optOut])
        #expect(got.english == .printed(program.prints), "\(program.name): the English program")
        if case .refused(let step, _) = got.modeC {
            #expect(step == "swiftc", "\(program.name): refused at \(step), not by the compiler: \(got.modeC)")
        } else {
            Issue.record("\(program.name): Mode C under --no-target-facts is not refused: \(got.modeC)")
        }
    }

    @Test(arguments: T0204Memberwise.controls) func control_modeCMeansTheSame(_ program: T0193Program) throws {
        try T0204.expectAll(program, labels: ["id"])
    }

    /// The compound name of an initializer the program declares keeps the Yiddish label of its
    /// declaration: no `init(id:` stands in Mode C.
    @Test(arguments: T0204Memberwise.controls.prefix(2)) func control_aDeclaredInitKeepsItsLabel(_ program: T0193Program) throws {
        let converted = try #require(try T0193.converted(program))
        let main = converted.code["main"] ?? []
        #expect(!T0145.has(main, "init(id:"), "\(program.name): `init(id:` in Mode C")
        let declared = try #require(T0204.labels(after: " init(", in: main))
        let named = try #require(T0204.labels(after: ".init(", in: main))
        #expect(declared.count == 1 && declared == named && !T0204.hasLatin(named[0]), "declared \(declared), named \(named)")
    }
}
