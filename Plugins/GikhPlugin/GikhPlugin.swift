import Foundation
import PackagePlugin

/// Build-tool plugin (docs/b-to-c.md §9): for every `.gikh` file in a target, runs
/// `gikh transpile-for-build <file.gikh> <workdir>/<stem>.swift [--fallbacks <dir>/gikh-fallbacks.yaml]`
/// and hands the generated Swift to the compiler. The command also writes `<workdir>/<stem>.gikhmap`
/// (the source map), deliberately undeclared: SwiftPM would treat a non-source output as a resource.
/// Generated files live only in the plugin work directory (under `.build/` or Xcode's DerivedData),
/// never in the source tree.
@main
struct GikhPlugin: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) throws -> [Command] {
        guard let target = target as? SourceModuleTarget else { return [] }
        let gikh = try context.tool(named: "gikh").url
        let inputs = target.sourceFiles(withSuffix: "gikh").map(\.url)
        try Self.rejectReservedName(inputs)
        var commands = inputs.map {
            Self.command(gikh: gikh, input: $0, workDirectory: context.pluginWorkDirectoryURL)
        }
        if !inputs.isEmpty, Self.dependsOnBibliotek(target.dependencies) {
            commands.append(Self.implicitImportsCommand(gikh: gikh, workDirectory: context.pluginWorkDirectoryURL))
        }
        return commands
    }

    /// The product of the generated wrapper library (docs/bibliotek-generator.md §8.3).
    static let bibliotekProduct = "\u{05D1}\u{05D9}\u{05D1}\u{05DC}\u{05D9}\u{05D0}\u{05B8}\u{05D8}\u{05E2}\u{05E7}"

    /// The reserved name of the implicit-imports file (docs/bibliotek-generator.md §16.1 item 3).
    static let implicitImportsName = "_GikhImplicitImports"

    struct ReservedName: Error, CustomStringConvertible {
        var path: String
        var description: String { "\(path): the name _GikhImplicitImports is reserved for the file gikh generates" }
    }

    static func rejectReservedName(_ inputs: [URL]) throws {
        if let bad = inputs.first(where: { $0.deletingPathExtension().lastPathComponent == implicitImportsName }) {
            throw ReservedName(path: bad.path)
        }
    }

    /// True when the target depends on the ביבליאָטעק product, directly or through targets.
    static func dependsOnBibliotek(_ dependencies: [TargetDependency]) -> Bool {
        dependencies.contains { dependency in
            switch dependency {
            case .product(let product): return product.name.unicodeScalars.elementsEqual(bibliotekProduct.unicodeScalars)
            case .target(let target): return dependsOnBibliotek(target.dependencies)
            @unknown default: return false
            }
        }
    }

    /// `gikh implicit-imports <workdir>/_GikhImplicitImports.swift`: `@_exported import` of the
    /// Swift group's wrapper, so every file of the target sees the Yiddish standard-library names.
    static func implicitImportsCommand(gikh: URL, workDirectory: URL) -> Command {
        let output = workDirectory.appendingPathComponent(implicitImportsName + ".swift")
        return .buildCommand(
            displayName: "gikh implicit-imports",
            executable: gikh,
            arguments: ["implicit-imports", output.path],
            inputFiles: [],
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

    static func command(gikh: URL, input: URL, workDirectory: URL) -> Command {
        let output = workDirectory.appendingPathComponent(
            input.deletingPathExtension().lastPathComponent + ".swift")
        var arguments = ["transpile-for-build", input.path, output.path]
        var inputFiles = [input]
        if let fallbacks = fallbackFile(for: input) {
            arguments += ["--fallbacks", fallbacks.path]
            inputFiles.append(fallbacks)
        }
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
        try Self.rejectReservedName(inputs)
        var commands = inputs.map {
            Self.command(gikh: gikh, input: $0, workDirectory: context.pluginWorkDirectoryURL)
        }
        if !inputs.isEmpty, Self.xcodeDependsOnBibliotek(target.dependencies) {
            commands.append(Self.implicitImportsCommand(gikh: gikh, workDirectory: context.pluginWorkDirectoryURL))
        }
        return commands
    }

    static func xcodeDependsOnBibliotek(_ dependencies: [XcodeTargetDependency]) -> Bool {
        dependencies.contains { dependency in
            switch dependency {
            case .product(let product): return product.name.unicodeScalars.elementsEqual(bibliotekProduct.unicodeScalars)
            case .target(let target): return xcodeDependsOnBibliotek(target.dependencies)
            @unknown default: return false
            }
        }
    }
}
#endif
