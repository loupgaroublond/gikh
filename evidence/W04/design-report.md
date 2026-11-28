# W04 design report

Designer: design-w04 (claude-opus), task 0044. Workspace `.worktrees/w04-design`. No jj or git
command was run; nothing under `Tests/`, `scripts/` or `lexicon/` was touched.

## 1. Files created

| File | What |
|---|---|
| `docs/b-to-c.md` | the B→C design: pipeline, Mode C, fallbacks, source map, diagnostics, dictionaries at this stage, CLI, plugin contract, wrapper modules, effect on the W01 spikes |
| `docs/w04-test-plan.md` | the test plan for W04.1–W04.6: every fixture in full, expected outputs, Swift tests and the scripts `W04.1`, `W04.2`, `W04.3`, `W04.4`, `W04.4b`, `W04.5`, `W04.6` |
| `Sources/GikhCore/ModeC.swift` | `ModeCDictionaries`, `BToCError`, `ModeCFile`, `BToC` (`headerLineCount`, `sourceLocationDirective(gikhPath:)`, `transpile(_:gikhPath:dictionaries:)`), `ModuleName.compiled(_:)` |
| `Sources/GikhCore/SourceMap.swift` | `SourceMapEntryKind`, `SourceMapEntry`, `LineColumn`, `SourceMapError`, `SourceMap` (`fileName(forSwiftFile:)`, `serialized()`, `parse(_:)`, `gikhPosition(line:swiftColumn:)`) |
| `Sources/GikhCore/Fallbacks.swift` | `FallbackKind`, `FallbackEntry`, `FallbackTableError`, `FallbackTaskProblem`, `FallbackTable` (`init(entries:)`, `builtIn`, `projectFileName`, `load(_:)`, `merged(with:)`, `taskProblems(tasksDirectory:)`) |
| `Sources/GikhCore/Diagnostics.swift` | `DiagnosticRewriter` (`init(sourceMaps:keywords:)`, `rewrite(line:)`, `rewrite(output:)`) |
| `tasks/0059-fallback-view-body.md`, `tasks/0060-fallback-app-body.md` | the two real fallbacks the W04 build fixtures use (kind `fallback`, waypoint W11); the fixtures' `gikh-fallbacks.yaml` names them. **Renumber both and the two fixture files together if these ids collide with tasks created elsewhere.** |
| `evidence/W04/design-report.md` | this report |

Every new function body is `fatalError("unimplemented: W04")`. No existing file in `Sources/`
changed.

**Build and tests** (foreground, `NO_COLOR=1`, after the skeleton was written):

- `swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete! (25.42 sec)`, no
  warning, no error.
- `swift test -Xswiftc -warnings-as-errors`: `✔ Test run with 193 tests in 16 suites passed`.
- `python3 -I scripts/validate_tasks.py`: `task validator: 44 task file(s) valid` (with 0059 and
  0060).

**Verification done while designing** (scratch work outside the repository, in the job's tmp
directory): a reference implementation of BC §2–§5 on top of the W03 code produced every golden
and source map in the plan (the plan's blocks were then compared to those files by script: all
equal); every golden type-checks with `swiftc -swift-version 6 -warnings-as-errors` against the
prelude modules; the Mode C of the build fixtures was built and run through SwiftPM (executables
and a Yiddish-named wrapper package), through `swiftc` with a static `lib_פרוב_יסוד.a`, and through
xcodegen + xcodebuild (Xcode 27.2) with a local Yiddish-named package, the project generated into
`.build/xcode`; the SwiftUI app launched and stayed running; the deliberate errors gave exactly
one error each at the lines and Mode C columns the plan states; an Xcode build-tool plugin found a
`gikh-fallbacks.yaml` in an ancestor directory and its command wrote an undeclared side file.

## 2. Decisions the design doc does not settle (for DECISIONS.md)

Each: the choice; alternatives; why.

1. **Mode B line L is Mode C line L + 1; one `#sourceLocation(file:line: 1)` at the top maps every
   line.** Alt: a directive per line or per changed region. Why: B→C is token-for-token, so line
   structure is free to keep; one directive maps every line (W04.3) including inside multi-line
   tokens; the compiler's line is then the `.gikh` line in Xcode too; column mapping becomes a
   lookup within one line (BC §1.1).
2. **A `#sourceLocation` in Mode B is an error** (`BToCError.sourceLocationDirective`). Alt: allow
   it. Why: it would silently break every later position.
3. **Mode C is written token by token: keyword uses in English, every other word exactly as in
   Mode B** (Latin words included), other tokens as their W03 parse-text output. Alt: rename or
   reject Latin. Why: the design doc's "keep Yiddish wherever the compiler accepts it"; rejecting
   Latin is W05 `verify`'s job (ML §6).
4. **Bidi markers inside string text, comments and regex literals stay in Mode C.** Alt: strip
   every marker. Why: they are part of the string's value; the design doc never changes string
   text. Code markers are all removed.
5. **Line ends are copied as they are** (`\r\n`, lone `\r`); the directive ends in `\n`; no final
   newline is added. Alt: normalize to `\n`. Why: byte-exact B→C→B (W05) and the 1:1 line rule.
6. **`ModuleName.compiled` replaces exactly ״, ־ and ׳ with `_`.** Alt: SwiftPM's full C99
   table. Why: those are the only scalars of Gikh's orthography outside C99's identifier set;
   verified against SwiftPM's `_פרוב_מאדול`.
7. **Module rewriting applies to the first component of every `import` and to qualifications by an
   imported module** (base of a member access or of a member type, whose text equals an imported
   module's). Not after a dot, not in `#if canImport`, shadowing ignored. Alt: rewrite only imports
   (D-0022 names qualifications too); rewrite every occurrence of the text (would hit members).
   Why: D-0022, kept syntactic.
8. **`Type`/`Protocol` after a dot are written in English** (swift-syntax makes them identifiers).
   Why: ML §8.5 note; Swift needs the keyword.
9. **One fallback kind, `requirement`: a member declared directly in a type or extension that
   lists the protocol (identifier type or member type's last component), including inside
   `#if` clauses; declarations only; base names only.** Alt: rename references too; detect
   conformance semantically. Why: the design doc's "in conformance context only"; syntax only;
   W04.2 needs no more. Limits are written into tasks 0059/0060 (BC §4.3).
10. **Fallback entries are keyed by both the Yiddish names (matched) and the English names
    (recorded).** Alt: English only, resolved through dictionary 2. Why: dictionary 2 does not
    exist in W04; W07 can add a consistency check without a format change.
11. **The fallback table = a built-in table (empty in W04, generated in W07) merged with a
    project's `gikh-fallbacks.yaml`.** Duplicates are errors. Alt: a compiled-in table with
    fixture words; suggested real words for `View`/`body`. Why: the compiled table must not hold
    placeholder words, and the W04 build fixtures need real fallbacks before ביבליאטעק exists;
    the design doc lets projects add ביבליאטעק extensions, which may need fallbacks.
12. **The plugin finds `gikh-fallbacks.yaml` as the nearest one at or above the `.gikh` file's
    directory.** Alt: the plugin context's package/project directory. Why: the Xcode fixtures
    generate their `.xcodeproj` into `.build/xcode` (W04.6), so the project directory is not the
    project root; one rule serves SwiftPM and Xcode (verified in Xcode).
13. **The fallback file follows W02's YAML conventions; `FallbackTableError.file` wraps W02's
    `GikhError` cases.** Alt: a new error family for everything. Why: reuse of `YAMLFile` and of
    tested conventions; `GikhError` cannot gain cases.
14. **Fallback words are not checked against the lexicon in W04.** Why: the table is not one of
    dictionaries 1, 2, 3, 5; the fixture words are placeholders; in W07 the built-in entries come
    from dictionary 2 words, which are checked.
15. **A fallback's task is `tasks/<id>-*.md`, exactly one file, whose TOML frontmatter has
    `kind = "fallback"`; `gikh fallbacks --check <tasks-dir> [files]` reports problems.** Why:
    W04.2's third bullet as a reusable check; the Swift test uses a fixture tasks directory.
16. **The source map has one entry per lexer token except markers, whitespace and line ends; it is
    a tab-separated text file `<stem>.gikhmap` next to the Mode C file, with four escapes.** Alt:
    JSON; one entry per name only. Why: "every Mode C token" (W04.3); readable and diffable; Python
    reads it with `split`; no encoder options.
17. **The map is an undeclared output of the plugin command.** Alt: declare it. Why: SwiftPM
    treats a non-source output as a resource and would give the target a resource bundle.
18. **Units: Mode C columns in UTF-8 bytes (the compiler's), `.gikh` columns in Unicode scalars,
    markers and points counted (`TextPosition.column`).** Alt: UTF-16 or visible characters for
    the `.gikh` column. Why: consistency with W02/W03 positions (question Q2 below).
19. **The column algorithm** (BC §6.2): inside an identical token, walk; inside a changed token,
    its start; in a gap, the next token; after the last, its end; else unchanged.
20. **Diagnostics are rewritten only on `<gikhPath>:N:K: severity: ` lines; inside `'…'` spans,
    whole runs are replaced from the file's fallback and module entries, then from the keyword
    table; ambiguous names are left.** Alt: rewrite whole messages; rewrite stdlib names. Why:
    precise and testable; dictionary 2 does not exist for stdlib names.
21. **`gikh compile` takes one file, uses a temporary directory it removes, passes
    `-swift-version 6 -diagnostic-style=llvm`, writes rewritten diagnostics to standard error and
    exits with swiftc's status; arguments after `--` go to swiftc** (how a wrapper module is linked
    until ביבליאטעק exists). Alt: write intermediates into `.build/`; search for modules itself.
    Why: the design doc's "standalone, single files"; same language mode as the other paths;
    W07 adds ביבליאטעק's flags without changing the command line.
22. **`transpile-for-build` fails on lexer and fallback-file errors with
    `<file>:<line>:<column>: error:`, writes nothing then; syntax errors are left to the compiler.**
    Why: the build shows the error at the `.gikh` position; the compiler's own message for a syntax
    error is better than swift-syntax's and is mapped anyway.
23. **Dictionaries at this stage** (BC §7): names stay as written; dictionary 2 contributes nothing
    in W04 (framework names stay as written, which is also what they do after W07); dictionary 3 is
    not used by B→C; dictionary 5 is W07, and `ModeCDictionaries` gains a property then.
24. **The W04 build fixtures use a fixture wrapper package (two modules named `״פרוב־יסוד` and
    `״פרוב־בליקן`) standing in for ביבליאטעק**: typealiases and `@_transparent` forwarders, plus a
    forwarder for `App.main()` so the app starts without `@main`; body types are concrete
    (`״פענצטער־גרופע<…>`, `AnyView`) so no suggested keyword (`some`) is needed; keywords are
    canonical only. Why: Mode B must be 100% Yiddish and compile before W07; canonical words change
    only with the user, so locked fixtures stay stable; proves D-0022 in all three paths (task 0017).
25. **Xcode fixtures generate their `.xcodeproj` into `<fixture>/.build/xcode`** and DerivedData
    into `<fixture>/.build/DerivedData`. Why: W04.6 (verified: nothing outside `.build/`).
26. **W04.6 snapshots every file in the repository except under `.git`, `.jj` and `.build`
    directories, ignored files included, and counts files, not directories.** Why: `git status`
    hides ignored strays; Xcode leaves empty `.swiftpm/xcode/` directories in local packages.
27. **W04.4 is split into W04.4 (swift build, gikh compile) and W04.4b (xcodebuild, launch,
    screenshot)**, as W01.3/W01.3b, so the GUI part can wait for an unlocked screen.
28. **W04.1's script also type-checks every golden** against a prelude of fixture modules. Why:
    "real Mode B code compiles" should hold for the goldens, not only the hello.
29. **New error family `BToCError`** wrapping `ModeBError`. Why: typed throws, and `GikhError` and
    `ModeBError` cannot gain cases.
30. **The W01 spike fixtures `plugin-hello` and `compile-hello` must change `\(` to `/(`** when B→C
    replaces the W01 stub (BC §9.5), with `Spikes/README.md` updated. Why: the Mode B lexer rejects
    `\(` in string text (ML §5.3); "later waypoints never break earlier checks".
31. **Tasks 0059 and 0060** (fallbacks for `View.body` and `App.body`, waypoint W11) are created
    with the design, since the build fixtures need real tasks to reference.

## 3. Open questions for the user (none blocks; the design uses the tentative answer)

- **Q1. References to a fallback member.** Only the declaration of `גוף` becomes `body`;
  `x.גוף` elsewhere stays Yiddish and does not compile (B→C cannot know `x`'s type). *Tentative:*
  accept for now; fix with the compiler index (W06) or in W11; recorded in tasks 0059/0060.
- **Q2. The column in `<file>.gikh:N:M`** counts Unicode scalars, including the invisible markers
  at the start of every line (so the first visible character of a line is column 3).
  *Tentative:* scalars, as every Gikh position. Alternatives: visible characters only, or UTF-16
  (what some editors count).
- **Q3. A project-level `gikh-fallbacks.yaml`.** A new file the design doc does not mention, named
  in English like `Package.swift`. *Tentative:* keep it, for project ביבליאטעק extensions and for
  fixtures before W07.
- **Q4. Markers typed inside string text are kept in Mode C.** *Tentative:* yes, because they are
  part of the string's value.
- **Q5. `gikh compile` and modules before W07.** *Tentative:* the caller passes `-- -I … -L … -l…`;
  W07 makes ביבליאטעק automatic.
- **Q6. `@main` and other attributes** are not translated in W04 (dictionary 5, W07). *Tentative:*
  the W04 SwiftUI fixture starts through a forwarder for `App.main()`.

## 4. Contradictions and gaps found in the design doc

1. "`אימפּאָרט ״יסוד` … compiles as `import ״יסוד` in Mode C with no translation" contradicts the
   toolchain; settled by the user in D-0022 (B→C writes `_יסוד`).
2. "Bidi markers: none" in Mode C versus "the text inside string literals … is never touched": a
   marker typed inside a string must be one or the other. W04 keeps string text (decision 4).
3. "For every Mode C token it records the matching `.gikh` position and Yiddish word": most tokens
   (punctuation, numbers, string parts) have no Yiddish word; the map records the Mode B text.
4. "`body` becomes `body` in Mode C, in that context only": taken literally, references to the
   member in other contexts stay Yiddish and do not compile (Q1).
5. `@main` is listed both as a fallback (B→C in stages, step 2) and under dictionary 5 (macros).
   W04 avoids it; W07 must say which mechanism owns it.
6. "`gikh compile main.gikh` … links ביבליאטעק" cannot hold before W07 (Q5).
7. "Members that forward … with the same signature": variadic functions such as `print` cannot be
   forwarded with the same signature in Swift. A W07 generator issue; the W04 fixture simplifies.
8. "Every Yiddish word in dictionaries 1, 2, 3 or 5 must be in the lexicon": the fallback table is
   none of them (decision 14).
9. "Mode C files are generated into `.build/` (the SwiftPM plugin work directory)": in Xcode the
   work directory is DerivedData; the W04 fixtures put DerivedData and the project under `.build/`.
10. Task 0018 ("no `warning:` line") will also meet Xcode's
    `appintentsmetadataprocessor … warning: Metadata extraction skipped`, which is not about
    `.gikh` files. Excluding the `.gikh` file from a SwiftPM target and finding it from the plugin
    does not work (SwiftPM drops a target with no sources; tried).
11. The W01 spikes' `.gikh` files hold Mode C, which stops being accepted once B→C runs on them
    (decision 30).

## 5. What the test writer must know

- The plan's corpus, maps, positions and rewritten diagnostics were produced by a reference
  implementation and checked; copy them exactly (scalars), and verify each fixture file by a byte
  or scalar dump after writing it. Never write `\u` followed by four hex digits without braces.
- Corpus fixtures are stored in the `⟨…⟩` notation and decoded by a W04 copy of W03's decoder.
  **Build fixtures (`Tests/Fixtures/W04/builds/`) are stored raw**, because the real `gikh` reads
  them; generate them from the notation by script.
- The build fixtures use the **real canonical keyword spellings** with points; check them against
  `Sources/GikhCore/Generated/CompiledKeywordTable.swift`.
- Swift tests never read `lexicon/` or `tasks/` (a fixture tasks directory exists for
  `taskProblems`); the scripts use the real tool and the real `tasks/`.
- `hello-package/Package.resolved` must be generated (`swift package resolve`) and committed; the
  wrapper package has no dependencies and needs none.
- The fixtures' `gikh-fallbacks.yaml` reference tasks 0059 and 0060; keep them in step if renumbered.
- `W04.4b.sh` needs an unlocked screen (D-0015 point 8); the other scripts do not.
- The implementer must also make the W01 spikes Mode B-compatible (decision 30) or W01.4/W01.5
  fail once B→C replaces the stub.

VERDICT: DESIGN COMPLETE
