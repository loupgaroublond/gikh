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
        return target.sourceFiles(withSuffix: "gikh").map {
            Self.command(gikh: gikh, input: $0.url, workDirectory: context.pluginWorkDirectoryURL)
        }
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
        return target.inputFiles.filter { $0.url.pathExtension == "gikh" }.map {
            Self.command(gikh: gikh, input: $0.url, workDirectory: context.pluginWorkDirectoryURL)
        }
    }
}
#endif
