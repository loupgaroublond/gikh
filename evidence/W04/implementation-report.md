# W04 implementation report

Implementer: impl-w04 (claude-opus), task 0046. Workspace `.worktrees/w04-impl`. No jj or git command
that writes was run. Nothing under `Tests/`, `scripts/` or `lexicon/` was changed. Under `Spikes/`,
only the authorized change (section 4). No GUI app was launched; W04.4b, W01.6, W01.8 and
`scripts/check.sh` were not run.

## 1. What was built, file by file

| File | What |
|---|---|
| `Sources/GikhCore/ModeC.swift` | `BToC.sourceLocationDirective` (escapes `\` and `"`), `BToC.transpile` (lex; `#sourceLocation` refused at its `#` token; then `ModeCWriter`), `ModuleName.compiled` (״ ־ ׳ → `_`). Public signatures unchanged. |
| `Sources/GikhCore/ModeCWriter.swift` (new, internal) | `ModeCWriter.write`: parses the parse text once, gets names/keyword uses from `ModeBRoles`, applies the tree rules, writes Mode C token by token (BC §3 table) and the source-map entries (BC §5.1), tracking the Mode C position in UTF-8 byte columns with `\n`, `\r\n`, lone `\r` line ends. `ModeCPosition` (shared with `SourceMap`). `TreeRules`: two swift-syntax visitors, imports first (§3.3 rule 1, collects the imported module texts), then qualifications (§3.3 rule 2: member-access base that is a plain `DeclReferenceExpr` without argument names; member-type base that is an `IdentifierType` without generic arguments) and fallbacks (§4.2: struct/class/enum/actor/extension inheritance clause, identifier type or member type's last component; `var`/`let` identifier patterns and `func` names declared directly in the member block or in `#if` clauses at any depth). All comparisons by exact scalars. |
| `Sources/GikhCore/ModeBRoles.swift` | `parse(_:)` split into `parse(_:)` + internal `parse(_:tree:)` so B→C parses only once. Behaviour unchanged (all W03 tests pass). |
| `Sources/GikhCore/SourceMap.swift` | `fileName(forSwiftFile:)`, `serialized()`, `parse(_:)` (splits on line-feed scalars only, seven fields, positive decimals without leading zeros, the four escapes, missing final line end), `gikhPosition(line:swiftColumn:)` (binary search for the last entry starting at or before the position, then BC §6.2 rules 1–4). |
| `Sources/GikhCore/Fallbacks.swift` | `FallbackTable.init(entries:)` (duplicate = same kind, protocol, member by exact scalars), `builtIn` (empty table, does not trap), `load` (W02's `YAMLFile`/`YAMLTopLevel` with `fallbacks` as list key and no tier; per entry unknown keys, missing keys in table order, then each key's YAML kind and rule), `merged(with:)`, `taskProblems(tasksDirectory:)` (`<task>-*.md`; TOML frontmatter between the first two `+++` lines; `kind = "…"` with optional spaces and trailing `#` comment). Internal `FallbackRules`. |
| `Sources/GikhCore/Diagnostics.swift` | `DiagnosticRewriter`: per map an exact-scalar dictionary English run → Yiddish (fallback/module entries without ambiguity, then keyword rows); `rewrite(line:)` (exact `<gikhPath>:` prefix, `N:K: S: ` with S in error/warning/note/remark, column via `gikhPosition`, quoted runs renamed); `rewrite(output:)` keeps `\n`, `\r\n`, `\r`. |
| `Sources/GikhCore/BuildOutput.swift` | Now delegates to `BToC.sourceLocationDirective` (no duplicate escaping); doc comment says it is the W01 API. No caller in the tool any more. |
| `Sources/gikh/BuildCommands.swift` (new) | `transpile-for-build` (real B→C, `--fallbacks` repeated, writes `<stem>.gikhmap` then `<stem>.swift`; errors as `<input>:<line>:<column>: error:`, `<file>:<line>: error:`, `gikh: …`; nothing written on failure; usage exit 64), `compile` (B→C, temp dir under `FileManager.default.temporaryDirectory` i.e. `TMPDIR`, removed by `defer` on every path after creation; `xcrun swiftc -swift-version 6 -diagnostic-style=llvm <tmp>/main.swift -o <exe> <args after -->`, run in the temp dir; stdout+stderr through one pipe, rewritten, written to stderr; exits with swiftc's status), `fallbacks --check`. Error descriptions for `BToCError`/`ModeBError` and `FallbackTableError`. |
| `Sources/gikh/main.swift` | Usage text, dispatch of `fallbacks`; the W01 stub conversion removed. Hand-rolled parsing kept. |
| `Sources/gikh/LexiconCommand.swift` | `describe(_: GikhError)` made internal (was private) so fallback-file errors reuse it. |
| `Plugins/GikhPlugin/GikhPlugin.swift` | Nearest `gikh-fallbacks.yaml` at or above the `.gikh` file's directory (up to `/`): passed as `--fallbacks` and listed in `inputFiles`; output `.swift` declared, `.gikhmap` undeclared. Same command for SwiftPM and Xcode. Task 0016 left alone (BC §9.1 says W04 does not change it). |
| `docs/b-to-c.md` | Settled points written in (section 5, items 1–6); §9.2 (xcodegen `--project-root`) and §9.3 (D-0031 for Xcode) updated for the fixture change. |
| `docs/w04-test-plan.md` | §1.6: the `project.yml` and `build.sh` blocks match the changed fixtures, plus one paragraph saying why (xcodegen relativePath; D-0031). |
| `Spikes/…` | Section 4. |

## 2. Tests and build

`swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`, no warning.

`swift test -Xswiftc -warnings-as-errors` (last lines):

```
✔ Suite W02_11_OtherInvisibleCharacters passed after 1.108 seconds.
✔ Test run with 275 tests in 25 suites passed after 1.108 seconds.
```

## 3. Check scripts

W04 scripts run read-only from `.worktrees/w04-checks/scripts/checks/` with the workspace as current
directory and `GIKH_ROOT=<workspace>` (without it the scripts take the w04-checks tree as root, which
has no W04 fixtures), `NO_COLOR=1`:

| Script | Result (last line) |
|---|---|
| W04.1 | PASS: `6 goldens type-check against the prelude modules` (9 W04_1_ tests passed) |
| W04.2 | PASS: `4 fallback entries across 2 files reference task files of kind fallback`, then `negative control: problems.yaml was refused with exit 1` |
| W04.3 | PASS: `source map verified: 65 entries, 10 keyword/module entries exact, every Mode C token mapped, one directive line, 15 lines` |
| W04.4 | PASS: `the Mode B hello printed exactly expected-output.txt through swift build (no new warnings) and gikh compile; nothing left behind` |
| W04.5 | PASS (with the proposed fixture lock change, section 8): `gikh reported the error at .gikh:4:23 with the Yiddish names; xcodebuild reported it at main.gikh:13`. Lines: `gikh compile: …/error-compile/main.gikh:4:23: error: module '״פרוב־יסוד' has no member named 'ניט־דא'`; `xcodebuild: …/error-app/Sources/main.gikh:13:18: error: module '_פרוב_בליקן' has no member named 'ניט־דא'`. Without the change it failed: `the xcodebuild output has no 'error:' line naming error-app/Sources/main.gikh:13: (lines mentioning the file: none)`. |
| W04.6 | PASS (with the proposed fixture lock change): `all five fixture builds behaved as required and left every file outside .build/ unchanged`. Without it: `hello-app/build.sh failed`. |

Before the change was authorized, the section 6.1 fixture fix was first verified in a scratch mirror of the repository
(`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/w04i/xc/root`: this workspace's `Package.swift`,
`Package.resolved`, `Sources/`, `Plugins/` and a copy of `Tests/Fixtures/W04/builds/` at the same
depth), built only, nothing launched:

- `error-app/build.sh` fails with exactly one error,
  `…/error-app/Sources/main.gikh:13:18: error: module '_פרוב_בליקן' has no member named 'ניט־דא'`
  (the line W04.5 requires; it also shows the plugin found `gikh-fallbacks.yaml` in Xcode, since
  there is no unmet `body` requirement);
- `hello-app/build.sh` succeeds and prints the `.app` path; `main.gikhmap` is in
  `.build/DerivedData/…/BuildToolPluginIntermediates/HelloW04.output/HelloW04/GikhPlugin/`;
- `W04.6.sh` with `GIKH_ROOT` at the mirror passes:
  `all five fixture builds behaved as required and left every file outside .build/ unchanged`.

Earlier non-GUI checks (from this workspace's `scripts/checks/`, `GIKH_ROOT` set):

| Script | Result |
|---|---|
| W01.1 | PASS `Spikes/names builds with warnings as errors; target ״פרוב־מאדול exists and is imported by name` |
| W01.2 | PASS `Spikes/names builds: Date is available to פרוב through ״יסוד alone` |
| W01.3 | PASS `פרוב ran and printed exactly expected-output.txt` |
| W01.3b | PASS `names with ״ and ־ are declared, used, compiled and run` |
| W01.4 | PASS `plugin-hello built from one .gikh, printed exactly expected-output.txt, and left the tree unchanged` |
| W01.5 | PASS `gikh compile produced an executable that printed exactly expected-output.txt; nothing left beside the source` |
| W01.7 | PASS `both builds failed and named the .gikh file and line of the deliberate error` |
| W02.9 | PASS `lexicon/ loads cleanly` |
| W02.10 | PASS `lexicon: the keyword entries build a table with no collision and no missing word` |
| W03.7 | PASS `compiled keyword table is current (122 lines)` |
| W04.0 | PASS `12 W04_0_ tests ran and passed` |

`python3 -I scripts/testlock.py verify --tree-only` (after removing the `.build/` directories the
fixture builds leave under `Tests/` and `Spikes/`, and Xcode's empty `wrapper/.swiftpm/`):

```
locked file changed without a manifest update: Spikes/README.md
locked file changed without a manifest update: Spikes/compile-hello/hello.gikh
locked file changed without a manifest update: Spikes/plugin-hello/Sources/hello/main.gikh
locked file changed without a manifest update: Tests/Fixtures/W04/builds/error-app/build.sh
locked file changed without a manifest update: Tests/Fixtures/W04/builds/error-app/project.yml
locked file changed without a manifest update: Tests/Fixtures/W04/builds/hello-app/build.sh
locked file changed without a manifest update: Tests/Fixtures/W04/builds/hello-app/project.yml
lock: 7 problem(s); first: locked file changed without a manifest update: Spikes/README.md
```

Exactly the authorized Spikes and fixture files (section 8). Note: the W04.3/W04.4 scripts leave `hello-package/.build` (and
the W01 scripts leave Spikes `.build/`s); with them present the verifier reports thousands of
"not locked" files under those `.build/` directories. Possible verifier/script improvement: the
verifier could skip `.build` directories, or the scripts could clean up.

## 4. The Spikes change (proposed lock change, for review; also listed in section 8)

Why: from W04 the plugin and `gikh compile` run B→C on every `.gikh` file, so these files are read
as Mode B, and the Mode B lexer rejects Mode C's `\(` in string text (`backslashInterpolation`,
ML §5.3). BC §9.5 / design decision 30.

```diff
--- Spikes/plugin-hello/Sources/hello/main.gikh
@@ -7 +7 @@
-        "שלום, \(נאמען)!"
+        "שלום, /(נאמען)!"
```
Line 7: Mode B's interpolation; B→C writes it back as `\(`, so the program is unchanged (W01.4 passes).

```diff
--- Spikes/compile-hello/hello.gikh
@@ -14 +14 @@
-    print("גיך \(צײלער.צײלן())")
+    print("גיך /(צײלער.צײלן())")
```
Line 14: same reason (W01.5 passes).

```diff
--- Spikes/README.md
-Nothing here translates anything: the `.gikh` files contain **Mode C** code (valid Swift with
-Yiddish names). The Yiddish words are throwaway placeholders, not lexicon entries.
+Nothing here translates anything: the `.gikh` files hold Swift with English keywords and Yiddish
+names. Since W04 the plugin and `gikh compile` read them as Mode B (docs/b-to-c.md §9.5): English
+keywords and names pass through unchanged, and string interpolation is written Mode B's way, `/(`,
+which B→C turns back into `\(`. The Yiddish words are throwaway placeholders, not lexicon entries.
@@
-  points at the absolute path of the `.gikh` file, line 1, and is otherwise the file's contents.
+  points at the absolute path of the `.gikh` file, line 1, followed by the file's B→C output.
@@
-- **`gikh compile <file.gikh> -o <executable>`**: stub for W01.5. Same conversion, then `swiftc`.
+- **`gikh compile <file.gikh> -o <executable>`**: for W01.5. Same conversion, then `swiftc`.
```
The first hunk is the sentence BC §9.5 names. The other two hunks correct statements about the W01
stub that the real B→C made false (the generated file is no longer "the file's contents"; compile is
no longer a stub). Drop them if the reviewer wants only the one sentence.

The other spike `.gikh` files (`plugin-error`, `xcode-hello`, `xcode-error`, `xcode-yiddish`) need
**no change**: I ran the real `gikh transpile-for-build` on all six spike files and compared the
output after the directive with the file's text (with `/(` → `\(`): identical for every file. None of
their words is a keyword word of the real table, and they contain no other slash. The first-line
comments of the two changed files still say "Mode C"; left as is to keep the change minimal.

## 5. Choices the design and tests did not settle (for DECISIONS.md)

1. **Ambiguous names in diagnostics are left entirely alone** (BC §6.3 step 3). An English text that
   is the `swiftText` of a fallback/module entry with two different Yiddish texts is not replaced by
   the map *nor* by the keyword table. Alt: the literal reading of "keys not already taken by (1)",
   which would let a keyword's Yiddish replace a module/fallback name the map knows is ambiguous.
   Why: that would print a wrong word. `docs/b-to-c.md` §6.3 updated.
2. **Two listed protocols with an entry for the same member: the first protocol in the inheritance
   clause wins, then table order.** Alt: error. Why: deterministic, no fixture needs more; merging
   already forbids true duplicates. BC §4.2 updated.
3. **A duplicate between two fallback files** in `transpile-for-build`/`compile` is reported at the
   second entry's file and line. BC §8.1 updated.
4. **`transpile-for-build` writes the map first, then the `.swift`**, so a `.swift` never exists
   without its fresh map. BC §8.1 updated.
5. **`gikh compile` reads swiftc's stdout and stderr through one pipe** (one stream, interleaved as
   written), runs swiftc with the temp dir as working directory, and accepts `-o`, `--fallbacks` in
   any order after the input file (one input, one `-o`). BC §8.2 updated for the stream.
6. **`gikh fallbacks --check` output**: problems and the final line on standard output (like
   `gikh lexicon --check`); the English side written `<english-protocol>.<english-member>`; a missing
   tasks directory is exit 1. BC §8.3 updated.
7. **B→C parses the parse text once**: internal `ModeBRoles.parse(_:tree:)` added; the tree is also
   read by the B→C rules. Alt: parse twice. Why: cost; no public API change.
8. **`BuildOutput.modeC` kept** (W01 public API, no caller now) and made to use
   `BToC.sourceLocationDirective`. Alt: delete it. Why: smallest change; removing public API was not asked.
9. **Fallback file errors in the CLI reuse W02's `describe(GikhError)`** (made internal), with
   `yamlSyntax` without a line reported at line 1 as BC §8.1 asks.
10. **The plugin searches for `gikh-fallbacks.yaml` up to `/`** literally as BC §9.1 says. Consequence
    worth recording: a stray `gikh-fallbacks.yaml` in a user's home directory would apply to every
    project below it. Alt: stop at the package/repository root. Kept the design's rule.

## 6. Where a test, fixture, script or the design is wrong

1. **Locked fixtures `Tests/Fixtures/W04/builds/hello-app/{project.yml,build.sh}` and
   `error-app/{project.yml,build.sh}` do not build with xcodegen 2.49.0** (the installed version).
   `build.sh` generates the project into `.build/xcode` (`xcodegen generate --project …/.build/xcode`).
   xcodegen rebases file references to the new project location (`path = ../../../wrapper`,
   `../../../../../../..` in the pbxproj) but writes `XCLocalSwiftPackageReference.relativePath`
   verbatim from `project.yml` (`../../../../..`, `../wrapper`), which Xcode resolves relative to the
   project in `.build/xcode`. Evidence (from `error-app/build.sh`):
   `xcodebuild: error: Could not resolve package dependencies: the package manifest at
   '…/w04-impl/Tests/Fixtures/Package.swift' cannot be accessed`, and the pbxproj holds
   `relativePath = ../../../../..;`. The design report says this layout was verified; it does not
   work here. Simply changing the package paths in `project.yml` fails xcodegen's validation
   (`Spec validation error: Invalid local package "wrapper"`). **Fix verified** (section 3): in both
   `project.yml`: `path: ../../../../..` → `path: ../../../../../../..`, `path: ../wrapper` →
   `path: ../../../wrapper`, `- path: Sources` → `- path: ../../Sources`; in both `build.sh`, append
   `--project-root "$FIXTURE/.build/xcode"` to the `xcodegen generate` line (paths in the spec are
   then resolved from the project's own directory, so the raw `relativePath` is right). The plan
   (`docs/w04-test-plan.md` §1.6) shows these files and would change with them. Reported to the
   orchestrator during the run; applied as an authorized proposed lock change (section 8).
2. **Check scripts need `GIKH_ROOT`** when run from another tree (they default to their own
   `../..`). Not a bug for their normal location; noted because the brief's command line omits it.
3. Nothing wrong found in the locked Swift tests: all 37 new tests pass as written; the test writer's
   readings (empty `builtIn`, seven-field malformed cases) are what the code does.

## 7. Known limits

- Everything in BC §3.5 and §4.3 stays as designed (references to a fallback member stay Yiddish;
  only direct conformance is seen; attributes, macros, implicit names pass through).
- Task 0016 (two `.gikh` files with the same stem) is unchanged, as BC §9.1 says.
- Task 0018: with `EXCLUDED_SOURCE_FILE_NAMES` (D-0031) the Xcode app builds print no
  `no rule to process file` warning; `swift build` still prints it for SwiftPM packages, which W04.4's
  current script allows (`no new warnings`).
- The `.gikhmap` is written but nothing reads it from `.build/` yet (W08 tooling, BC §6.1).
- `gikh compile` echoes swiftc's source-line excerpt in Mode C (as BC §6.3 says).

## 8. Proposed lock changes

All seven files below are locked. Each changed only to fix a genuine defect, shown with the exact
failure; nothing else in them changed (file modes of `build.sh` kept, 755). Applied in this
workspace only, for an independent reviewer.

### 8a. The W04 Xcode app fixtures (paths under `Tests/Fixtures/W04/builds/`)

**Genuine defect (paths).** With the original files, `error-app/build.sh` and `hello-app/build.sh`
both fail before compiling:

```
xcodebuild: error: Could not resolve package dependencies:
  the package manifest at '/Users/yankee/Documents/Projects/gikh/.worktrees/w04-impl/Tests/Fixtures/Package.swift' cannot be accessed (/Users/yankee/Documents/Projects/gikh/.worktrees/w04-impl/Tests/Fixtures/Package.swift doesn't exist in file system)
```

The generated pbxproj holds `XCLocalSwiftPackageReference … relativePath = ../../../../..;` and
`relativePath = ../wrapper;`: xcodegen 2.49.0 rebases file references to the project directory
(`.build/xcode`) but copies a local package's path verbatim, so it resolves from the wrong
directory. Rewriting only the package paths is refused by xcodegen (`Spec validation error: Invalid
local package "wrapper"`), because it validates them against the spec directory; hence
`--project-root`, which makes every spec path relative to `.build/xcode`.

**Genuine defect (warning), D-0031.** With the paths fixed but without the setting, the Xcode
build prints `warning: no rule to process file '…/Sources/main.gikh' of type 'text' for architecture
'arm64'` (task 0018); D-0031 decides the Xcode layout sets `EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"` on
the app target (the form verified in `evidence/W04/0018-warning-investigation.md`, X1).

Verified after the change (built only, nothing launched): `hello-app/build.sh` exits 0 and its
output's only `warning:` line is
`appintentsmetadataprocessor[…] warning: Metadata extraction skipped, no AppIntents.framework dependency found`;
the plugin still runs (`PhaseScriptExecution gikh\ transpile-for-build\ main.gikh …`, then
`Compiling main.swift (in target 'HelloW04' …)`, and `main.gikhmap` exists under
`BuildToolPluginIntermediates/HelloW04.output/HelloW04/GikhPlugin/`); the `.app` holds no `.gikh`
file (`find HelloW04.app -name '*.gikh'`: 0). `error-app/build.sh` exits 65 with exactly one error,
`…/error-app/Sources/main.gikh:13:18: error: module '_פרוב_בליקן' has no member named 'ניט־דא'`.
W04.5 and W04.6 pass.

`hello-app/project.yml`:

```diff
--- a/hello-app/project.yml
+++ b/hello-app/project.yml
@@ -8,9 +8,9 @@
     macOS: "27.0"
 packages:
   gikh:
-    path: ../../../../..
+    path: ../../../../../../..
   wrapper:
-    path: ../wrapper
+    path: ../../../wrapper
 settings:
   base:
     SWIFT_VERSION: "6.0"
@@ -26,8 +26,11 @@
     type: application
     platform: macOS
     sources:
-      - path: Sources
+      - path: ../../Sources
         buildPhase: sources
+    settings:
+      base:
+        EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"
     dependencies:
       - package: wrapper
         product: ״פרוב־בליקן
```

`error-app/project.yml` (the same hunks):

```diff
--- a/error-app/project.yml
+++ b/error-app/project.yml
@@ -8,9 +8,9 @@
     macOS: "27.0"
 packages:
   gikh:
-    path: ../../../../..
+    path: ../../../../../../..
   wrapper:
-    path: ../wrapper
+    path: ../../../wrapper
 settings:
   base:
     SWIFT_VERSION: "6.0"
@@ -26,8 +26,11 @@
     type: application
     platform: macOS
     sources:
-      - path: Sources
+      - path: ../../Sources
         buildPhase: sources
+    settings:
+      base:
+        EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"
     dependencies:
       - package: wrapper
         product: ״פרוב־בליקן
```

Reasons, line by line (both files):
- `path: ../../../../..` → `../../../../../../..` (package `gikh`): the repository root, now relative
  to `<fixture>/.build/xcode` (two levels deeper); fixes the defect above.
- `path: ../wrapper` → `../../../wrapper`: the wrapper package, relative to `.build/xcode`; same.
- `- path: Sources` → `- path: ../../Sources`: with `--project-root` the source path is resolved
  from `.build/xcode` too; without this the target would have no sources.
- `settings: base: EXCLUDED_SOURCE_FILE_NAMES: "*.gikh"` (3 added lines, app target): D-0031.

`hello-app/build.sh`:

```diff
--- a/hello-app/build.sh
+++ b/hello-app/build.sh
@@ -8,7 +8,7 @@
 PROJECT="HelloW04"
 
 mkdir -p "$FIXTURE/.build/xcode" || exit 1
-xcodegen generate --spec "$FIXTURE/project.yml" --project "$FIXTURE/.build/xcode" || exit $?
+xcodegen generate --spec "$FIXTURE/project.yml" --project "$FIXTURE/.build/xcode" --project-root "$FIXTURE/.build/xcode" || exit $?
 
 # -skipPackagePluginValidation: a command-line build cannot answer Xcode's plugin trust prompt.
 xcodebuild build \
```

`error-app/build.sh`:

```diff
--- a/error-app/build.sh
+++ b/error-app/build.sh
@@ -8,7 +8,7 @@
 PROJECT="ErrorW04"
 
 mkdir -p "$FIXTURE/.build/xcode" || exit 1
-xcodegen generate --spec "$FIXTURE/project.yml" --project "$FIXTURE/.build/xcode" || exit $?
+xcodegen generate --spec "$FIXTURE/project.yml" --project "$FIXTURE/.build/xcode" --project-root "$FIXTURE/.build/xcode" || exit $?
 
 # -skipPackagePluginValidation: a command-line build cannot answer Xcode's plugin trust prompt.
 xcodebuild build \
```

Reason (both): `--project-root "$FIXTURE/.build/xcode"` makes xcodegen resolve and validate the
spec's paths from the directory the project is generated into, so the verbatim `relativePath` it
writes is correct.

`docs/w04-test-plan.md` §1.6 and `docs/b-to-c.md` §9.2/§9.3 were updated to match (the scripts do not
state these paths; none was touched).

### 8b. The W01 spikes

The three diffs are in section 4. Genuine defect: from W04 these files are read as Mode B, and the
original `\(` in string text is a lexer error. Exact failure with the original
`plugin-hello/Sources/hello/main.gikh` through the real tool:
`…/main.gikh:7:16: error: Mode B writes an interpolation as /( , not \(`, and with the original
`compile-hello/hello.gikh`: `…/hello.gikh:14:16: error: Mode B writes an interpolation as /( , not \(`
(`backslashInterpolation`, ML §5.3; the HEAD versions run through this workspace's `gikh
transpile-for-build`), so W01.4 and W01.5 would fail. The README
sentences changed are the ones the real B→C made false. With the change W01.4, W01.5 and W01.7 pass.

VERDICT: DONE — 275 tests pass
