import Foundation
import GikhCore

// W08 skeleton: the command-line side of `gikh scan`, `gikh audit` and `gikh lexicon --add`,
// `--scan`, `--suggest`. Specification: docs/tooling.md. Dispatch from `main.swift` and
// `LexiconCommand.swift` is added by the implementer (docs/tooling.md §7).

/// `gikh scan <project> [--built <dir>] [<project> [--built <dir>]]… [--interface <file>]…
/// [--format table|yaml|diff] [--config <file>] [--manifest <file>] [--macros <file>]
/// [--selection <file>] [--lexicon <dir>] [--cache <dir>] [--dump-index]` (TL §3.7).
/// Returns the exit status.
func scanCommand(_ arguments: [String]) -> Int32 {
    fatalError("unimplemented: W08")
}

/// `gikh audit --compiled <build dir> [--project <dir>] [--config …] [--manifest …] [--macros …]
/// [--cache <dir>]` (TL §4.5).
func auditCommand(_ arguments: [String]) -> Int32 {
    fatalError("unimplemented: W08")
}

/// `gikh lexicon --add <english> <yiddish> [--note <text>] [--project <dir>] [--lexicon <dir>]
/// [--manifest <file>] [--macros <file>]` (TL §5.2.3).
func lexiconAddCommand(_ arguments: [String]) -> Int32 {
    fatalError("unimplemented: W08")
}

/// `gikh lexicon --scan <path>...` (TL §5.3).
func lexiconScanCommand(_ arguments: [String]) -> Int32 {
    fatalError("unimplemented: W08")
}

/// `gikh lexicon --suggest [--from-scan <scan.yaml>] [--lexicon <dir>] [--common-words <file>]
/// [--manifest <file>]` (TL §5.4.3).
func lexiconSuggestCommand(_ arguments: [String]) -> Int32 {
    fatalError("unimplemented: W08")
}

/// Runs `swift-symbolgraph-extract` for `module` into `cache/<sdkVersion>/` unless the graph is
/// already there, and returns the graph files' paths (TL §3.3, step 3).
func extractSymbolGraphs(
    module: String, sdkPath: String, sdkVersion: String, searchPaths: [String], cache: String
) throws(ToolingError) -> [String] {
    fatalError("unimplemented: W08")
}
