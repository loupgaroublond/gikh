import Foundation
import GikhCore

// The gikh CLI. Hand-parsed for now (swift-argument-parser comes in a later waypoint).

let usage = """
    usage: gikh transpile-for-build <input.gikh> <output.swift>
           gikh compile <file.gikh> -o <executable>
           gikh lexicon --check <directory>
           gikh lexicon --keyword-table <directory>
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

/// Reads a `.gikh` file and returns its Mode C text with the `#sourceLocation` header.
func modeC(of input: URL) -> String {
    guard input.pathExtension == "gikh" else { fail("not a .gikh file: \(input.path)") }
    let source: String
    do {
        source = try String(contentsOf: input, encoding: .utf8)
    } catch {
        fail("cannot read \(input.path): \(error.localizedDescription)")
    }
    return BuildOutput.modeC(source: source, gikhPath: input.path)
}

func write(_ text: String, to url: URL) {
    do {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url, options: .atomic)
    } catch {
        fail("cannot write \(url.path): \(error.localizedDescription)")
    }
}

func transpileForBuild(_ arguments: [String]) {
    guard arguments.count == 2 else { fail("transpile-for-build takes 2 arguments\n\(usage)", status: 64) }
    let input = absoluteURL(arguments[0])
    let output = absoluteURL(arguments[1])
    write(modeC(of: input), to: output)
}

func compile(_ arguments: [String]) -> Int32 {
    guard arguments.count == 3, arguments[1] == "-o" else {
        fail("compile takes <file.gikh> -o <executable>\n\(usage)", status: 64)
    }
    let input = absoluteURL(arguments[0])
    let executable = absoluteURL(arguments[2])
    let text = modeC(of: input)

    // Intermediate files go to a private temporary directory, never next to the source.
    let temporary = FileManager.default.temporaryDirectory
        .appendingPathComponent("gikh-compile-\(UUID().uuidString)", isDirectory: true)
    defer { try? FileManager.default.removeItem(at: temporary) }
    let swiftFile = temporary.appendingPathComponent("main.swift")
    write(text, to: swiftFile)

    let swiftc = Process()
    swiftc.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
    swiftc.arguments = ["swiftc", swiftFile.path, "-o", executable.path]
    swiftc.currentDirectoryURL = temporary
    do {
        try swiftc.run()
    } catch {
        fail("cannot run swiftc: \(error.localizedDescription)")
    }
    swiftc.waitUntilExit()
    return swiftc.terminationStatus
}

let arguments = Array(CommandLine.arguments.dropFirst())
switch arguments.first {
case nil, "--version":
    print("gikh \(GikhCore.version)")
case "transpile-for-build":
    transpileForBuild(Array(arguments.dropFirst()))
case "compile":
    exit(compile(Array(arguments.dropFirst())))
case "lexicon":
    exit(lexiconCommand(Array(arguments.dropFirst())))
case "-h", "--help", "help":
    print(usage)
default:
    fail("unknown command '\(arguments[0])'\n\(usage)", status: 64)
}
