import Foundation
import PackagePlugin

/// Build-tool plugin: for every `.gikh` file in a target, runs
/// `gikh transpile-for-build <file.gikh> <workdir>/<name>.swift`
/// and hands the generated Swift to the compiler. Generated files live only in the plugin work
/// directory (under `.build/` or Xcode's DerivedData), never in the source tree.
@main
struct GikhPlugin: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) throws -> [Command] {
        guard let target = target as? SourceModuleTarget else { return [] }
        let gikh = try context.tool(named: "gikh").url
        return target.sourceFiles(withSuffix: "gikh").map {
            Self.command(gikh: gikh, input: $0.url, workDirectory: context.pluginWorkDirectoryURL)
        }
    }

    static func command(gikh: URL, input: URL, workDirectory: URL) -> Command {
        let output = workDirectory.appendingPathComponent(
            input.deletingPathExtension().lastPathComponent + ".swift")
        return .buildCommand(
            displayName: "gikh transpile-for-build \(input.lastPathComponent)",
            executable: gikh,
            arguments: ["transpile-for-build", input.path, output.path],
            inputFiles: [input],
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
