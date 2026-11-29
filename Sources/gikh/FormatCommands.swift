import Foundation
import GikhCore

// W05 skeleton: the commands `gikh fmt`, `gikh verify`, `gikh to-yiddish` (Mode C input), and the
// build-form check of `transpile-for-build` and `compile`. Specification: docs/fmt-and-verify.md
// ("The command line", "The build tools"). main.swift dispatches to these (a change the
// implementer makes there).

/// `gikh fmt <path>...` and `gikh fmt -`. Returns the exit status (0, 1, or 64 for usage).
func fmtCommand(_ arguments: [String]) -> Int32 {
    fatalError("unimplemented: W05")
}

/// `gikh verify <path>...`. Returns the exit status (0, 1, or 64 for usage).
func verifyCommand(_ arguments: [String]) -> Int32 {
    fatalError("unimplemented: W05")
}

/// `gikh to-yiddish <file.swift>`: Mode C with its `.gikhmap` → Mode B on standard output.
func toYiddishCommand(_ arguments: [String]) -> Int32 {
    fatalError("unimplemented: W05")
}

/// Called by `transpile-for-build` and `compile` before B→C: if `source` is not in build form,
/// prints `BuildForm.errorLine(input:position:)` (or the lexer error line) to standard error and
/// exits 1 without writing anything.
func requireBuildForm(_ source: String, input: URL) {
    fatalError("unimplemented: W05")
}
