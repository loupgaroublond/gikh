// Task 0158, the library itself (report: evidence/W09/0157-0158-tests-report.md): against the ביבליאָטעק of this
// build, the wrapper of `Dictionary.subscript(_:default:)` beside the original (the one line of the cli app that
// check W09a.11 reports, `result[item, default: 0] += 1`), and the rule on the library's own sources.
//
// RED at the head: through the wrapper the default expression runs twice under `+=` with the key missing, `append`
// copies the buffer, and the SIL of the `+=` line references the getter where the English references `modify`.
// Green only after the library is regenerated. No Yiddish word is pinned.

import Foundation
import Testing
import GikhCore

@Suite struct T0158_3_Library {

    static func manifestFilled(_ template: String) throws -> String {
        try T0157.filled(template, manifest: CompiledBibliotek.manifest)
    }

    static func runClient(optimized: Bool) throws -> String? {
        let work = try W08R.temporaryDirectory("t0158")
        defer { try? FileManager.default.removeItem(at: work) }
        let umbrella = CompiledBibliotek.manifest.umbrella
        let source = "import \(umbrella)\n" + (try manifestFilled(try T0157.fixture.text("clients/library-modify.swift.txt")))
        try W08R.write(source, to: work.appending(path: "client.swift"))
        let products = try T0157.products().path
        guard
            try T0157.swiftc(
                ["-swift-version", "6", optimized ? "-O" : "-Onone", "-I", products, "-parse-as-library", "-warnings-as-errors",
                 "client.swift", "-L", products, "-l\(umbrella)", "-o", "client"], in: work, "the client")
        else { return nil }
        let ran = try W08R.run(work.appending(path: "client"), [], in: work)
        #expect(ran.status == 0, "\(ran)")
        return ran.status == 0 ? ran.standardOutput : nil
    }

    @Test(arguments: [false, true])
    func theDefaultRunsOnceAndTheValueIsMutatedInPlace(optimized: Bool) throws {
        guard let output = try Self.runClient(optimized: optimized) else { return }
        for line in T0157.sides(output) {
            #expect(line.wrapper == line.original, "\(line.name): the wrapper \(line.wrapper), the original \(line.original)")
        }
        #expect(output == (try T0157.fixture.text("clients/library-modify.expected.txt")), "\(output)")
    }

    @Test func readsAssignmentsAndResultsAlreadyAgree() throws {
        // Passes at the head and must keep passing.
        guard let output = try Self.runClient(optimized: false) else { return }
        let expected = try T0157.fixture.text("clients/library-modify.expected.txt")
        let actual = T0157.sides(output)
        #expect(actual.map(\.original) == T0157.sides(expected).map(\.original), "\(output)")
        for line in actual where ["+=, key present", "assign, key missing", "read, key missing"].contains(line.name) {
            #expect(line.wrapper == line.original, "\(line.name)")
        }
        #expect(output.split(separator: "\n").last == expected.split(separator: "\n").last, "\(output)")
    }

    @Test func theCompoundAssignmentReferencesWhatTheEnglishReferences() throws {
        // The line of the cli app. Closures aside (the wrapper's `@autoclosure` adds one), the two functions
        // reference the same declarations: `Dictionary.subscript(_:default:)`'s `modify`, and `+=`.
        let work = try W08R.temporaryDirectory("t0158")
        defer { try? FileManager.default.removeItem(at: work) }
        let source = try Self.manifestFilled(
            """
            import \(CompiledBibliotek.manifest.umbrella)
            func english(_ result: inout [String: Int], _ item: String) { result[item, default: 0] += 1 }
            func yiddish(_ result: inout [String: Int], _ item: String) { result[item, «Swift.Dictionary subscript(_:default:) 1»: 0] += 1 }

            """)
        try W08R.write(source, to: work.appending(path: "line.swift"))
        let result = try W08R.xcrun(
            ["swiftc", "-swift-version", "6", "-I", try T0157.products().path, "-parse-as-library", "-module-name", "Line",
             "-emit-sil", "-o", "line.sil", "line.swift"], in: work)
        #expect(result.status == 0, "\(T0157.firstLines(result.standardError))")
        guard result.status == 0 else { return }
        let sil = String(decoding: try Data(contentsOf: work.appending(path: "line.sil")), as: UTF8.self)
        let english = try T0157.references(of: "english(_:_:)", inSIL: sil)
        let yiddish = try T0157.references(of: "yiddish(_:_:)", inSIL: sil)
        #expect(english.contains { $0.contains("Dictionary.subscript.modify") }, "\(english)")
        #expect(yiddish == english, "English \(english), wrapper \(yiddish)")
    }

    @Test func everySettableWrapperOfTheLibraryHasModifyExceptTheTypeCorrectedOnes() throws {
        // The rule on the sources that are compiled. The exception: a declaration with a type correction
        // (D-0074 item 5; `CGPoint.x`, `.y`, `CGSize.width`, `.height` today) is declared with another type than
        // its wrapper module's compiler sees, and storage of another type cannot be yielded.
        let corrected = CompiledBibliotek.manifest.typeCorrections.filter { $0.kind == .variable }.map {
            (type: String($0.namespace.path.split(separator: ".").last ?? ""), setter: "        self.\($0.english.text) = newValue\n")
        }
        #expect(corrected.count >= 2)
        var settable = 0
        var withModify = 0
        var withoutModify = 0
        var wrong: [String] = []
        for file in try T0157.librarySources() {
            for block in T0157.blocks(file.text, containing: "set {\n") where block.hasPrefix("extension ") {
                settable += 1
                let header = String(block.split(separator: "\n").first ?? "")
                let isCorrected = corrected.contains { header.hasSuffix("::\($0.type) {") && block.contains($0.setter) }
                let hasModify = block.contains("_modify {\n") && block.contains("            yield &")
                if hasModify { withModify += 1 } else { withoutModify += 1 }
                if hasModify == isCorrected { wrong.append(String(block.split(separator: "\n").prefix(2).joined(separator: " "))) }
                if hasModify {
                    #expect(block.contains("nonmutating set {\n") == block.contains("nonmutating _modify {\n"), "\(block)")
                }
            }
            #expect(W07Review.count("_modify {\n", in: file.text) == W07Review.count("yield &", in: file.text))
        }
        // 36 today: 1 subscript and 35 properties, 4 of them type-corrected.
        #expect(settable >= 36, "\(settable) settable wrappers")
        #expect(withoutModify == corrected.count, "\(withoutModify) without _modify, \(corrected.count) type corrections")
        #expect(withModify == settable - corrected.count)
        #expect(wrong.isEmpty, "\(wrong)")
    }
}
