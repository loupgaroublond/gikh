import Foundation
import GikhCore

// W06 skeleton: `gikh to-yiddish` for Mode A input, `gikh to-english`, `gikh to-hybrid`.
// Specification: docs/a-to-b.md §8 (cited as AB). main.swift dispatches `to-english` and
// `to-hybrid` here, and W05's `toYiddishCommand` (FormatCommands.swift) calls
// `toYiddishFromModeA` for every input that is not Mode C (changes the implementer makes there).

/// `gikh to-yiddish <path>... [-o <dir>] [--project <dir>] [--module <name>] [--lexicon <dir>]`
/// for Mode A inputs (AB §8.2). Returns the exit status (0; 1 on any error; 64 for usage).
func toYiddishFromModeA(_ arguments: [String]) -> Int32 {
    fatalError("unimplemented: W06")
}

/// `gikh to-english <path>... [-o <dir>] [--project <dir>] [--module <name>] [--lexicon <dir>]
/// [--index-store <dir>]` (AB §8.3). Returns the exit status.
func toEnglishCommand(_ arguments: [String]) -> Int32 {
    fatalError("unimplemented: W06")
}

/// `gikh to-hybrid <path>... [-o <dir>] [--fallbacks <file.yaml>]... [--project <dir>] [--module <name>]
/// [--lexicon <dir>]` (AB §8.4). Returns the exit status.
func toHybridCommand(_ arguments: [String]) -> Int32 {
    fatalError("unimplemented: W06")
}
