# W04 locked tests: report of the test writer

Workspace: `/Users/yankee/Documents/Projects/gikh/.worktrees/w04-tests`. I added files only under `Tests/`. I did not touch `Sources/`, `scripts/` or any existing file under `Tests/`, and I ran no jj or git command that writes. The fixture generator and the verifiers are outside the repository, in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w04-tests/` (`gen.py`, `verify.py`, `inv.py`).

## Files added (50)

| Directory | Files |
|---|---|
| `Tests/Fixtures/W04/lexicon/` | 3 (`canonical.yaml`, `suggested.yaml`, `candidates.yaml`) |
| `Tests/Fixtures/W04/fallbacks/` | 2 (`table.yaml`, `problems.yaml`) |
| `Tests/Fixtures/W04/fallbacks/tasks/` | 9 (`9001-view-body.md`, `9002-scene-body.md`, `9003-runner-run.md`, `90010-decoy.md`, `9005-not-a-fallback.md`, `9006-a.md`, `9006-b.md`, `9007-no-kind.md`, `9008-kind-outside.md`) |
| `Tests/Fixtures/W04/prelude/` | 3 (`_פרוב.swift`, `_פרוב_צוגאב.swift`, `פראסט.swift`) |
| `Tests/Fixtures/W04/corpus/` | 12 (`basics`, `names`, `modules`, `fallback`, `crlf`, `sourcemap`, each `.gikh` + `.expected`) |
| `Tests/Fixtures/W04/builds/wrapper/` | 3 (`Package.swift`, `Sources/״פרוב־יסוד/יסוד.swift`, `Sources/״פרוב־בליקן/בליקן.swift`) |
| `Tests/Fixtures/W04/builds/hello-package/` | 4 (`Package.swift`, `Package.resolved`, `Sources/hello/main.gikh`, `expected-output.txt`) |
| `Tests/Fixtures/W04/builds/hello-app/` | 4 (`project.yml`, `build.sh` (mode 755), `gikh-fallbacks.yaml`, `Sources/main.gikh`) |
| `Tests/Fixtures/W04/builds/error-compile/` | 1 (`main.gikh`) |
| `Tests/Fixtures/W04/builds/error-app/` | 4 (`project.yml`, `build.sh` (mode 755), `gikh-fallbacks.yaml`, `Sources/main.gikh`) |
| `Tests/GikhCoreTests/` | 5 (`W04Support.swift`, `W04_1_Golden.swift`, `W04_2_Fallbacks.swift`, `W04_3_SourceMap.swift`, `W04_5_Diagnostics.swift`) |

That is 45 fixture files and 5 Swift files. The corpus, lexicon and fallbacks files are stored in the `⟨…⟩` notation. The build fixtures are stored decoded (raw scalars), and their directory names hold raw U+05F4 and U+05BE.

## Test functions (as `swift test list` shows them; parameterized tests count once)

| Suite | Functions |
|---|---|
| `W04_1_Golden` | 9 |
| `W04_2_Fallbacks` | 13 |
| `W04_3_SourceMap` | 10 |
| `W04_5_Diagnostics` | 5 |
| **Total new** | **37** |

`swift test list` lists 275 tests: the 238 existing ones plus these 37.

- **W04_1_Golden (9):**
  - golden scalars and bytes (one argument per corpus fixture)
  - directive escaping and `headerLineCount`
  - empty file
  - line structure (one argument per fixture)
  - `ModuleName.compiled` (6 cases)
  - lexer error wrapped
  - `#sourceLocation` refused
  - syntax errors converted anyway
  - Latin names pass through
- **W04_2_Fallbacks (13):**
  - §3.1.1 to §3.1.4
  - §3.2.1, §3.2.2 and §3.2.3
  - §3.2.4 errors (23 cases)
  - §3.2.4 duplicate
  - §3.2.5 merging
  - §3.2.6
  - §3.3.1 and §3.3.2
- **W04_3_SourceMap (10):**
  - §4.1 (one argument per fixture)
  - §4.2 full map
  - §4.3.1 serialized
  - §4.3.2 parse round trip
  - §4.3.3 escapes
  - §4.3.4 malformed (10 cases)
  - a positive control for §4.3.4 (see ambiguity 2)
  - §4.3.5 file names
  - §4.4 invariants (one argument per fixture)
  - §4.5 `gikhPosition` (18 cases)
- **W04_5_Diagnostics (5):**
  - the §6.1 table (13 cases)
  - Also 1 to Also 4

## Commands run (foreground, `NO_COLOR=1`)

- `swift build --build-tests -Xswiftc -warnings-as-errors`: clean, exit 0.
- `swift test --skip '\.W04_[1235]_' -Xswiftc -warnings-as-errors`: "Test run with 238 tests in 21 suites passed".
  - I did not run the new tests. They reach `fatalError("unimplemented: W04")`, as expected.
- `python3 -I scripts/testlock.py verify --tree-only`: 50 problems, every one "file is not locked" for exactly the 50 new files. Nothing else was reported.
- I took a SHA-256 snapshot of the whole tree before and after (pruning `.build`, `.jj`, `.git`). The only difference is the new files. `swift package resolve` created `hello-package/.build`, and I removed it.

## How the fixtures were checked against the plan

1. **Taken from the plan, not retyped.** `gen.py` parses `docs/w04-test-plan.md` and copies each fixture's fenced block verbatim, finding it by the block's label paragraph or `####` heading. Every file ends with exactly one LF.
   - Escaped files are written exactly as the plan's text.
   - Build fixtures are decoded by the strict notation decoder.
   - These were derived by rule, with assertions on the source text:
     - `error-app/Sources/main.gikh`: hello-app's line 13, which must be empty, replaced by the plan's one-line block.
     - `error-app/project.yml` and both `build.sh` files: the `HelloW04`→`ErrorW04` substitutions.
     - Both `gikh-fallbacks.yaml` files: identical copies of the plan's block.
2. **Compared with the designer's scratch implementation** (`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/proto/`):
   - All 6 escaped `.gikh` files are byte-identical to `fx/corpus/`.
   - All 6 decoded `.expected` files are byte-identical to the reference outputs `out/*.swift`.
   - The 3 lexicon files, `table.yaml` and the 3 prelude files are byte-identical.
   - The 4 decoded build `.gikh` files are identical to the decoded `real/*.gikh`, and have 15, 19, 19 and 8 lines.
3. **Scalar sweep of every fixture:**
   - no raw invisible characters in the escaped files;
   - no `⟨`/`⟩` left in the raw files;
   - no presentation forms (U+FB1D–FB4F);
   - no `\u` followed by 4 hex digits;
   - each file ends with a single final LF.

   The keyword spellings in the build fixtures match `Sources/GikhCore/Generated/CompiledKeywordTable.swift`. All 8 (import, struct, let, var, func, return, for, in) are `.canonical` there, with the same scalars as the plan.
4. **The reference maps satisfy my reading of the invariants.** `inv.py` runs the §4.4 invariants, coded as in `W04_3_SourceMap`, over the scratch `out/*.map` for all six fixtures (crlf included), with zero violations. The scratch `sourcemap.map` matches the §4.2 table row for row. The scratch `fallback.map` matches §3.1.1 and §3.1.2 entry for entry.
5. **The goldens type-check.** I ran the W04.1 script's step 2–3 by hand: the prelude modules built with `swiftc -emit-module`, and every decoded `.expected` passed `swiftc -typecheck -swift-version 6 -warnings-as-errors`.
6. **`Package.resolved`** was generated with `swift package resolve --package-path Tests/Fixtures/W04/builds/hello-package`. Its pins are swift-syntax 604.0.0 (050f1a3…) and Yams 6.2.2 (a27b21e…), equal to the root `Package.resolved`.

## Ambiguities and the reading chosen

1. **§0.8 asks for `scripts/test-counts/W04`.** My brief forbids changing anything under `scripts/`, so I did not add it. The orchestrator should add `scripts/test-counts/W04` with **37** when locking.
2. **§4.3.4, "the same with `name2` as kind" and the cases after it.** Applied to the six-field example, these cases would fail on the field count and test nothing. I read them as a valid **seven-field** entry `2\t1\t1\t1\ttext\ta\ta\n` with one field changed:
   - kind `name2`;
   - swiftLine `0`, then `01`;
   - swiftText `a\qb`;
   - swiftText `a\` (a lone backslash before the TAB).

   To prove each of these cases breaks only its one rule, I added one control test function, `theUnchangedSevenFieldMapParses`: the unchanged seven-field map parses to one entry. This is one test function beyond the plan's list. It adds a check and weakens nothing; drop it if the plan's count must be exact.
3. **`error-app/project.yml`'s first comment.** The plan says only "`W04.5, W04.6: … with one deliberate error`". I wrote three comment lines: `# W04.5, W04.6: a SwiftUI app whose only source is a Mode B .gikh file with one deliberate error,` and then the rest of hello-app's comment, re-wrapped. No check reads the comment.
4. **Unspecified `gikhPath`s:**
   - §2.2.4 uses `/l.gikh`;
   - §2.2.5 uses `/s.gikh`;
   - §2.2.7 uses `/n.gikh`. §2.2.7 also checks that `gikhText` equals the word for `x` and `func`.
5. **§3.1.4, the other fields of the one-entry table.** The plan does not give them. I used protocol `״בליק`, `Probe.View`, member `ג\u{05BC}וף`, `body`, task `9001`, and asserted that no `.fallback` entry has swiftText `body`.
6. **§3.2.4, "E with `note: x` added".** I appended `note: x` as the last key of the flow mapping.
7. **§6.1 Also 1, the diagnostic used.** The plan does not give it. I used `/q.gikh:5:1: error: 'body'`. That line has no entries, so the column stays and only the name rule is tested. The expected output is the line unchanged.
8. **§6.1 Also 3.** "Still rewrites `P` lines with `map`" is checked with two §6.1 rows: 3:9 → 3:13, and 2:1 → 2:3 with `'struct'`.
9. **Fixture task files.**
   - Field lines are taken from `tasks/TEMPLATE.md` with `waypoint = "W04"` and a placeholder title.
   - `id` is the file's number, so the decoy has `id = "90010"`.
   - `9008-kind-outside.md` has its `kind = "fallback"` line as the body line after the closing `+++`.
10. **Comparing `SourceLocation`.** `SourceLocation` is ambiguous in test files that import Testing and Foundation, so I used the W02 alias `Loc`, which is `GikhCore.SourceLocation`.
11. **How values are compared.** Enums and structs holding Yiddish (`FallbackEntry`, `FallbackTableError`, `FallbackTaskProblem`, `SourceMapEntry`, `SourceMap`, `BToCError`) are compared through `fp` fingerprints, which hold every string's hex scalars, never through `==`. `LineColumn?` and `SourceMapError` hold no Yiddish and are compared with `==`.

## Differences between the plan and the designer's scratch files

- **Prelude file names.** Scratch has `fx/prelude/פרוב.swift` and `פרוב־צוגאב.swift`; the plan has `_פרוב.swift` and `_פרוב_צוגאב.swift`. Their contents are identical. I followed the plan, because the module name is the file's stem.
- **`gikh-fallbacks.yaml`.** Scratch `real/fallbacks.yaml` has tasks `0049` and `0050` and no trailing comment line. The plan has `0059` and `0060`, the renumbering, plus the comment `# The Yiddish words are fixture placeholders. …`. I followed the plan. `tasks/0059-fallback-view-body.md` and `tasks/0060-fallback-app-body.md` exist with `kind = "fallback"`.
- **Notation of the scratch build fixtures.** Scratch `real/*.gikh` are stored escaped; mine are stored raw, as the plan says. After decoding they are identical.
- Nothing else differs.

## For the implementer and the orchestrator

- Each new suite crashes on `fatalError` until its code is implemented. `FallbackTable.builtIn` is called by a test (`emptyTablesAndTheProjectFileName`), so it must return an empty table, not trap.
- `hello-package/Package.resolved` must change whenever the root package's dependencies change (D-0019 point 1). That is a lock change.
- The §4.4 invariant test splits Mode C lines at `\n`, `\r\n` and a lone `\r`, and counts swift columns in UTF-8 bytes. The `crlf` fixture exercises both.
- `scripts/checks/W04.*.sh` are not my work.

## Blank lines carry RLM

**Changed.** Every blank line of the four build `.gikh` fixtures now holds exactly U+200F followed by LF, and nothing else changed.

- **Your list was exact.** A scan of each file confirmed that these are all of its blank lines, and that no line holds only whitespace or markers:
  - `hello-package/Sources/hello/main.gikh`: lines 2, 5, 10
  - `hello-app/Sources/main.gikh`: lines 2, 10, 13, 18
  - `error-app/Sources/main.gikh`: lines 2, 10, 18 (line 13 is the deliberate error)
  - `error-compile/main.gikh`: lines 2, 7
- **Only those lines differ.** `diff` between before and after shows changes on exactly those lines. The line counts (15, 19, 19, 8) are unchanged, as is the final single LF.
- **The corpus fixtures and their goldens are untouched.**

**Plan updated** (`docs/w04-test-plan.md` §1.6, in this workspace):
- The `hello-package/Sources/hello/main.gikh`, `hello-app/Sources/main.gikh` and `error-compile/main.gikh` blocks show `⟨RLM⟩` on those lines.
- The error-app sentence now reads "line 13 (the blank line, `⟨RLM⟩` alone)".
- A new paragraph, "**Blank lines carry an RLM.**", after "Directory names with ״ and ־ …", says why: `fmt` form, and the W05.6 plugin rejection. It also says the corpus keeps its empty lines.
- The plan is still the source of the fixtures. I re-ran `gen.py` (its one assertion updated to expect `⟨RLM⟩` on hello-app line 13) on a copy of the updated plan, and `diff -r` against `Tests/Fixtures/W04` shows no difference. The one file the plan does not hold, the generated `Package.resolved`, is unchanged.

**Nothing depends on the lines being empty.** I ran the designer's reference implementation (`proto/.build/debug/proto`) on all four files, before and after, with the workspace's real lexicon.
- **One adjustment was needed.** The old proto binary predates the `nonsending` keyword (D-0029), so I removed that one entry from a scratch copy of `suggested.yaml`. That entry cannot affect these files.
- **The baseline matches the designer's.** The "before" outputs are byte-identical to the designer's stored `proto/real/{hello,app,error-app,error-compile}.{swift,map}`, apart from the path label on line 1 of each `.swift` and line 2 of each `.gikhmap`.
- **Mode C and source maps:** byte-identical before and after, for all four files. hello-package has 65 entries, hello-app 58, error-app 66, error-compile 30. A marker-only line produces no token.
- **Program output:** the Mode C is unchanged, so `expected-output.txt` still holds.
- **Map details:**
  - hello-package's 10 keyword/module entries are exactly the §4.6 list.
  - error-compile's `_פרוב_יסוד` is at Mode C 5:28 → `.gikh` 4:23, so the §6.3 position is unchanged.
  - error-app's module token is on Mode C line 14 (`.gikh` line 13) at column 18.
  - hello-app and error-app have `    var body:` on Mode C lines 5 and 15.
- **No Swift test reads the build fixtures.** `grep builds/` in `W04*.swift` finds nothing.
- **The W04 check scripts make no blank-line assumption.** A read-only look at `.worktrees/w04-checks/scripts/checks/W04.*.sh` found none. Their "main.swift has one more line than main.gikh" check is unaffected.

**Re-verified:**
- **Scalar sweep of the four files:**
  - every line starts with U+200F;
  - the RLM-only lines are exactly the lists above;
  - no empty line is left;
  - no notation brackets, no presentation forms, no CR.
- **Build:** `swift build --build-tests -Xswiftc -warnings-as-errors` exits 0.
- **Lock:** `python3 -I scripts/testlock.py verify --tree-only` reports 50 problems, all "file is not locked" for the 50 new files, and nothing else.

VERDICT: TESTS WRITTEN
