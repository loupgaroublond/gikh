// Shared by the suites of tasks 0157 and 0158 (report: evidence/W09/0157-0158-tests-report.md).
// Fixture: Tests/Fixtures/T0157/ (kit/: the fixture library `Kit`, its interface, configuration and selection;
// lexicon/: placeholder words; clients/: programs and their expected output; expected/: the generated wrapper).

import Foundation
import Testing
import GikhCore

enum T0157 {

    static let fixture = GenFixture(area: "T0157")

    /// The generator on the fixture library.
    static func generation() throws -> BibliotekGeneration { try fixture.generate("kit") }

    /// The generated wrapper of `Kit` (not the umbrella).
    static func wrapper(_ generation: BibliotekGeneration) throws -> GeneratedFile {
        try GenFixture.file(generation, containing: "@_exported import Kit\n")
    }

    /// The lines of `text` from the first line equal to `first` up to and including the next line that is `}` in
    /// column 0: one generated extension block.
    static func block(_ text: String, startingWith first: String, skipping: Int = 0) throws -> [String] {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        var skipped = 0
        for (index, line) in lines.enumerated() where line == first {
            if skipped < skipping {
                skipped += 1
                continue
            }
            guard let end = lines[index...].firstIndex(of: "}") else { break }
            return Array(lines[index...end])
        }
        throw GenFixtureFailure("no block starting with \(first) (after skipping \(skipping))")
    }

    /// Every block of the generated text (blank-line separated) that contains `marker`.
    static func blocks(_ text: String, containing marker: String) -> [String] {
        text.components(separatedBy: "\n\n").filter { $0.contains(marker) }
    }

    /// Every generated block that is an `extension P where … Self == T …` (the extension line says so; a
    /// member's own `where` clause does not count).
    static func selfEqualityBlocks(_ text: String) -> [String] {
        text.components(separatedBy: "\n\n").filter {
            let header = $0.split(separator: "\n", maxSplits: 1).first ?? ""
            return header.hasPrefix("extension ") && header.contains(" where Self == ")
        }
    }

    static func entry(_ manifest: BibliotekManifest, _ namespace: String, _ english: String) throws -> ManifestEntry {
        guard let found = manifest.entries.first(where: { $0.namespace.path == namespace && $0.english.text == english })
        else { throw GenFixtureFailure("the manifest has no entry \(namespace) \(english)") }
        return found
    }

    /// Replaces every «namespace english» by the entry's Yiddish base name and «namespace english N» by its N-th
    /// argument label (as T0151_2_Library does, for any manifest).
    static func filled(_ template: String, manifest: BibliotekManifest) throws -> String {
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
            let yiddish = try entry(manifest, parts[0], parts[1]).yiddish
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

    // MARK: Compiling

    static func firstLines(_ text: String) -> String {
        let lines = text.split(separator: "\n").filter {
            $0.contains("error:") || $0.contains("While ") || $0.contains("signal")
        }
        return lines.prefix(6).map { String($0.prefix(300)) }.joined(separator: " | ")
    }

    @discardableResult
    static func swiftc(
        _ arguments: [String], in directory: URL, _ context: String,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> Bool {
        let result = try W08R.xcrun(["swiftc"] + arguments, in: directory)
        #expect(
            result.status == 0, "\(context): swiftc exit \(result.status): \(firstLines(result.standardError))",
            sourceLocation: sourceLocation)
        return result.status == 0
    }

    /// Compiles, in `work`: the fixture library `Kit` from its source, the generated wrapper of it as its compiled
    /// module (with warnings as errors, as the package builds ביבליאָטעק), and `client` (a template) as an executable
    /// importing both. Runs it and returns its output; nil when a step failed (already recorded).
    static func runFixtureClient(
        _ clientFile: String, generation: BibliotekGeneration, optimized: Bool, in work: URL,
        sourceLocation: Testing.SourceLocation = #_sourceLocation
    ) throws -> String? {
        let mode = ["-swift-version", "5"] + (optimized ? ["-O"] : ["-Onone"])
        try W08R.write(try fixture.text("kit/Kit.swift.txt"), to: work.appending(path: "Kit.swift"))
        guard
            try swiftc(
                mode + ["-parse-as-library", "-module-name", "Kit", "-enable-library-evolution", "-emit-module",
                        "-emit-library", "-o", "libKit.dylib", "Kit.swift"],
                in: work, "the fixture library", sourceLocation: sourceLocation)
        else { return nil }
        let wrapper = try wrapper(generation)
        guard let module = generation.manifest.modules.first(where: { $0.english == "Kit" }) else {
            throw GenFixtureFailure("the manifest has no module for Kit")
        }
        try W08R.write(wrapper.text, to: work.appending(path: "Wrapper.swift"))
        guard
            try swiftc(
                mode + ["-parse-as-library", "-warnings-as-errors", "-module-name", module.compiled, "-I", ".", "-L", ".",
                        "-lKit", "-emit-module", "-emit-library", "-o", "libWrapper.dylib", "Wrapper.swift"],
                in: work, "the generated wrapper", sourceLocation: sourceLocation)
        else { return nil }
        let source = "import \(module.compiled)\n" + (try filled(try fixture.text("clients/\(clientFile)"), manifest: generation.manifest))
        try W08R.write(source, to: work.appending(path: "main.swift"))
        guard
            try swiftc(
                mode + ["-warnings-as-errors", "-I", ".", "-L", ".", "-lKit", "-lWrapper", "-o", "client", "main.swift"],
                in: work, "the client \(clientFile)", sourceLocation: sourceLocation)
        else { return nil }
        let ran = try W08R.run(work.appending(path: "client"), [], in: work)
        #expect(ran.status == 0, "\(ran)", sourceLocation: sourceLocation)
        return ran.status == 0 ? ran.standardOutput : nil
    }

    /// `name: english | wrapper` lines: the two sides of each, by name.
    static func sides(_ output: String) -> [(name: String, original: String, wrapper: String)] {
        output.split(separator: "\n").compactMap { line in
            guard let colon = line.range(of: ": "), let bar = line.range(of: " | ") else { return nil }
            return (String(line[..<colon.lowerBound]), String(line[colon.upperBound..<bar.lowerBound]), String(line[bar.upperBound...]))
        }
    }

    // MARK: The real library

    static func products() throws -> URL { try W08R.gikhExecutable().deletingLastPathComponent() }

    /// `Sources/ביבליאָטעק` of this checkout: every generated `.swift` file, as (path under it, text).
    static func librarySources() throws -> [(path: String, text: String)] {
        let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../Sources").standardizedFileURL
        let library = try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
            .first { $0.lastPathComponent.precomposedStringWithCanonicalMapping == CompiledBibliotek.manifest.umbrella.precomposedStringWithCanonicalMapping }
        guard let library else { throw GenFixtureFailure("no directory \(CompiledBibliotek.manifest.umbrella) under Sources") }
        var result: [(String, String)] = []
        for directory in try FileManager.default.contentsOfDirectory(at: library, includingPropertiesForKeys: nil) {
            for file in (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
            where file.pathExtension == "swift" {
                result.append((directory.lastPathComponent + "/" + file.lastPathComponent, String(decoding: try Data(contentsOf: file), as: UTF8.self)))
            }
        }
        return result.sorted { $0.0.unicodeScalars.lexicographicallyPrecedes($1.0.unicodeScalars) }
    }

    /// The symbols a function of an `-emit-sil` output references with `function_ref`, in order, each with the
    /// compiler's comment above it; closures (the comment says `closure #`) left out. `name` is the function's
    /// name as its header comment writes it (`// probe1()`).
    static func references(of name: String, inSIL sil: String) throws -> [String] {
        let lines = sil.split(separator: "\n", omittingEmptySubsequences: false)
        guard let header = lines.firstIndex(where: { $0 == "// \(name)" }) else {
            throw GenFixtureFailure("the SIL has no function \(name)")
        }
        var result: [String] = []
        var comment = ""
        for line in lines[header...] {
            if line.hasPrefix("} // end sil function") { break }
            let trimmed = line.drop { $0 == " " }
            if trimmed.hasPrefix("// function_ref ") {
                comment = String(trimmed.dropFirst("// function_ref ".count))
            } else if let at = trimmed.range(of: "function_ref @") {
                let symbol = trimmed[at.upperBound...].prefix { $0 != " " && $0 != ":" }
                if !comment.contains("closure #") { result.append("\(comment) [\(symbol)]") }
                comment = ""
            }
        }
        return result
    }
}
