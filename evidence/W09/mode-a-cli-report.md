# W09a Mode A CLI example: report

Location: `/Users/yankee/Documents/Projects/gikh/.mode-a/cli/` (gitignored).

## What the tool does

`texttool` is a text-statistics and fetch tool with six subcommands:

- `count <files> [--top N] [--json]`: lines, words, characters, longest word, most frequent words; optional JSON.
- `total <json files>`: adds up the JSON written by `count --json` (JSONDecoder, a class with `willSet`/`didSet`).
- `replace <search> <replacement> <file> [--expression] [--ignore-case] [--write]`: find and replace, literal or regular expression, optionally written back through a temporary file.
- `fetch <address> [--excerpt-length N]`: fetches a page with async `URLSession` (a `file://` address works, so it is deterministic), strips script/style/tags with `#/…/#` literals, finds the title with `try Regex(…)`, prints title, word count and excerpt.
- `convert <upper|lower|title|sentence> <file>`: case conversion.
- `report <folder> [--date ISO8601]`: dated report on every `.txt` file in a folder (DateFormatter and `Date.formatted`).

## Files (Swift lines)

| File | Lines |
|---|---|
| Sources/Commands.swift | 199 |
| Sources/TextStatistics.swift | 101 |
| Sources/StringProcessing.swift | 85 |
| Sources/PageFetcher.swift | 63 |
| Sources/FileLoader.swift | 59 |
| Sources/Errors.swift | 33 |
| Sources/TextTool.swift | 23 |
| **Total** | **564** |

Other files: `project.yml` (xcodegen, type `tool`, swift-argument-parser pinned `exactVersion: 1.8.2`, the latest tag; Swift 6 mode, `SWIFT_TREAT_WARNINGS_AS_ERRORS: YES`, deployment target 27.0, product name `texttool`), `Samples/{fox.txt,swift.txt,page.html}`, `run-transcript.sh`, `expected-transcript.txt`, `transcript.txt`, `CHECKLIST.md`, `SYMBOLS.md`, `WORDS.md` (116 words).

## Build

`xcodegen generate && xcodebuild -scheme TextTool -configuration Debug -derivedDataPath .build/dd -skipPackagePluginValidation build` (run inside `.mode-a/cli/`, foreground, by `run-transcript.sh`). Final lines of `.build/build.log`:

```
PruneExplicitPrecompiledModules /Users/yankee/Documents/Projects/gikh/.mode-a/cli/.build/dd/Build/Intermediates.noindex/ExplicitPrecompiledModules

** BUILD SUCCEEDED **
```

Zero compiler warnings: `grep "warning:" .build/build.log` finds nothing. The log does contain three Xcode-tooling lines that include the word "warning" (a `DVTAssertions: Warning`, the CoreDevice plug-in load failure text, and "xcodebuild: WARNING: Using the first of multiple matching destinations"). They come from this machine's Xcode, not from the sources.

## Transcript

`./run-transcript.sh` builds, runs 15 commands (success paths, JSON round trip, in-place write on a copy, regex replace, `file://` fetch, and error paths for a bad address, a missing file, a bad regular expression and a bad date), writes `transcript.txt` (stdout and stderr merged, each followed by `[exit N]`, project path replaced with `<project>`), and diffs it with `expected-transcript.txt`. Result: `Transcript matches.`, exit 0.

## Things to know / unsure about

- Command names, option names and `help` texts are strings, so they are user-visible text to translate; ArgumentParser derives long flag names from property names (`ignoreCase` becomes `--ignore-case`, `excerptLength` becomes `--excerpt-length`), so the Yiddish property names will define the Yiddish flags. `@Flag(name: .customLong("json"))` fixes that one flag explicitly.
- The `#if DEBUG` branch prints `Debug: reading <name>` to stderr; those lines are in the transcript. It is a string to translate too.
- ArgumentParser's own text (`Error:`, `USAGE:`, `OPTIONS:`) is produced by the library and stays English unless a Yiddish layer wraps it.
- `texttool` (product and command name) is an invented compound, not an identifier I declare as code; `TextTool` is the type name. Words in `WORDS.md` come from declared identifiers, parameter names and labels, closure parameters and generic parameters (found by a script and then checked by eye; `json` comes from `asJSON`).
- The Swift type-checker rejected one long expression in the first draft; it was split into a loop and a sort. Nothing else was bent to fit the compiler.
- Unused first-draft idea kept out: no abbreviations, no Objective-C selectors, no bare `/…/` regex literals.

VERDICT: BUILT AND RUN
