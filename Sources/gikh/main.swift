import Foundation
import GikhCore

// The gikh CLI. Hand-parsed for now (swift-argument-parser comes in a later waypoint).

let usage = """
    usage: gikh transpile-for-build <input.gikh> <output.swift> [--fallbacks <file.yaml>]...
           gikh compile <file.gikh> -o <executable> [--fallbacks <file.yaml>]... [-- <swiftc argument>...]
           gikh fmt <path>...
           gikh fmt -
           gikh verify <path>...
           gikh to-yiddish <path>... [-o <dir>] [--project <dir> --module <name>] [--lexicon <dir>]
           gikh to-english <path>... [-o <dir>] [--project <dir> --module <name>] [--lexicon <dir>] [--index-store <dir>]
           gikh to-hybrid <path>... -o <dir> [--fallbacks <file.yaml>]... [--project <dir> --module <name>] [--lexicon <dir>]
           gikh fallbacks --check <tasks-directory> [<file.yaml>...]
           gikh lexicon --check <directory>
           gikh lexicon --keyword-table <directory>
           gikh lexicon --spelling-table <directory>
           gikh lexicon --compiled-lexicon <directory>
           gikh --version
    """

func fail(_ message: String, status: Int32 = 1) -> Never {
    FileHandle.standardError.write(Data("gikh: \(message)\n".utf8))
    exit(status)
}

func absoluteURL(_ path: String) -> URL {
    URL(fileURLWithPath: path, relativeTo: URL(fileURLWithPath: FileManager.default.currentDirectoryPath))
        .standardizedFileURL
}

let arguments = Array(CommandLine.arguments.dropFirst())
switch arguments.first {
case nil, "--version":
    print("gikh \(GikhCore.version)")
case "transpile-for-build":
    exit(transpileForBuild(Array(arguments.dropFirst())))
case "compile":
    exit(compile(Array(arguments.dropFirst())))
case "fmt":
    exit(fmtCommand(Array(arguments.dropFirst())))
case "verify":
    exit(verifyCommand(Array(arguments.dropFirst())))
case "to-yiddish":
    exit(toYiddishCommand(Array(arguments.dropFirst())))
case "to-english":
    exit(toEnglishCommand(Array(arguments.dropFirst())))
case "to-hybrid":
    exit(toHybridCommand(Array(arguments.dropFirst())))
case "fallbacks":
    exit(fallbacksCommand(Array(arguments.dropFirst())))
case "lexicon":
    exit(lexiconCommand(Array(arguments.dropFirst())))
case "-h", "--help", "help":
    print(usage)
default:
    fail("unknown command '\(arguments[0])'\n\(usage)", status: 64)
}
