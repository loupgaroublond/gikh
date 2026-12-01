# Task 0130, finding F2 (D-0103): implementation (impl-0130)

Workspace `.worktrees/t0130-impl` at head 2fe8b2e6. No jj or git write; nothing under `Tests/`,
`scripts/`, `Spikes/`, `lexicon/`, `bibliotek/`, `Sources/GikhCore/Generated/`, the generator
files or `ModeC*.swift` was touched. No command was refused by the permission system.

## 1. What was done

1. **Refusal of an incomplete store.** `IndexStoreLibrary.unitMainFiles(storePath:)` reads the
   main file of every non-system unit through `gis_unit_main_file` (in the shim, unused until
   now). Public API: `IndexStoreReader.unitFiles(root:)` and
   `IndexStoreCompleteness.missing(sources:unitFiles:)` / `.list(_:)` (the rule of D-0103 by
   top-level directory, a pure function). "Has a unit" is judged from the units' main files with
   their full project-relative paths, never from occurrences, the number of units or a unit's name.
   - `gikh scan --built`: every project is checked against its own store before any symbol graph
     is extracted. Exit 2, empty stdout:
     `gikh: scan: the index store under <--built> is incomplete: no unit for <a>, <b>, <c> and <n> more (the store needs a unit for every source file: index with a build, or with swiftc -c; one swiftc -typecheck over several files records only the last)`.
   - `gikh audit`: every `.swift` file under `--compiled` whose first line is the
     `#sourceLocation` line must have a unit; else exit 2,
     `gikh: audit: the index store under <dir> is incomplete: no unit for the Mode C file <file> (…)`.
2. **Syntactic path.** `T.f(…)` / `T.p` on a framework type name give no `?.T` member row when
   the project declares the name (by name). `T(<labels>)`, `T.init(<labels>)` and the sugared
   forms give no `?.T init(<labels>)` row when an extension of `T` declares an initializer with
   exactly those labels (by type and labels; `Set(minimumCapacity:)` stays). No guessing from a
   USR anywhere (D-0103 item 3).
3. **docs/tooling.md**: new §3.2.4 (rule, message, how to build a complete store, known limit);
   §3.4 (own static members and initializers); §3.7 and §4.5 exit codes; §4.2 (the audit's
   refusal); §9 item 17.

## 2. Files changed (all in the workspace)

```
Sources/GikhCore/IndexStoreLibrary.swift   (unitMainFiles; open/unitNames factored out of occurrences)
Sources/GikhCore/ToolingIndex.swift        (IndexStoreLocator.unitFiles; one error mapping)
Sources/GikhCore/SymbolResolution.swift    (IndexStoreReader.unitFiles, IndexStoreCompleteness)
Sources/GikhCore/SyntacticScanner.swift    (own initializers per extended type; own static members)
Sources/gikh/ToolingCommands.swift         (both refusals; swiftFiles(in:) split out of swiftSources)
docs/tooling.md
evidence/W08/0130-implementation-report.md             (new)
evidence/W08/0130-w09-0-present-lines.log              (new)
evidence/W08/0130-w09-0-replacement-lines.log          (new)
```

## 3. Build, tests, lock

- `swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete! (61.74 sec)`.
- `swift test` (exit 0, no "recorded an issue" line):
  `✔ Test run with 920 tests in 131 suites passed after 11.994 seconds.` Sources were not
  changed after this run (only docs and this report).
- `python3 -I scripts/testlock.py verify`: `lock: 1038 locked file(s) verified`.

## 4. The real checks with the refusal in place

`NO_COLOR=1 scripts/check.sh --only <id>`; W08.1 needs
`GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a` (the workspace has no `.mode-a`;
without it the check says "no Mode A source for cli", which is not about this task).

```
PASS W08.1 gikh scan on the Mode A source of each of the five example apps prints the pinned table, yaml and diff goldens byte for byte, and the yaml loads as a selection
PASS W08.2 gikh lexicon --add rejects a colliding entry …
PASS W08.3 gikh audit --compiled lists the framework symbols a real Gikh build still uses in English that ביבליאטעק does not cover, matching the fixture
PASS W08.4 gikh bridge --generate --check finds the committed ביבליאטעק byte-identical …
PASS W06.9 to-english with an unusable --index-store warns once and goes on without the index …
```

The refusal fired in none of them (xcodebuild and SwiftPM stores have a unit per file).
**One line to know about:** the W08.4 run also printed
`FAIL W08.4 — this check changed files in the working tree; checks must leave the tree as they found it`.
That was me: I edited docs/tooling.md and this report while the check (about 25 minutes of
`gikh bridge --generate --check`) was running, and check.sh fingerprints the tree before and
after. The check's own line is PASS. I did not rerun it (25 minutes of generator for a check
that neither scans nor audits); the orchestrator's run at the merge will show it clean.

## 5. The W09.0 demonstration (scripts/examples/w09-0.sh not edited)

A scratch copy of `scripts/examples/` run with `GIKH_ROOT=<workspace>`,
`GIKH_MODE_A_DIR=/Users/yankee/Documents/Projects/gikh/.mode-a`, `GIKH_EVIDENCE_OUT=<scratch>`;
nothing under `.mode-a` is newer than before the runs. Both runs exit 1 for reasons outside
this task as well (27 Mode C type-check errors in the five apps: other lanes). The scan step:

- **Present lines 66-67** (`evidence/W08/0130-w09-0-present-lines.log`): refused, naming files:
  `gikh: scan: the index store under /private/var/folders/…/gikh-w09.hCyJzC/cli/built is incomplete: no unit for Sources/Commands.swift, Sources/Errors.swift, Sources/FileLoader.swift and 3 more (the store needs a unit for every source file: …)`
  and the script's `FAILED: gikh scan of the five apps failed: …`.
- **Replacement lines of the tests report §2** (`evidence/W08/0130-w09-0-replacement-lines.log`):
  not refused; the scan diff is byte-identical (`cmp`) to
  `evidence/W08/0130-five-apps-scan-with-complete-stores.diff`; its six `+` lines:

```
+  - {namespace: Foundation, english: "UserDefaults"}
+  - {namespace: Foundation.NSRange, english: "init(_:in:)"}
+  - {namespace: Foundation.UserDefaults, english: "set(_:forKey:)"}
+  - {namespace: Foundation.UserDefaults, english: "standard"}
+  - {namespace: SwiftUI.App, english: "init()"}
+  - {namespace: SwiftUI.DismissAction, english: "callAsFunction()"}
```

  So after the lock change W09.0's scan step fails on these six real symbols until tasks 0125
  and the next generator round land, as the task file says.

## 6. Choices no decision settles

1. **Message wording** and the limit of three named files then ` and <n> more` (the tests need
   only `gikh: `, `incomplete`, a missing file; both messages end in the same advice in
   parentheses).
2. **The scan checks all projects first**, before the symbol table is built (a refusal costs no
   symbol-graph extraction). Each project against its own `--built`.
3. **`--dump-index` does not check** (debugging tool; it shows whatever the store holds).
4. **Audit: only Mode C files count** (as the tests report §7.3 proposes), and the walk under
   `--compiled` skips dot directories, `.xcodeproj` directories and package manifests, like the
   scan's. Skipping dot directories is deliberate: a project directory can hold other checkouts
   with their own Mode C plugin outputs (`.worktrees/<x>/.build/…` in this very repository),
   which a walk into dot directories would refuse without reason. Cost: with
   `--compiled <package>` the plugin outputs lie in `.build` and are not checked; with
   `--compiled .build` (what W08.3 passes) they are. Documented in §4.2.
5. **Syntactic, own initializers:** the extended type is read without module qualification or
   generic arguments, and `extension [T]` / `[K: V]` / `T?` count as `Array` / `Dictionary` /
   `Optional`; the sugared call forms (`[T](…)`, `[T].init(…)`) are checked the same way as
   `Array(…)`. Not covered, documented: an own initializer in an extension of a protocol; a call
   with fewer labels than declared. The `? T type` row stays.
6. **Syntactic, own static members:** by name against every declared name of the project
   (locals and parameters included), exactly the set §3.4 already uses for `x.f()`.
7. `IndexStoreCompleteness` is public in GikhCore (the rule is testable without a store); no
   locked test uses it.

## 7. Doubts

- The rule's known limit (D-0103 leaves it): two targets under one top-level directory of which
  one was built are refused. Documented in §3.2.4; not hit by any check.
- A stale Mode C file left in a build directory (a plugin output of a deleted `.gikh` file)
  would make the audit refuse until it is removed. Not seen in W08.3.
- The scan's unit files are compared after the same `/var` ↔ `/private/var` and symlink
  handling as occurrences; a store recording paths through another symlink would be refused
  as "no unit for any source", which is at least loud.
- W08.4's harness line (§4).

## 8. Cleanup

Deleted: the workspace's `.build` and `.swiftpm`, the scratch copies of `scripts/examples/` and
their evidence directories; the W09 scripts removed their own temporary directories. `du -sh`:
workspace 24M, scratch 440K (logs: the test run, the five check tails, the two W09.0 logs).

VERDICT: DONE
