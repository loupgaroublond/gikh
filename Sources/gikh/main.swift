import Foundation
import GikhCore

// The gikh CLI. Hand-parsed for now (swift-argument-parser comes in a later waypoint).

let usage = """
    usage: gikh transpile-for-build <input.gikh> <output.swift> [--fallbacks <file.yaml>]... [--target-facts <file>]
           gikh target-facts <file.gikh|file.swift|dir>... -o <file> [--stamp <file.swift>] [--fallbacks <file.yaml>]...
           gikh compile <file.gikh|dir>... -o <executable> [--fallbacks <file.yaml>]... [--bibliotek <dir>] [-- <swiftc argument>...]
           gikh fmt <path>...
           gikh fmt -
           gikh verify <path>...
           gikh to-yiddish <path>... [-o <dir>] [--project <dir> --module <name>] [--lexicon <dir>]
           gikh to-english <path>... [-o <dir>] [--project <dir> --module <name>] [--lexicon <dir>] [--index-store <dir>]
           gikh to-hybrid <file>
           gikh to-hybrid <path>... -o <dir> [--fallbacks <file.yaml>]... [--project <dir> --module <name>] [--lexicon <dir>]
                          [--target-facts <file> | --no-target-facts] [--fallback-report <file.tsv>]
                          [--key-path-report <file.tsv>]
           gikh fallbacks --check <tasks-directory> [<file.yaml>...]
           gikh lexicon --check <directory>
           gikh lexicon --keyword-table <directory>
           gikh lexicon --spelling-table <directory>
           gikh lexicon --compiled-lexicon <directory>
           gikh lexicon --add <namespace>.<signature> <yiddish signature> [--note <text>] [--project <dir>] [--lexicon <dir>]
                        [--manifest <file>] [--macros <file>]
           gikh lexicon --scan <path>...
           gikh lexicon --suggest [--from-scan <scan.yaml>] [--lexicon <dir>] [--common-words <file>] [--manifest <file>]
           gikh scan <project> [--built <dir>] [<project> [--built <dir>]]... [--interface <file.swiftinterface>]...
                     [--format table|yaml|diff] [--config <file>] [--manifest <file>] [--macros <file>]
                     [--selection <file>] [--lexicon <dir>] [--cache <dir>] [--dump-index]
           gikh audit --compiled <dir holding the Mode C sources and their index store> [--project <dir>]
                      [--config <file>] [--manifest <file>] [--macros <file>] [--cache <dir>]
           gikh bridge --generate [--check] | --missing-words | --forms [<dir>] | --verify-dictionary
                       | --lexicon-check | --coverage | --diff <old> <new> [--module <name>]
                       | --package-interface ArgumentParser   [--sdk <path>]
           gikh implicit-imports <output.swift> [--if-importable] [--manifest <file>] [<file.gikh|dir>...]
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
case "target-facts":
    exit(targetFactsCommand(Array(arguments.dropFirst())))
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
case "scan":
    exit(scanCommand(Array(arguments.dropFirst())))
case "audit":
    exit(auditCommand(Array(arguments.dropFirst())))
case "fallbacks":
    exit(fallbacksCommand(Array(arguments.dropFirst())))
case "lexicon":
    exit(lexiconCommand(Array(arguments.dropFirst())))
case "implicit-imports":
    exit(implicitImportsCommand(Array(arguments.dropFirst())))
case "bridge":
    exit(bridgeCommand(Array(arguments.dropFirst())))
case "-h", "--help", "help":
    print(usage)
default:
    fail("unknown command '\(arguments[0])'\n\(usage)", status: 64)
}
