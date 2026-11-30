# Task 0116: implementation (impl-0116)

Author: impl-0116 (claude-opus-5-5). Workspace `.worktrees/t0116-impl` (change rqlzrmru, on
9ab8d65). Task `tasks/0116-w08-review-follow-ups.md`; decisions D-0072, D-0077. I did not read
or use the tests author's prototype. No jj/git write, no locked file touched, no `lexicon/` file
touched, no check script written.

## 1. Files changed (`jj diff --name-only`)

```
Sources/GikhCore/Audit.swift
Sources/GikhCore/LexiconEditing.swift
Sources/GikhCore/LexiconTools.swift
Sources/GikhCore/SymbolResolution.swift
Sources/GikhCore/SyntacticScanner.swift
Sources/GikhCore/ToolingIndex.swift
Sources/gikh/ToolingCommands.swift
docs/tooling.md
```

Plus this report (new). 8 files changed, 331 insertions, 109 deletions before the report.

## 2. What each finding got

- **F1** (D-0072 item 2), `Audit.swift`. `AuditSpelling.spelledLabels` is rewritten on a small
  forward lexer (`CallLexer`). The lexer:
  - skips the name, a balanced generic argument list `<…>` (`->` inside it handled), and an
    explicit `.init`;
  - collects `label:` at depth 1 of the argument list;
  - then skips the first trailing closure and collects `label:` before each further `{`. These
    labels may be on later lines.

  Comments (nested `/* */` and `//`), string literals (raw `#"…"#`, multi-line, escapes,
  interpolations `\(…)`/`\#(…)` with nested strings) and brackets are skipped as units. A label
  counts only right after `(` or `,`, so a ternary's `:` does not count. Backticks are removed
  from a label. The 20 000-scalar window is unchanged. The public API
  `droppingUnspelledInitializers` is unchanged.
- **F2** (D-0072 item 3), `ToolingCommands.swift` `auditCommand`. When no occurrence file inside
  `--compiled` is a Mode C file, the command exits 2, prints nothing on stdout, and writes this to
  stderr:
  `gikh: audit: no Mode C file (first line #sourceLocation(file: "…", line: 1)) among the files the index records inside <compiled>; --compiled must name the directory that holds the Mode C sources, not the build directory or the index store`.
  The check runs before any symbol-graph extraction.
- **F3** (D-0072 item 1, D-0077 items 2, 3). There is a new public
  `ProjectDictionaryEditor.refuseKeywordWord(_:spellings:keywords:)` in `LexiconTools.swift`.
  - It takes the Yiddish **base name** only, whole, and uses the same rule A→B uses for a keyword
    collision: `ABSpelling.keyword(readingName:)`, which gives the official spelling through the
    compiled spelling table and then a lookup in every row of the compiled keyword table.
  - The CLI calls it right after `ProjectNameAddition.parse` and before `add`, so before checks
    4–9. Nothing is read for writing and nothing is written.
  - Labels are not checked.
  - Message example:
    `gikh: lexicon --add: make() = שאפן(): Mode B reads שאפן as the keyword `init` (its word שאַפֿן), so A→B never writes it as a name (D-0072)`, exit 1.
- **F4**, `SyntacticScanner.swift`. A `GenericSpecializationExprSyntax` is unwrapped in three
  places: the callee of a call, the base of a called member access, and the base of a plain
  member access. Its generic argument clause is walked, so the arguments are recorded as types.
- **F5** (D-0072 item 4). `IndexRoles.read` (8) and `.write` (16) are added. In
  `IndexResolver.uses`, a reference of kind 19 (instance property) with neither role is skipped:
  it is a memberwise initializer's argument label.
- **F9** (D-0077 item 1). `ProjectDictionaryEditor.respellingNote` and
  `LexiconEditing.respelled` (whose only caller was `respellingNote`) are deleted, together with
  their call and the `note:` output in `lexiconAddCommand`. No locked test pinned either one:
  `grep respellingNote Tests/ scripts/` finds nothing, and only comments in W06 files mention
  respelling, about the lexicon check.
- **F10.** `W08R_6`/`W08R_7` pinned head behaviour and still pass. No code change.
- **F12.** None of its points is pinned by a test, so I changed nothing. The tests report §5
  answers each of them in writing.
- **docs/tooling.md**:
  - §3.3 step 1b gains the label rule.
  - §3.4's table and text cover generic specializations.
  - §4.2 covers the exit-2 rule and the narrowed initializer filter.
  - §4.5 adds exit 2 for "no Mode C file".
  - §5.2.2 has a new check **3a** (keyword word, base name only, labels allowed, compounds
    accepted).
  - §5.2.3's respelling paragraph is replaced by the reason it was removed.
  - §9 items 7 and 10 are updated, and item 15 is new.

## 3. Evidence

Build (in the workspace):

```
$ NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors
Build complete! (25.15 sec)
```

Full suite (log `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/impl-0116/test-final2.log`):

```
$ NO_COLOR=1 swift test
✘ Test run with 729 tests in 100 suites failed after 7.599 seconds with 51 issues.
```

There are 14 failing tests. All of them are in the suites the brief allows:

- `W07_10_` (5 tests):
  - `W07_10_ConstantRange`: `theUnattributedRangeInitializerIsWrittenAsAForwardingWrapper()`
    and `theSDKsAttributeAloneMakesAnOverloadUnsupported(_:)`.
  - `W07_10_FormArguments`: `aForwardingCallThatDoesNotPassItsOwnParametersIsRefused(_:)`.
  - `W07_10_Autoclosure`: `anAutoclosureIsNotATrailingClosure(_:)` and
    `theRunWritesExactlyTheSixWrappers()`.
- `T0104_EnumCasePatternFallback`: `theFixtureGivesTheExpectedModeC()`,
  `everyRewrittenTokenHasAFallbackEntry()`, `whileCaseAndLetOutsideThePayloadAreRewritten()`
  and `aCaseTheFileDeclaresIsTheProgramsOwn()`.
- `T0104_OverrideFallback`: `theFixtureGivesTheExpectedModeC()`,
  `everyRewrittenTokenHasAFallbackEntry()`,
  `aSignatureTheFileDeclaresWithoutOverrideIsTheProgramsOwn()`,
  `anOverrideInAnExtensionUsesTheOnlyEnglishTheCandidatesShare()` and
  `membersInsideIfConfigAreRenamedButNestedTypesAndLocalsAreNot()`.

The other 715 pass. The same 14 failed in an earlier full run before the last wording change
(`test-final.log`).

```
$ NO_COLOR=1 swift test --skip-build --filter '\.W08R_'
✔ Test run with 32 tests in 7 suites passed after 0.861 seconds.
$ NO_COLOR=1 swift test --skip-build --filter '\.W08_'
✔ Test run with 95 tests in 14 suites passed after 0.085 seconds.
$ python3 -I scripts/testlock.py verify
lock: 725 locked file(s) verified
```

There were no spurious build or test failures. Disk was 12–20 GiB free throughout.

## 4. Which scan rows the F5 fix removes (measured on all five apps)

**Method.**

- Each `.mode-a/<app>` was copied to scratch and built with
  `xcodebuild -project <name>.xcodeproj -scheme <name> -configuration Debug -derivedDataPath <scratch>/dd-<app> build CODE_SIGNING_ALLOWED=NO`.
  Nothing was launched.
- Each app was then scanned with
  `gikh scan <app> --built <dd> --cache <scratch>/cache --format table`, run from the workspace
  root with the default bibliotek inputs, by two binaries:
  - this change;
  - the same source with only the F5 line disabled (a temporary edit, reverted and rebuilt
    since).
- The scratch builds are deleted. The tables remain in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/impl-0116/`.

**Results.** cli 148, charts 263, swiftdata 210 and viewer 241 symbols: the tables are identical
with and without the fix. Only **swiftui** changes:

```
< gikh scan: swiftui: 268 symbols, 252 covered, 16 untranslated (resolution: index)
> gikh scan: swiftui: 266 symbols, 251 covered, 15 untranslated (resolution: index)
< Foundation: 17 covered, 1 untranslated
> Foundation: 16 covered, 0 untranslated
< covered       Foundation.CGPoint  x       var  3  wrapped          (row removed)
< untranslated  Foundation.CGPoint  y       var  3  not-selected     (row removed)
< covered       Foundation.CGSize   height  var  3  wrapped
> covered       Foundation.CGSize   height  var  2  wrapped
< covered       Foundation.CGSize   width   var  3  wrapped
> covered       Foundation.CGSize   width   var  2  wrapped
```

**Where these come from.** The removed uses are the `x:`/`y:` labels of `CGPoint(x:y:)` with
CGFloat arguments (Styling.swift 101–105). They are three calls, and two of them span two lines,
which is why there are 3 uses. The other removed use is the one `CGSize(width:height:)` call at
PlateStudioView.swift:116. The real `.width`/`.height` reads stay.

**Consequences.**

- `Foundation.CGPoint x` is wrapped in `bibliotek/selection.yaml`. The scan no longer lists it, so
  the merged `--format diff` will show it as `-`.
- The `Foundation.CGPoint y` `+` that the W08 implementation reported is gone. The `CGPoint y`
  wrapper added in the regeneration stays, as D-0072 item 4 says.
- The swiftui anchor `Foundation.CGPoint init(x:y:)` is unaffected.

## 5. Choices beyond the decisions (for the orchestrator to record)

1. **F5 is limited to kind 19 (instance property).** The tests report's §7 warns that dropping
   every reference without read or write would also drop enum cases (kind 15), which never carry
   `read`. Static and class properties (20, 21) are not memberwise labels, so they are not
   dropped.
2. **F3's check uses A→B's own rule** (`ABSpelling.keyword(readingName:)`), so `--add` and A→B
   cannot disagree about what a keyword word is. It runs right after parsing, before the project
   file is loaded (checks 4–9). `#`-keywords are not checked: a name cannot start with `#`.
3. **F3's API is a separate public function**, `refuseKeywordWord`, and not part of
   `ProjectDictionaryEditor.add`. This leaves the locked W08 `add` tests and their inputs
   untouched.
4. **F2's message wording** is mine. The rule fires whenever no Mode C file is found inside
   `--compiled`, whatever the cause (build directory, store root, plain Mode A).
5. **F1 lexer details:**
   - An unlabelled first trailing closure must start on the same line as the call or its `)`.
   - Later labelled closures may be on later lines.
   - A Yiddish trailing-closure label is collected too, but the caller compares the collected
     labels only with the initializer's English labels, so it never keeps a row.
6. **F4** unwraps a specialization only at the callee or member base. A module-qualified
   specialization (`Swift.Array<Int>(…)`) is still not handled, as the tests report says (N4).

## 6. Doubts

- The F5 rule rests on the tests author's measurement with Swift 6.4.2: every real use carries
  `read` or `write`. A future toolchain that records a real property use with bare `reference`
  would silently lose rows. W08.1's goldens would catch that only after they are regenerated
  (D-0077 item 4).
- F1's lexer does not know regex literals (`/…/`). A regex holding `)` or `"` in an
  initializer's argument list could misplace the end of the list. No app has one today.
- F12 is not implemented: `--suggest` still writes two files without rollback, the CRLF message
  is unchanged, the cache key still leaves out `-I` inputs, and `--interface` module names are
  not sanitized. Each point needs an orchestrator decision or a task of its own.

## 7. Disk cleanup

- **Deleted during the work:**
  - the five app copies and their DerivedData builds (each removed after its scan);
  - the symbol-graph cache;
  - the `gikh` binary built without the F5 line.
- **Deleted at the end:**
  - the workspace `.build` (1.0 GB) and `.swiftpm`;
  - the scratch binary `gikh-fixed`.
- **What remains in scratch:** logs and scan tables only.
- **`du -sh` afterwards:**
  - workspace `.worktrees/t0116-impl`: 12M;
  - scratch `tmp/impl-0116`: 1.2M.
- **`df`:** 13 GiB free.

VERDICT: DONE
