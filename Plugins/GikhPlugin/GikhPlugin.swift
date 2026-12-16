import Foundation
import PackagePlugin

/// Build-tool plugin (docs/b-to-c.md §9): for every `.gikh` file in a target, runs
/// `gikh transpile-for-build <file.gikh> <workdir>/<stem>.swift [--fallbacks <dir>/gikh-fallbacks.yaml]
/// --target-facts <workdir>/.GikhTargetFacts.txt` and hands the generated Swift to the compiler. The
/// command also writes `<workdir>/<stem>.gikhmap` (the source map), deliberately undeclared: SwiftPM
/// would treat a non-source output as a resource. Before them, one command per target runs the
/// prepass `gikh target-facts` over all the target's `.gikh` files and its plain `.swift` files, whose
/// imports count (§9.1a; task 0213, D-0163 item 5). Generated files live
/// only in the plugin work directory (under `.build/` or Xcode's DerivedData), never in the source
/// tree.
@main
struct GikhPlugin: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) throws -> [Command] {
        guard let target = target as? SourceModuleTarget else { return [] }
        let gikh = try context.tool(named: "gikh").url
        let inputs = target.sourceFiles(withSuffix: "gikh").map(\.url)
        let swiftSources = target.sourceFiles(withSuffix: "swift").map(\.url)
        try Self.rejectBaseNameProblems(inputs)
        var commands = Self.commands(
            gikh: gikh, inputs: inputs, swiftSources: swiftSources, workDirectory: context.pluginWorkDirectoryURL)
        if !inputs.isEmpty, Self.dependsOnBibliotek(target.dependencies) {
            commands.append(
                Self.implicitImportsCommand(gikh: gikh, inputs: inputs, workDirectory: context.pluginWorkDirectoryURL, xcode: false))
        }
        return commands
    }

    /// The product of the generated wrapper library (docs/bibliotek-generator.md §8.3).
    static let bibliotekProduct = "\u{05D1}\u{05D9}\u{05D1}\u{05DC}\u{05D9}\u{05D0}\u{05B8}\u{05D8}\u{05E2}\u{05E7}"

    /// The reserved name of the implicit-imports file (docs/bibliotek-generator.md §16.1 item 3).
    static let implicitImportsName = "_GikhImplicitImports"

    /// The target's base-name problems (GikhBaseNames.swift, D-0067), one per line.
    struct BaseNameProblems: Error, CustomStringConvertible {
        var problems: [GikhBaseNameProblem]
        var description: String { problems.map(\.description).joined(separator: "\n") }
    }

    /// Refuses the target, before any command exists, when two of its `.gikh` files have one base
    /// name (after normalization and case folding) or one has the reserved stem in any case.
    static func rejectBaseNameProblems(_ inputs: [URL]) throws {
        let problems = GikhBaseNames.problems(inGikhFiles: inputs.map(\.path))
        if !problems.isEmpty { throw BaseNameProblems(problems: problems) }
    }

    /// The Swift group's wrapper module, which every other wrapper module depends on and which the
    /// implicit-imports file re-exports (docs/bibliotek-generator.md §16.1a).
    static let swiftWrapperModule = "\u{05F4}\u{05D2}\u{05D9}\u{05DA}"

    /// True when the target depends on the ביבליאָטעק product or on any wrapper module's own
    /// product (one per module, D-0147 item 2; docs/release.md §1.1), directly or through targets.
    static func dependsOnBibliotek(_ dependencies: [TargetDependency]) -> Bool {
        dependencies.contains { dependency in
            switch dependency {
            case .product(let product):
                return product.name.unicodeScalars.elementsEqual(bibliotekProduct.unicodeScalars)
                    || product.targets.contains { reachesSwiftWrapper($0) }
            case .target(let target): return dependsOnBibliotek(target.dependencies)
            @unknown default: return false
            }
        }
    }

    /// True when the target is the Swift group's wrapper module or depends on it through targets.
    static func reachesSwiftWrapper(_ target: Target) -> Bool {
        if target.name.unicodeScalars.elementsEqual(swiftWrapperModule.unicodeScalars) { return true }
        return target.dependencies.contains { dependency in
            if case .target(let next) = dependency { return reachesSwiftWrapper(next) }
            return false
        }
    }

    /// The file's name in an Xcode build. Xcode gives a plugin no package-product dependencies of a
    /// target, so the command runs for every target with `.gikh` files; the name starts with a dot
    /// because such a work directory otherwise holds exactly `<stem>.swift` and `<stem>.gikhmap`
    /// per `.gikh` file (check W04.10), as `targetFactsName` below (D-0122 item 5).
    static let xcodeImplicitImportsName = ".GikhImplicitImports"

    /// `gikh implicit-imports [--if-importable] <workdir>/<name>.swift <every .gikh file of the
    /// target>`: `@_exported import` of the Swift group's wrapper, so every file of the target sees
    /// the Yiddish standard-library names, and the anchors of the wrapper modules the files import
    /// (docs/bibliotek-generator.md §16.1a). Under Xcode the import is conditional
    /// (`--if-importable`), because the target may not link the library.
    static func implicitImportsCommand(gikh: URL, inputs: [URL], workDirectory: URL, xcode: Bool) -> Command {
        let output = workDirectory.appendingPathComponent((xcode ? xcodeImplicitImportsName : implicitImportsName) + ".swift")
        return .buildCommand(
            displayName: "gikh implicit-imports",
            executable: gikh,
            arguments: ["implicit-imports"] + (xcode ? ["--if-importable"] : []) + [output.path] + inputs.map(\.path),
            inputFiles: inputs,
            outputFiles: [output]
        )
    }

    /// The project's fallback file name (`FallbackTable.projectFileName`; the plugin cannot import
    /// GikhCore).
    static let fallbackFileName = "gikh-fallbacks.yaml"

    /// The nearest `gikh-fallbacks.yaml` in the `.gikh` file's directory or one of its ancestors.
    static func fallbackFile(for input: URL) -> URL? {
        var directory = input.deletingLastPathComponent().standardizedFileURL
        while true {
            let candidate = directory.appendingPathComponent(fallbackFileName)
            if FileManager.default.fileExists(atPath: candidate.path) { return candidate }
            let parent = directory.deletingLastPathComponent()
            if parent.path == directory.path { return nil }
            directory = parent
        }
    }

    /// The name (without extension) of the two files the prepass writes (docs/b-to-c.md §9.1a):
    /// `.GikhTargetFacts.txt`, the facts every per-file command reads, and `.GikhTargetFacts.swift`,
    /// the same facts as comment lines. Only the Swift file is declared: a build system orders and
    /// reruns commands by declared files, and a declared output that is no source file would be
    /// taken for a resource. The names start with a dot because the work directory otherwise holds
    /// exactly `<stem>.swift` and `<stem>.gikhmap` per `.gikh` file (D-0015 item 3; check W04.10),
    /// and no `.gikh` file's stem can then clash with them.
    static let targetFactsName = ".GikhTargetFacts"

    /// The prepass, then one command per file. No `.gikh` file: no command. `swiftSources`: the
    /// target's plain `.swift` files, which the prepass reads for their imports only.
    static func commands(gikh: URL, inputs: [URL], swiftSources: [URL], workDirectory: URL) -> [Command] {
        guard !inputs.isEmpty else { return [] }
        let facts = workDirectory.appendingPathComponent(targetFactsName + ".txt")
        let stamp = workDirectory.appendingPathComponent(targetFactsName + ".swift")
        return [targetFactsCommand(gikh: gikh, inputs: inputs, swiftSources: swiftSources, facts: facts, stamp: stamp)]
            + inputs.map { command(gikh: gikh, input: $0, workDirectory: workDirectory, facts: facts, stamp: stamp) }
    }

    /// `gikh target-facts <every .gikh file of the target> <every .swift file of the target> -o
    /// <facts> --stamp <stamp> [--fallbacks <file>]...`, with each fallback file a per-file command
    /// uses, once. A `.swift` file generated by another build plugin is not among the target's
    /// source files here and is not seen (a recorded limit, D-0163 item 5).
    static func targetFactsCommand(gikh: URL, inputs: [URL], swiftSources: [URL], facts: URL, stamp: URL) -> Command {
        var fallbackFiles: [URL] = []
        for input in inputs {
            if let file = fallbackFile(for: input), !fallbackFiles.contains(where: { $0.path == file.path }) {
                fallbackFiles.append(file)
            }
        }
        return .buildCommand(
            displayName: "gikh target-facts",
            executable: gikh,
            arguments: ["target-facts"] + inputs.map(\.path) + swiftSources.map(\.path)
                + ["-o", facts.path, "--stamp", stamp.path] + fallbackFiles.flatMap { ["--fallbacks", $0.path] },
            inputFiles: inputs + swiftSources + fallbackFiles,
            outputFiles: [stamp]
        )
    }

    static func command(gikh: URL, input: URL, workDirectory: URL, facts: URL, stamp: URL) -> Command {
        let output = workDirectory.appendingPathComponent(
            input.deletingPathExtension().lastPathComponent + ".swift")
        var arguments = ["transpile-for-build", input.path, output.path]
        var inputFiles = [input]
        if let fallbacks = fallbackFile(for: input) {
            arguments += ["--fallbacks", fallbacks.path]
            inputFiles.append(fallbacks)
        }
        // The prepass's declared output is an input here, so the prepass runs first and this
        // command runs again when the facts change.
        arguments += ["--target-facts", facts.path]
        inputFiles.append(stamp)
        return .buildCommand(
            displayName: "gikh transpile-for-build \(input.lastPathComponent)",
            executable: gikh,
            arguments: arguments,
            inputFiles: inputFiles,
            outputFiles: [output]
        )
    }
}

#if canImport(XcodeProjectPlugin)
import XcodeProjectPlugin

extension GikhPlugin: XcodeBuildToolPlugin {
    func createBuildCommands(context: XcodePluginContext, target: XcodeTarget) throws -> [Command] {
        let gikh = try context.tool(named: "gikh").url
        let inputs = target.inputFiles.filter { $0.url.pathExtension == "gikh" }.map(\.url)
        let swiftSources = target.inputFiles.filter { $0.url.pathExtension == "swift" }.map(\.url)
        try Self.rejectBaseNameProblems(inputs)
        var commands = Self.commands(
            gikh: gikh, inputs: inputs, swiftSources: swiftSources, workDirectory: context.pluginWorkDirectoryURL)
        // `target.dependencies` is empty for a package product in Xcode 27.2, so the plugin cannot
        // see whether the target links ביבליאָטעק: the file is always generated (D-0122 item 5).
        if !inputs.isEmpty {
            commands.append(
                Self.implicitImportsCommand(gikh: gikh, inputs: inputs, workDirectory: context.pluginWorkDirectoryURL, xcode: true))
        }
        return commands
    }
}
#endif
