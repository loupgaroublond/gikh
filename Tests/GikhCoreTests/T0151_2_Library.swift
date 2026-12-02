// Task 0151, the library itself (report: evidence/W09/0151-tests-report.md): programs that use the wrappers of
// C fields of type CGFloat are compiled past type-checking (SIL, then an executable that is run) against the
// ביבליאָטעק of this build (the products directory beside `gikh`, as T0145_2_Meaning finds it).
//
// RED at the head: swift-frontend 6.4.2 dies with signal 11 in MandatoryInlining, "While deserializing SIL
// function", on the first `@_transparent` accessor of `CGSize.width`; `swiftc` then exits 1 ("compile command
// failed due to signal 11"), which these tests see as a failed compile, never as a hang. The cause, pinned by
// `everyWrapperModuleThatSeesCGSizeTypesItsFieldsAsCGFloat`: the Foundation wrapper module (and the two that
// only re-export it) is compiled without the Swift module CoreGraphics loaded, where the Clang importer types
// `CGSize.height` as `Double`; every program that also loads CoreGraphics (any program importing the umbrella)
// reads the wrapper's serialized body with the field typed `CGFloat`.
//
// No Yiddish word is pinned: the names come from `CompiledBibliotek.manifest`.

import Foundation
import Testing
import GikhCore

@Suite struct T0151_2_Library {

    static let fixtures: URL = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../Fixtures/T0151").standardizedFileURL

    static func products() throws -> URL { try W08R.gikhExecutable().deletingLastPathComponent() }

    static func entry(_ namespace: String, _ english: String) throws -> ManifestEntry {
        guard
            let found = CompiledBibliotek.manifest.entries.first(where: {
                $0.namespace.path == namespace && $0.english.text == english
            })
        else { throw GenFixtureFailure("the manifest has no entry \(namespace) \(english)") }
        return found
    }

    /// Replaces every «namespace english» by the entry's Yiddish base name and «namespace english N» by its N-th
    /// argument label.
    static func filled(_ template: String) throws -> String {
        var result = ""
        var rest = Substring(template)
        while let open = rest.firstIndex(of: "\u{AB}") {
            result += rest[..<open]
            guard let close = rest[open...].firstIndex(of: "\u{BB}") else {
                throw GenFixtureFailure("an unclosed placeholder in the client template")
            }
            let parts = rest[rest.index(after: open)..<close].split(separator: " ").map(String.init)
            guard parts.count == 2 || parts.count == 3 else {
                throw GenFixtureFailure("a placeholder with \(parts.count) parts in the client template")
            }
            let yiddish = try entry(parts[0], parts[1]).yiddish
            if parts.count == 3 {
                guard let index = Int(parts[2]), let labels = yiddish.argumentLabels, labels.indices.contains(index) else {
                    throw GenFixtureFailure("no argument label \(parts[2]) in \(parts[0]) \(parts[1])")
                }
                result += labels[index]
            } else {
                result += yiddish.baseName
            }
            rest = rest[rest.index(after: close)...]
        }
        return result + rest
    }

    static func umbrella() -> String { CompiledBibliotek.manifest.umbrella }

    /// `swiftc -swift-version 6 <arguments>` in `directory`. A compiler crash is a non-zero status with the stack
    /// dump in the result.
    static func swiftc(_ arguments: [String], in directory: URL) throws -> W08R.ProcessResult {
        let products = try products().path
        return try W08R.xcrun(["swiftc", "-swift-version", "6", "-I", products] + arguments, in: directory)
    }

    static func expectCompiled(
        _ result: W08R.ProcessResult, _ context: String, sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) {
        let crashed = result.standardError.contains("Stack dump") || result.standardError.contains("signal 11")
        #expect(!crashed, "\(context): the compiler crashed: \(firstLines(result.standardError))", sourceLocation: sourceLocation)
        #expect(
            result.status == 0, "\(context): swiftc exit \(result.status): \(firstLines(result.standardError))",
            sourceLocation: sourceLocation)
    }

    /// The lines of a compiler output that say what happened, shortened.
    static func firstLines(_ text: String) -> String {
        let lines = text.split(separator: "\n").filter {
            $0.contains("error:") || $0.contains("While ") || $0.contains("signal")
        }
        return lines.prefix(4).map { String($0.prefix(240)) }.joined(separator: " | ")
    }

    // MARK: The program

    @Test(arguments: ["CoreGraphics", "SwiftUI", "Foundation"])
    func aProgramUsingTheFieldWrappersCompilesPastSILAndRuns(importing module: String) throws {
        let work = try W08R.temporaryDirectory("t0151")
        defer { try? FileManager.default.removeItem(at: work) }
        let template = String(decoding: try Data(contentsOf: Self.fixtures.appending(path: "clients/client.swift.txt")), as: UTF8.self)
        let source = "import \(module)\nimport \(Self.umbrella())\n" + (try Self.filled(template))
        try W08R.write(source, to: work.appending(path: "client.swift"))

        let sil = try Self.swiftc(["-parse-as-library", "-emit-sil", "-o", "client.sil", "client.swift"], in: work)
        Self.expectCompiled(sil, "import \(module), -emit-sil")

        let products = try Self.products().path
        let built = try Self.swiftc(
            ["-parse-as-library", "-warnings-as-errors", "client.swift", "-L", products, "-l\(Self.umbrella())", "-o", "client"],
            in: work)
        Self.expectCompiled(built, "import \(module), executable")
        guard built.status == 0 else { return }
        let ran = try W08R.run(work.appending(path: "client"), [], in: work)
        #expect(ran.status == 0, "\(ran)")
        let expected = String(decoding: try Data(contentsOf: Self.fixtures.appending(path: "clients/expected.txt")), as: UTF8.self)
        #expect(ran.standardOutput == expected, "\(ran)")
        #expect(expected == "size 4.0 8.0\npoint 7.0 -1.0\nrect 8.0 -1.0\ninfinity true\n")
    }

    @Test(arguments: ["CoreGraphics", "SwiftUI"])
    func theSameProgramCompilesOptimized(importing module: String) throws {
        // `@inlinable` instead of `@_transparent` would only move the crash to optimized builds.
        let work = try W08R.temporaryDirectory("t0151")
        defer { try? FileManager.default.removeItem(at: work) }
        let template = String(decoding: try Data(contentsOf: Self.fixtures.appending(path: "clients/client.swift.txt")), as: UTF8.self)
        try W08R.write("import \(module)\nimport \(Self.umbrella())\n" + (try Self.filled(template)), to: work.appending(path: "client.swift"))
        let sil = try Self.swiftc(["-parse-as-library", "-O", "-emit-sil", "-o", "client.sil", "client.swift"], in: work)
        Self.expectCompiled(sil, "import \(module), -O -emit-sil")
    }

    // MARK: Every declaration the generator knows to be typed CGFloat only with CoreGraphics loaded

    @Test func everyCorrectedDeclarationIsUsableFromAProgramThatLoadsCoreGraphics() throws {
        // `typeCorrections` (D-0074 item 5) lists exactly the wrapped Clang declarations that the importer types
        // `Double` without CoreGraphics and `CGFloat` with it. Each is compiled alone, so a failure names it.
        let corrections = CompiledBibliotek.manifest.typeCorrections
        #expect(corrections.count >= 4, "\(corrections.count) type corrections")
        let work = try W08R.temporaryDirectory("t0151")
        defer { try? FileManager.default.removeItem(at: work) }
        for (index, correction) in corrections.enumerated() {
            let name = "\(correction.namespace.path) \(correction.english.text)"
            let owner = correction.namespace.path.split(separator: ".").dropFirst().joined(separator: ".")
            guard correction.kind == .variable, !owner.isEmpty else {
                Issue.record("\(name): this test only writes a use of an instance property; extend it for \(correction.kind)")
                continue
            }
            let yiddish = try Self.entry(correction.namespace.path, correction.english.text).yiddish.baseName
            let source = """
                import CoreGraphics
                import \(Self.umbrella())
                public func read(_ value: \(owner)) -> CGFloat { value.\(yiddish) }
                public func write(_ value: inout \(owner), _ new: CGFloat) { value.\(yiddish) = new }

                """
            try W08R.write(source, to: work.appending(path: "use\(index).swift"))
            let sil = try Self.swiftc(["-parse-as-library", "-emit-sil", "-o", "use\(index).sil", "use\(index).swift"], in: work)
            Self.expectCompiled(sil, name)
        }
    }

    // MARK: The cause

    @Test func everyWrapperModuleThatSeesCGSizeTypesItsFieldsAsCGFloat() throws {
        // A program that imports one wrapper module and nothing else loads what that module was compiled with.
        // Where `CGSize` is visible, the type of its field must be the one every other program sees. Type-checking
        // only: this is the check that needs no crash to fail.
        let work = try W08R.temporaryDirectory("t0151")
        defer { try? FileManager.default.removeItem(at: work) }
        var seeing: [String] = []
        var wrong: [String] = []
        for (index, module) in CompiledBibliotek.manifest.modules.enumerated() {
            try W08R.write("import \(module.compiled)\nlet _ = CGSize.self\n", to: work.appending(path: "visible\(index).swift"))
            let visible = try Self.swiftc(["-typecheck", "visible\(index).swift"], in: work)
            guard visible.status == 0 else { continue }
            seeing.append(module.english)
            try W08R.write(
                "import \(module.compiled)\nlet _: CGFloat.Type = type(of: CGSize().height)\n",
                to: work.appending(path: "field\(index).swift"))
            let field = try Self.swiftc(["-typecheck", "field\(index).swift"], in: work)
            if field.status != 0 { wrong.append("\(module.english): \(Self.firstLines(field.standardError))") }
        }
        #expect(seeing.contains("Foundation") && seeing.contains("CoreGraphics") && seeing.contains("SwiftUI"), "\(seeing)")
        #expect(wrong.isEmpty, "wrapper modules compiled without CoreGraphics loaded: \(wrong)")
    }
}
