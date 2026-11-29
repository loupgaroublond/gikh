# W07 check scripts — report

Workspace: `/Users/yankee/Documents/Projects/gikh/.worktrees/w07-checks`. Added files only (nothing under `Sources/`, `Tests/`, or any existing `scripts/` or `Spikes/` file). Each script is self-contained (the helper bash and python are inlined; no new shared file). All run as `bash scripts/checks/W07.N.sh` from any cwd, `GIKH_ROOT` honoured (default: the tree the script sits in), all temp files in one `mktemp -d` removed by an EXIT trap, line 2 is `# name:`, the last non-empty line is the failure reason.

## Per script

| Script | Criterion / plan | Preconditions (one-line failure) | Checks | Pass line |
|---|---|---|---|---|
| W07.1.sh | W07.1, plan §3.2 | `bibliotek/{config,selection,manifest}.yaml` non-empty; `Sources/<umbrella>/` exists with ≥1 `.swift`; gikh builds; `gikh bridge` exists (else "gikh has no 'bridge' subcommand yet") | self-test of the independent scan on a sample (struct/class/enum/actor must each match; a typealias + forwarding member must not); `swift build -Xswiftc -warnings-as-errors`; `gikh bridge --generate --check` exit 0; every `interfaces` item of config.yaml is a manifest `inputs` label (sdk path / `clang:<M>` / file path) and the ten frameworks (Swift, Foundation, SwiftUI, SwiftUICore, Charts, SwiftData, AppKit, Observation, ArgumentParser, UniformTypeIdentifiers) each have a label; `gikh bridge --forms` rejects a bad sample (each of the four kinds reported as `type-declaration` against its file) and accepts `Sources/<umbrella>`; independent `grep -E` finds no struct/class/enum/actor declaration (optionally preceded by attributes and modifiers) in the generated sources | `W07.1: every configured interface was read; N generated files hold only typealiases and forwarding members, and no struct, class, enum or actor` |
| W07.2.sh | W07.2, §4.2 | config + manifest present; `Spikes/bibliotek-client/{Package.swift,Sources}` present, Package.swift has `path: "../.."` and the umbrella string; `Sources/<umbrella>` exists | build with warnings as errors; `swift package describe`: manifest modules == config groups (order), each has a Hebrew-only name, `compiled` == name with ״ ־ replaced by `_`, a target of that name at path `Sources/<umb>/<name>`, a `<compiled>.swiftmodule` under the bin path (depth ≤ 3, NFC compare), source whose first code lines are `@_exported import <each module of the group>` then `@_exported import <compiled>` of each re-exported group (config order), manifest re-exports == config; umbrella target at `Sources/<umb>/<umb>` depends on every wrapper target, is a product, its source is exactly `@_exported import <compiled>` per module; then the client (see below) is built with `-warnings-as-errors`, any `warning:` in its log fails; sources contain no `@main`/App. Prints the module table | `W07.2: the library builds warning-free, ...` |
| W07.3.sh | W07.3, §5.2 | config, manifest, `Sources/<umb>`, `lexicon/` | manifest has ≥1 entry and ≥1 module; independent: no duplicate (namespace, English) or (namespace, Yiddish) among entries, no duplicate module names; `gikh bridge --verify-dictionary` exit 0; on a scratch copy of `bibliotek/`, `Sources/<umb>`, `lexicon/` the command passes unchanged (control) and fails when the first entry is deleted and when the Yiddish names of the first two entries are swapped | `W07.3: dictionary 2 derived from Sources/... equals the manifest, ...` |
| W07.4.sh | W07.4, §6.2 | config, manifest (≥1 entry), `bibliotek/macros-and-selectors.yaml`, `lexicon/{canonical,suggested}.yaml` | `gikh bridge --lexicon-check` exit 0 and its output contains a positive number next to the word "word" (§6.2 says it prints the count) | `W07.4: gikh bridge --lexicon-check: ...` |
| W07.5.sh | W07.5, §7.2 | config, selection, manifest, `tasks/` | (1) selection non-empty with a symbol of each of Swift, Foundation, SwiftUI, Charts, SwiftData, AppKit, Observation, ArgumentParser (first namespace component); (2) provisional cross-check (below); (3a) independent coverage from the manifest: each selected symbol is an entry, or unwrapped `no-rename-needed`, or unwrapped with a fallback class (not `deprecated`/`unavailable`); every class used (by those and by any entry's `fallback:`) maps through config `fallbackTasks` to `tasks/<id>-*.md` whose front matter has `kind = "fallback"`; prints counts per reason and class; (3b) `gikh bridge --coverage` exit 0 | `W07.5: every selected symbol is wrapped, needs no rename, or has a fallback task; ...` |
| W07.6.sh | W07.6, §8.2 | tests exist; `bibliotek/{config,macros-and-selectors}.yaml`, `tasks/` | locked suite `W07_6_` ran ≥1 test, all passed (this includes the B→C application on the fixtures); `docs/bibliotek-generator.md` has a heading containing `Dictionary 5: macros and selectors`; dictionary 5 has ≥1 macro; every `task` of every macro and selector is a fallback task; every macro `module` is a config group and every selector `type` starts with a config group; `gikh bridge --lexicon-check` exit 0 (it loads the file) | `W07.6: dictionary 5 is documented, loads, ...` |
| W07.7.sh | W07.7, §9.2 | `Tests/Fixtures/W07/Kit{,-v2}.swiftinterface` | locked suite `W07_7_` ran ≥1 test, all passed; `gikh bridge --diff Kit.swiftinterface Kit-v2.swiftinterface --module Kit` prints exactly the eight lines of §9.1 (`cmp`); the reverse call prints the five/three lines with + and - swapped and re-sorted; a file diffed with itself prints nothing | `W07.7: gikh bridge --diff lists exactly the 5 added and 3 removed symbols; ...` |

## Client fixture `Spikes/bibliotek-client/`
- `Package.swift`: package `bibliotek-client`, `.package(name: "gikh", path: "../..")`, one executable target `client` with `.treatAllWarnings(as: .error)`, depending on the product `ביבליאָטעק` (pointed alef, U+05D0 U+05B8, as in the canonical lexicon).
- `Sources/client/main.swift`: placeholder `import ביבליאָטעק`.
- `README.md`: the contract (new file, since `Spikes/README.md` is locked).
- **The check never builds this directory.** It copies it (minus `.build`, `.swiftpm`) to a temp dir, rewrites `path: "../.."` to the absolute `$GIKH_ROOT`, deletes `Sources/client/*`, writes `main.swift` (`import <umbrella>`; per module `_ = <table symbol>.self` and `_ = <first non-generic top-level Yiddish type>.self`) and `reexport<N>.swift` (imports only the re-exporting wrapper's compiled name, uses the first non-generic type of the re-exported group), builds with `-Xswiftc -warnings-as-errors`. Reason: `Package.resolved` and `.build` would otherwise land in a lock root, and `GIKH_ROOT` could not work. Consequence: no `Package.resolved` is committed (the temp copy resolves by itself); the first run builds swift-syntax and Yams again in the temp dir (slow, minutes).
- The client is built, never run.

## Ambiguities and the reading chosen
1. **Umbrella directory name.** The plan writes `Sources/ביבליאָטעק` (pointed); the fixtures use an unpointed placeholder. Scripts take the umbrella from `bibliotek/manifest.yaml` and use `Sources/<umbrella>`; W07.2 also requires it equals config.yaml's and appears in the client's Package.swift.
2. **W07.1 step 3 label match.** "At least one label naming the framework" is read as a path component or `clang:` prefix followed by `.` or end (`Swift.swiftmodule`, `clang:Foundation`, `ArgumentParser.swiftinterface`); `SwiftUI.…` does not satisfy `Swift`. Stronger than the plan: every configured interface must be an input (exact label), because "reads every interface" is the criterion. Assumes the label formats of BG §9.1.
3. **W07.1 grep.** The plan's regex plus optional leading attributes and `package`; BSD-safe `[[:space:]]`.
4. **W07.7 cmp.** The plan says the `--diff` output is "evidence (not a pass condition beyond exit 0)". I made the byte comparison a pass condition (the criterion is "lists exactly"), plus the reverse and self diff, which follow from §13's rules (a newly deprecated symbol is removed, so in reverse `describe()` is added). If the implementer disputes the reverse expectation it is the `expected-reverse.txt` here-document in W07.7.sh.
5. **W07.2 symbol per module.** "First `kind: type, generic: false` entry in its top-level namespace": top-level namespace = the module's `english`. A group with no such entry fails with a message telling the author to select one (it cannot be proved otherwise). A group missing from the fixed framework table fails likewise.
6. **W07.2 "no warning".** `-warnings-as-errors` plus any `warning:` text in the client's build log fails, so SwiftPM's own warnings (unhandled files, unused dependency) count.
7. **W07.2 source lines.** First code lines are `@_exported import` of the group's modules then of re-exported groups' compiled names (BG §7.4); the plan only names the first part.
8. **W07.4 count.** The plan says the tool prints the number of distinct words; the format is unspecified, so the script requires a positive integer on a line with the word "word" (case-insensitive). If the tool prints it differently, change the `grep -Eiq` in W07.4.sh.
9. **W07.5 step 2 (provisional).** `.mode-a` is `$ROOT/.mode-a` (override `GIKH_MODE_A_DIR`); absent: a `NOTICE` line and a skip, as the plan says; present without `SYMBOLS.md`: fail. A backticked span counts when it is made only of `[A-Za-z0-9_.<>, ?]` and starts upper-case; every upper-case identifier inside it (`String.CompareOptions` gives String and CompareOptions; `Regex<AnyRegexOutput>` both) must be some selection `english` or a config group name. Spans with `(`, a leading `.`/`\`/`@`/`#`, lower-case start are ignored. Not run against the real SYMBOLS.md files (no selection exists yet): expect to adjust the selection, or report if the rule is too strict.
10. **W07.5 independent coverage** re-implements BG §15.2 on top of the tool; `deprecated`/`unavailable` unwrapped symbols fail.
11. **W07.6 "loads".** There is no loader command for dictionary 5 alone; `--lexicon-check` loads it (§14). I additionally require ≥1 macro, module in a config group, task a fallback task.
12. **W07.3 negative self-test** assumes `--verify-dictionary` reads only `bibliotek/`, `Sources/<umbrella>/` and `lexicon/` relative to the cwd (BG §14: "all paths relative to the cwd"). If it also needs something else the control step fails with a message saying so.

## What the implementer must provide
- `bibliotek/{config,selection,manifest,macros-and-selectors}.yaml` in the formats of BG §4, §5, §9.1, §12.1 (flow-style items, one per line; the scripts parse them with a small line parser, not a YAML library); `Sources/<umbrella>/<target>/<target>.swift`, `Package.swift` targets and product as BG §8.3; one `fallback` task file per class in config `fallbackTasks`, and for each task id in dictionary 5.
- `gikh bridge`: `--generate --check`, `--forms <dir>` (non-zero, lines `<file>:<line>: type-declaration: <excerpt>` for a struct, class, enum, actor), `--verify-dictionary`, `--lexicon-check` (prints distinct word count), `--coverage`, `--diff <old> <new> --module M` (stdout exactly the §9.1 text). Unknown subcommand must keep printing "unknown command" (the scripts use it to say the tool is missing).
- `Package.swift` of the root package named `gikh` (the client refers to `package: "gikh"`).
- Lock: add the new files to `Tests/tests.lock`; no `Package.resolved` needed for the client.

## What changes at W08 (docs/tooling.md §3.8)
Only W07.5.sh, only the block between `# W08-REPLACE-BEGIN` and `# W08-REPLACE-END` (step 2, about 30 lines: the `if [ -d "$MODE_A" ] ... fi` block including the notice). Replace it with: build the five Mode A apps with xcodebuild (`<dd-…>` derived-data paths), run `gikh scan .mode-a/cli --built <dd-cli> .mode-a/swiftui --built <dd-swiftui> .mode-a/charts --built <dd-charts> .mode-a/swiftdata --built <dd-swiftdata> .mode-a/viewer --built <dd-viewer> --format diff` and fail if any line starts with `+` (and if the scan exits non-zero). The `MODE_A=` line and the "Mode A absent" skip go; the `.mode-a` apps must then exist (a missing app is a failure, not a notice). Steps 1 and 3 do not change. Nothing else in W07.1–.7 changes at W08 (W08.4 reuses `--generate --check`).

## Validation
- `bash -n` on all seven: clean. Line 2 of each is `# name:`.
- **Real tree today**, `GIKH_ROOT=.../w07-tests` (git status --porcelain and the ignored-file set identical before and after):
  - W07.1–.5 fail at once: `bibliotek/config.yaml does not exist or is empty ...`.
  - W07.6: `the W07_6_ tests failed or crashed (swift test exit 1)` (skeleton `fatalError: unimplemented: W07`).
  - W07.7: `the W07_7_ tests failed or crashed (swift test exit 1)`.
  - Without `GIKH_ROOT` from the w07-checks tree: same one-line reason for W07.1.
- **Mock** (`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w07-checks/mock/`, a SwiftPM package named `gikh` with two hand-written wrappers Swift and Foundation from the plan's forms, a manifest/config/selection/dictionary 5/lexicon/tasks/fixtures, a `gikh` executable that execs `fakegikh.py`, and tests named `W07_6_`/`W07_7_`; `neg.sh` drives mutations): all seven reach their pass line, W07.2 including the real client build (`import` of the umbrella only, warnings as errors). Failures seen (each exit 1 with a one-line reason):
  - W07.1: a generated `struct` (fake `--forms` rejects it); a generated `class` with the fake form check made blind (the independent grep rejects it); a configured interface missing from the manifest inputs; `--generate --check` stale; sources directory missing; config missing.
  - W07.2: `import Foundation` instead of `@_exported import`; umbrella missing a module; wrapper without its re-export import; manifest/config re-export mismatch; module with a Latin name; manifest type absent from the wrapper (client build fails); client fixture missing.
  - W07.3: manifest entry not in the sources (`--verify-dictionary` fails); duplicate Yiddish signature in a namespace; empty entries.
  - W07.4: a word not in the lexicon in the manifest; one in dictionary 5.
  - W07.5: fallback task file missing; task of kind `chore`; selected symbol absent from the manifest; unwrapped without a class; SYMBOLS.md type not selected; `--coverage` failing. No `.mode-a`: prints the NOTICE and passes (as the plan says).
  - W07.6: heading missing; dictionary-5 task of the wrong kind; missing task file.
  - W07.7: wrong diff output.
  - Not validated against the real SDK, real `gikh bridge`, or the real selection and SYMBOLS.md.

## shasum -a 256
```
ceaf9eb02a629796c8d11343e841433a0cc4a00357825455434b4ba051c0b78e  scripts/checks/W07.1.sh
178147c6964793936a5c7222b3f9f031bf05099546bd814ff0225e2d530fd57e  scripts/checks/W07.2.sh
5f2b7231a117e495270c87e86dc2be8a518c8ce6932ff8950d065d5f6de63555  scripts/checks/W07.3.sh
e2fe9d34fb02fef1691d5a0c4ed9473e8bd07d3250ed808f977598f5a5193ee6  scripts/checks/W07.4.sh
60fa7f19cd636def3769798dcdb8dc979f2cbc3ccab4ad9d430a7c6e720bf79b  scripts/checks/W07.5.sh
9172eb032fe6c70b52d4d431224974c583e973e2af220319a9cfc03e7b23606c  scripts/checks/W07.6.sh
d5a5ab8aa07f53222bd150904a60ec03dc681131e2c2df65b417d729697603b3  scripts/checks/W07.7.sh
af430b58922a89a00d7ca4b68afad85ef7581d1d69c640230b8ea5ef7c704794  Spikes/bibliotek-client/Package.swift
3a359c0a227bbaa01da5441314661f9f32808d1318d415f00d11117df94cea41  Spikes/bibliotek-client/README.md
d8727003be89569ba225cdde44f7709ef7bd2982f7756ad2ff9bc49cd947736e  Spikes/bibliotek-client/Sources/client/main.swift
```

VERDICT: CHECKS WRITTEN
