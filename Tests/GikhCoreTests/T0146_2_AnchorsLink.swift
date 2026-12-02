// Tasks 0146 and 0155 (D-0120), link and run: a program that calls the wrappers of client-emitted originals with
// a conditional opaque result links, runs and prints what the same program in English prints, when the file
// `gikh implicit-imports` writes for its imports (the anchors) is compiled into the same module; without that
// file the link fails with the undefined opaque type descriptors (the negative control: it proves the anchors
// do the work and that the Yiddish programs name no original themselves).
//
// 1. The fixture (Tests/Fixtures/T0146/): Kit built as a resilient dylib with its interface, the wrapper file
//    the generator writes for it compiled as module `_קיט` and passed through `ld -r` (what Xcode and
//    `swift build` do to a package target's object: hidden symbols become local), client/yiddish.swift against
//    client/english.swift. The anchors come from `gikh implicit-imports <out> --manifest
//    expected/kit-manifest.yaml imports/kit.gikh`. About 3 seconds per case.
// 2. The real library: real/yiddish.swift against the products of this build (the wrapper modules and
//    libביבליאָטעק.a beside `gikh`; `swift build --build-tests` builds them) and real/english.swift. The anchors
//    come from `gikh implicit-imports <out> imports/swiftui.gikh`. Nothing is launched: the programs build views
//    and print their types. The library built `-O` (a Release app) is covered by Tests/Fixtures/T0155/check.sh
//    part E, not here.
// 3. The cross-check of the record: the library's own objects define the opaque type descriptor of an SDK
//    declaration exactly when the library had to emit it itself, which is what makes an original "affected".
//
// A wrong implementation could still pass: anchors that are `private` pass the `-wmo` cases only, so the cases
// without `-wmo` matter; an anchor file that imports SwiftUI itself passes here (T0155_1 pins the text).

import Foundation
import Testing
import GikhCore

@Suite struct T0146_2_AnchorsLink {

    struct Flags: Sendable, CustomStringConvertible {
        var wrapper: [String]
        var client: [String]
        var description: String { "wrapper \(wrapper) client \(client)" }
    }

    /// Kit, the generated wrapper module (through `ld -r`) and the English program in `work`; returns the
    /// arguments that compile and link a Yiddish client and the English program's output.
    static func fixture(in work: URL, wrapperFlags: [String]) throws -> (link: [String], english: String) {
        let kit = work.appending(path: "kit")
        try FileManager.default.createDirectory(at: kit, withIntermediateDirectories: true)
        // Kit as a framework is: a dylib and a .swiftinterface, no .swiftmodule.
        try T0146.tool(
            ["swiftc", "-swift-version", "6", "-parse-as-library", "-module-name", "Kit", "-enable-library-evolution",
             "-emit-module-interface-path", kit.appending(path: "Kit.swiftinterface").path,
             "-emit-library", "-o", kit.appending(path: "libKit.dylib").path,
             "-Xlinker", "-install_name", "-Xlinker", "@rpath/libKit.dylib", T0146.path("Kit.swift")],
            in: work, "building the fixture module Kit")
        let built = String(decoding: try Data(contentsOf: kit.appending(path: "Kit.swiftinterface")), as: UTF8.self)
        // The committed interface is the one the generator reads: it must be this compiler's (comment lines aside).
        func declarations(_ text: String) -> [String] { text.split(separator: "\n").filter { !$0.hasPrefix("//") }.map(String.init) }
        #expect(declarations(built) == declarations(try T0146.text("Kit.swiftinterface")), "Tests/Fixtures/T0146/Kit.swiftinterface is not swiftc's interface of Kit.swift")
        for stale in ["Kit.swiftmodule", "Kit.swiftdoc", "Kit.abi.json", "Kit.swiftsourceinfo"] {
            try? FileManager.default.removeItem(at: kit.appending(path: stale))
        }
        let wrapper = work.appending(path: "wrapper.swift")
        try W08R.write(try T0146.wrapper(), to: wrapper)
        try T0146.tool(
            ["swiftc", "-swift-version", "6", "-parse-as-library", "-module-name", T0146.wrapperModule, "-I", kit.path,
             "-emit-module", "-emit-module-path", work.appending(path: T0146.wrapperModule + ".swiftmodule").path,
             "-c", wrapper.path, "-o", work.appending(path: "wrapper-raw.o").path] + wrapperFlags,
            in: work, "compiling the generated wrapper module")
        try T0146.tool(["ld", "-r", work.appending(path: "wrapper-raw.o").path, "-o", work.appending(path: "wrapper.o").path],
                       in: work, "ld -r of the wrapper module's object")
        let runtime = ["-L", kit.path, "-lKit", "-Xlinker", "-rpath", "-Xlinker", kit.path]
        try T0146.tool(
            ["swiftc", "-swift-version", "6", "-module-name", "english", "-I", kit.path, T0146.path("client/english.swift"),
             "-o", work.appending(path: "english").path] + runtime,
            in: work, "building client/english.swift")
        let english = try W08R.run(work.appending(path: "english"), [], in: work)
        #expect(english.status == 0 && english.standardOutput.split(separator: "\n").count == 6, "client/english: \(english)")
        return (["-I", kit.path, "-I", work.path, work.appending(path: "wrapper.o").path] + runtime, english.standardOutput)
    }

    /// Compiles and links `source` as `main.swift` of a module, with `extra` files of the same module, in a new
    /// subdirectory `name` of `work`. Returns swiftc's result and the program's path.
    static func build(_ name: String, source: String, extra: [URL], flags: [String], in work: URL) throws -> (result: W08R.ProcessResult, program: URL) {
        let directory = work.appending(path: name)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let main = directory.appending(path: "main.swift")
        try W08R.write(try T0146.text(source), to: main)
        let program = directory.appending(path: "program")
        let result = try W08R.run(
            T0146.xcrun,
            ["swiftc", "-swift-version", "6", "-warnings-as-errors", "-module-name", "client", main.path] + extra.map(\.path) + flags + ["-o", program.path],
            in: directory)
        return (result, program)
    }

    static func expectUndefinedDescriptors(_ result: W08R.ProcessResult, _ what: String, sourceLocation: Testing.SourceLocation = #_sourceLocation) {
        let text = T0146.demangled(result.standardError + result.standardOutput)
        #expect(result.status != 0, "\(what) links without anchors: the control no longer shows the bug", sourceLocation: sourceLocation)
        #expect(text.contains("Undefined symbols") && text.contains("opaque type descriptor for"), "\(what) fails for another reason:\n\(text)", sourceLocation: sourceLocation)
    }

    @Test(arguments: [
        Flags(wrapper: [], client: []),
        Flags(wrapper: [], client: ["-O"]),
        Flags(wrapper: ["-O", "-wmo"], client: []),
        Flags(wrapper: ["-O", "-wmo"], client: ["-O", "-wmo"]),
    ])
    func theFixtureProgramLinksWithTheAnchorsAndPrintsWhatTheEnglishProgramPrints(_ flags: Flags) throws {
        let work = try W08R.temporaryDirectory("t0146-fixture")
        defer { try? FileManager.default.removeItem(at: work) }
        let (link, english) = try Self.fixture(in: work, wrapperFlags: flags.wrapper)
        _ = try T0146.implicitImports(
            ["anchors.swift", "--manifest", T0146.path("expected/kit-manifest.yaml"), T0146.path("imports/kit.gikh")],
            output: "anchors.swift", in: work)
        let (result, program) = try Self.build(
            "yiddish", source: "client/yiddish.swift", extra: [work.appending(path: "anchors.swift")], flags: flags.client + link, in: work)
        guard result.status == 0 else {
            Issue.record("client/yiddish.swift with the anchors does not build (\(flags)):\n\(T0146.demangled(result.standardError))")
            return
        }
        let run = try W08R.run(program, [], in: work)
        #expect(run.status == 0, "client/yiddish: \(run)")
        #expect(run.standardOutput == english, "Yiddish:\n\(run.standardOutput)English:\n\(english)")
    }

    // Control (passes before the change, must keep passing).
    @Test(arguments: [Flags(wrapper: [], client: []), Flags(wrapper: ["-O", "-wmo"], client: ["-O", "-wmo"])])
    func theFixtureProgramWithoutTheAnchorsDoesNotLink(_ flags: Flags) throws {
        let work = try W08R.temporaryDirectory("t0146-fixture-control")
        defer { try? FileManager.default.removeItem(at: work) }
        let (link, _) = try Self.fixture(in: work, wrapperFlags: flags.wrapper)
        let (result, _) = try Self.build("yiddish", source: "client/yiddish.swift", extra: [], flags: flags.client + link, in: work)
        Self.expectUndefinedDescriptors(result, "client/yiddish.swift (\(flags))")
    }

    /// The products of this build, or nil after recording an issue.
    static func library() throws -> (products: URL, link: [String])? {
        let products = try T0146.productsDirectory()
        guard FileManager.default.fileExists(atPath: products.appending(path: "libביבליאָטעק.a").path),
              FileManager.default.fileExists(atPath: products.appending(path: "ביבליאָטעק.swiftmodule").path)
        else {
            Issue.record("no libביבליאָטעק.a and ביבליאָטעק.swiftmodule in \(products.path): build with `swift build --build-tests` (the default build system) first")
            return nil
        }
        return (products, ["-I", products.path, "-L", products.path, "-lביבליאָטעק"])
    }

    static func englishTypes(in work: URL) throws -> String {
        try T0146.tool(
            ["swiftc", "-swift-version", "6", "-module-name", "english", T0146.path("real/english.swift"), "-o", work.appending(path: "english").path],
            in: work, "building real/english.swift")
        let english = try W08R.run(work.appending(path: "english"), [], in: work)
        #expect(english.status == 0 && english.standardOutput.split(separator: "\n").count == 3, "real/english: \(english)")
        return english.standardOutput
    }

    @Test(arguments: [[], ["-O"], ["-O", "-wmo"], ["-O", "-wmo", "-Xlinker", "-dead_strip"]])
    func theRealLibrarysWrappersOfTagAndTaskLinkWithTheAnchorsAndGiveTheEnglishTypes(_ clientFlags: [String]) throws {
        guard let library = try Self.library() else { return }
        let work = try W08R.temporaryDirectory("t0146-real")
        defer { try? FileManager.default.removeItem(at: work) }
        let english = try Self.englishTypes(in: work)
        _ = try T0146.implicitImports(["anchors.swift", T0146.path("imports/swiftui.gikh")], output: "anchors.swift", in: work)
        let (result, program) = try Self.build(
            "yiddish", source: "real/yiddish.swift", extra: [work.appending(path: "anchors.swift")], flags: clientFlags + library.link, in: work)
        guard result.status == 0 else {
            Issue.record("real/yiddish.swift with the anchors does not build (\(clientFlags)):\n\(T0146.demangled(result.standardError))")
            return
        }
        let run = try W08R.run(program, [], in: work)
        #expect(run.status == 0, "real/yiddish: \(run)")
        #expect(run.standardOutput == english, "Yiddish:\n\(run.standardOutput)English:\n\(english)")
    }

    // Control (passes before the change, must keep passing): the two-line file of a target that imports
    // nothing affected is not enough.
    @Test func theRealProgramWithoutTheAnchorsDoesNotLink() throws {
        guard let library = try Self.library() else { return }
        let work = try W08R.temporaryDirectory("t0146-real-control")
        defer { try? FileManager.default.removeItem(at: work) }
        _ = try T0146.implicitImports(["plain.swift"], output: "plain.swift", in: work)
        let (result, _) = try Self.build("yiddish", source: "real/yiddish.swift", extra: [work.appending(path: "plain.swift")], flags: library.link, in: work)
        Self.expectUndefinedDescriptors(result, "real/yiddish.swift")
    }

    /// The `nm` cross-check of D-0120 item 1: the descriptors of SDK declarations (not of the wrappers
    /// themselves, whose names hold Hebrew letters) that the library's objects define are exactly the originals
    /// under `anchors:` in bibliotek/manifest.yaml.
    @Test func theLibrarysObjectsDefineSDKDescriptorsExactlyForTheRecordedOriginals() throws {
        guard let library = try Self.library() else { return }
        let work = try W08R.temporaryDirectory("t0146-nm")
        defer { try? FileManager.default.removeItem(at: work) }
        let manifest = String(decoding: try Data(contentsOf: T0146.root.appending(path: "bibliotek/manifest.yaml")), as: UTF8.self)
        // `english: "tag(_:includeOptional:)"` gives the base name `tag`.
        var recorded: [String] = []
        for row in T0146.anchorsSection(of: manifest).split(separator: "\n").dropFirst() {
            guard let range = row.range(of: "english: \"") else { Issue.record("an anchors row without english: \(row)"); continue }
            recorded.append(String(row[range.upperBound...].prefix { $0 != "(" && $0 != "\"" }))
        }
        // Defined symbols only (-U): a reference to a descriptor is not a definition.
        let nm = try T0146.tool(["nm", "-jU", library.products.appending(path: "libביבליאָטעק.a").path], in: work, "nm of the library")
        let descriptors = Set(nm.standardOutput.split(separator: "\n").map(String.init).filter { $0.hasPrefix("_$s") && $0.hasSuffix("QOMQ") }).sorted()
        #expect(descriptors.count > 2, "the library defines opaque type descriptors (its wrappers' own): \(descriptors.count)")
        // One call: a line per symbol, `<symbol> ---> <name>`.
        let demangled = try T0146.tool(["swift-demangle"] + descriptors, in: work, "swift-demangle").standardOutput
        var sdk: [String] = []
        for line in demangled.split(separator: "\n") {
            let name = line.range(of: " ---> ").map { String(line[$0.upperBound...]) } ?? String(line)
            let hebrew = name.unicodeScalars.contains { (0x0590...0x05FF).contains($0.value) || (0xFB1D...0xFB4F).contains($0.value) }
            if !hebrew { sdk.append(name) }
        }
        #expect(sdk.count == recorded.count, "SDK descriptors in the library:\n\(sdk.joined(separator: "\n"))\nrecorded: \(recorded)")
        for base in recorded {
            #expect(sdk.contains { $0.contains(".\(base)(") || $0.contains(".\(base)<") }, "no descriptor of \(base) in the library: \(sdk)")
        }
    }
}
