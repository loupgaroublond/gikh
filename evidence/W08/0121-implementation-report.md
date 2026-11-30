# Task 0121: implementation report (impl-0121)

I am impl-0121 (claude-fable-5-2). I implemented; the tests were written and locked by tests-0121
and I changed none of them. I did not read the tests author's prototype (`proto.diff` or anything
under the job's scratch whose name contains `0121` or `proto`, apart from my own `impl-0121/`).

- Workspace: `.worktrees/t0121-impl` (jj workspace `t0121-impl`, created at `ac6a6c89` as the
  brief asked). The only other jj commands were two reads with `--ignore-working-copy`
  (`diff --stat`, `st`). No jj or git write.
- Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/impl-0121/` (= `$S`).
- Toolchain: Swift 6.4.2, Xcode 27.2 (SDK `MacOSX27.2.sdk`).

## 1. Files changed (nothing under `Tests/`, `scripts/`, `Spikes/`, `lexicon/`)

| File | What |
|---|---|
| `Sources/GikhCore/Audit.swift` | R1, R2: `CallLexer.callLabels` |
| `Sources/GikhCore/SyntacticScanner.swift` | R3: sugared callees |
| `Sources/GikhCore/LexiconTools.swift` | R4, N2: `refuseKeywordWord(…, canFollowPound:)`, new `namesProjectMacro` |
| `Sources/GikhCore/LexiconEditing.swift` | N2: finding file-scope macros in Mode A and Mode B texts |
| `Sources/gikh/ToolingCommands.swift` | N2: `--add` reads the project's sources; R5: the missing-option error |
| `Sources/gikh/main.swift` | R5: the usage line |
| `docs/tooling.md` | R5, R6, N1, N2, and the sugar rows of §3.4 |
| `evidence/W08/0121-implementation-report.md` | this report |

`SymbolResolution.swift` and `ToolingIndex.swift` needed no change.

## 2. Per finding

### R1: a first trailing closure on a later line (D-0083 item 1)

`CallLexer.callLabels` now skips line ends (with comments and blank lines) before the first `{`.
The `(` of an argument list must still be on the callee's line, as Swift parses it. After the
first closure the loop over `label: { … }` is unchanged, so the locked drop cases stay dropped:
they have no labelled closure after the first one.

### R2: type sugar callees in the audit (D-0083 item 2)

When the occurrence is at `[`, the bracket is skipped as one group, so a tuple type's element
labels inside it are not read as the call's. A `?` directly after the callee (name, generic
arguments or bracket) is skipped. A `?` after a space is not, because that is the ternary
operator.

### R3: type sugar callees in the syntactic scan (D-0090 items 1 and 2)

- `[T](…)`, `[K: V](…)`, `T?(…)` and `[T].init(…)` give `?.Array` / `?.Dictionary` /
  `?.Optional` `init(<labels>)` `init`.
- Each type name inside the sugar gives a type row (`?` `T` `type`; `?.A` `B` `type` for `A.B`).
- No `?` `Array` `type` row is added for the sugar itself.
- An expression is read as sugar only when every name inside is spelled like a type. Probe
  (`$S/probe/scan/p.swift`): `[one](repeating:count:)`, `[one, 2].map`, `[CGFloat.pi](…)` and
  `handler?(one)` give no sugar row.

### R4: A→B's exception in `--add` (D-0083 item 3)

`refuseKeywordWord` returns without refusing when the keyword's English is the English base name
itself, compared exactly as `AToBConverter` does. `get()` = `קריגן()` is accepted; `Get()`,
`set()`, `getter()` and `fetch()` are still refused.

### N2: the `#`-keyword rule, for project macro names only (D-0090 item 3)

- **Library.** `refuseKeywordWord` has the held suite's parameter `canFollowPound: Bool = false`.
  With `true` it also applies A→B's second check (`keyword(readingName:afterPound: true)`,
  unless the row's English is `#` + the English base name).
- **How `--add` decides.** New public function
  `ProjectDictionaryEditor.namesProjectMacro(_:modeA:modeB:spellings:keywords:)`. It is true
  when the namespace has one component and the sources declare a file-scope macro of that name.
- **Which sources `--add` reads.** Every file under `--project`, skipping dot directories and
  `.xcodeproj` directories, as the syntactic scan walks a project:
  - `.swift` files except package manifests, parsed with swift-syntax: a file-scope
    `macro <english base name>`, also inside `#if` at file scope;
  - `.gikh` files, lexed with `ModeBLexer`: the keyword `macro` outside every bracket, followed
    by the English base name or by the Yiddish base name in official spelling.
- They are read only when the rule would refuse the name at all, so an ordinary `--add` reads
  no source.
- **With no source the rule refuses nothing**, and nothing is printed: the locked `T0121_5`
  requires an empty standard error on success. The same holds for a file that is not UTF-8 and
  for a `.gikh` file that does not lex. docs/tooling.md §5.2.2 says this.

Probes with the built binary (`$S/probe/add`, `$S/probe/add2`):

```
(no source)              App.check() = פֿאַראַן()        → added, exit 0
(Mode A: macro check)    App.check() = פֿאַראַן()        → refused, exit 1, names `#available`
                         App.Store.check() = פֿאַראַן()  → added
                         App.debugOnly() (in #if)        → refused
                         App.present() (a method there)  → added
(Mode B from to-yiddish, with bidi marks: מאַקראָ check)   App.check() → refused; App.f() → added
```

### R5: what `--compiled` takes

The usage line and the missing-option error now say
`--compiled <dir holding the Mode C sources and their index store>`. docs/tooling.md §4.5 says
the same and explains it. `grep -rn "build dir" Sources docs/tooling.md` finds nothing for
`--compiled`. No locked test pins the old usage text.

### R6, N1: docs/tooling.md

- §3.4: a table row for sugared callees, when sugar is read as a type, and what is not seen.
- §4.2: the places a label counts, with the next-line closure and sugar.
- §4.5: the usage line and what `--compiled` must name.
- §5.2.2 check 3a: the exception, the `#` rule, the sources read, and what happens with none.
- §9 item 7 "Not handled": the 20 000-scalar limit, regex literals in an argument list (N1),
  the double count of `[T].init(…)`, and `T?(…)`.
- §9 item 10 and a new item 16 record the task.

## 3. Evidence

```
$ NO_COLOR=1 swift build --build-tests -Xswiftc -warnings-as-errors      ($S/build1.log, build-final.log)
Build complete!   exit=0, no warning line
$ NO_COLOR=1 swift test --skip-build --filter '\.T0121_'                 ($S/t0121.log)
✔ Test run with 19 tests in 5 suites passed after 6.962 seconds.
$ (held suite copied to Tests/GikhCoreTests/T0121_6_AddPoundKeyword.swift, rebuilt)
$ NO_COLOR=1 swift test --skip-build --filter '\.(T0121_|W08R?_)'        ($S/t0121-held-w08.log)
✔ Suite T0121_6_AddPoundKeyword passed after 0.981 seconds.
✔ Test run with 147 tests in 27 suites passed after 7.655 seconds.      (19 + 1 + 127)
$ (copy deleted, rebuilt)  the same filter → ✔ Test run with 146 tests in 26 suites passed
$ NO_COLOR=1 swift test --skip-build                                     ($S/test-final.log)
✘ Test run with 823 tests in 113 suites failed after 11.859 seconds with 91 issues.
$ python3 -I scripts/testlock.py verify
lock: 809 locked file(s) verified
$ shasum -a 256 lexicon/canonical.yaml
8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e
```

The full run fails in exactly these ten suites (55 test functions), all locked ahead of other
tasks, none of them mine:

- `W07_10_Autoclosure`, `W07_10_ConstantRange`, `W07_10_FormArguments`;
- `W09_1_RequirementContexts`, `W09_2_ImplicitNames`, `W09_3_BuiltinLabel`, `W09_4_Attributes`,
  `W09_5_TupleLabels`;
- `T0120_OwnStaticMembers`, `T0120_QualifiedVariadic`.

No spurious build or test failure occurred.

## 4. Measurements on the five apps: no row appears or changes

Two binaries: `before` (the six source files as at `ac6a6c89`, built in the workspace, then my
files put back and rebuilt) and `after`. Outputs are in `$S/out/`. Scripts are in `$S/scripts/`.

| Table | cli | swiftui | charts | swiftdata | viewer | before vs after |
|---|---|---|---|---|---|---|
| syntactic scan (`gikh scan .mode-a/<a>`) | 127 | 258 | 243 | 195 | 232 | identical, all five |
| index scan (`--built`, `xcodebuild` of a scratch copy) | 148 | 271 | 267 | 213 | 244 | identical, all five |
| audit (Mode C, see below) | 3 | 7 | 6 | 19 | 10 | identical, all five |

So the regenerated W08 goldens should not differ because of this task.

**How the audit was made.** There is no script for it yet, so I followed the W08 implementer's
handoff. For each app: a copy of `.mode-a/<a>/Sources`, `gikh to-yiddish`, `gikh to-hybrid -o`,
then `xcrun swiftc -index-file` per Mode C file against the workspace's built library modules,
into a copy of the workspace's index store, then `gikh audit --compiled <dir> --project <dir>`.

**The audit numbers are partial.** The apps' Mode C does not compile yet (W09's work): of the
Mode C files, 5 of 7 (cli), 1 of 8 (swiftui), 3 of 8 (charts), 5 of 10 (swiftdata) and 2 of 9
(viewer) indexed without an error. Files with errors still record occurrences, but not all of
them. The numbers are not what a W09 audit will show.

**A check that does not depend on the index.** In the Mode C text of all five apps there is no
line that starts with `{`, and no callee of the form `](` or `]?(`. Neither new rule has
anything to act on in these apps, so no row can appear or change whatever the index holds.

## 5. Choices no decision settles

1. **`[T].init(…)` keeps both occurrences**, so USES counts that call twice. D-0090 item 4
   allows it. Dropping the one at `[` would give the exact count, but it would lose the row if a
   later toolchain stopped recording the one at `init`. I chose the safe direction.
2. **The syntactic scan reads sugar only as a callee or before `.init`.** `[T].self` and
   `[T].f(…)` are not read as sugar: a capitalized value in an array literal would be misread as
   a type there.
3. **A member type inside sugar** (`[URL.ResourceKey](…)`) gives `?.URL` `ResourceKey` `type`,
   as a type position does. Before, the same text gave `?.URL` `ResourceKey` `var`.
4. **N2 reads both Mode A and Mode B sources** under `--project`, and only when the rule would
   refuse. A namespace with more than one component never counts as a macro.
5. **N2 is silent when it has no source** (the locked test needs an empty standard error).
6. **The second refusal message** is mine: `<english> = <yiddish>: <name> is a macro of the
   project, and after `#` Mode B reads <base> as the keyword `#available` (its text #…), so A→B
   never writes it as the macro's name (D-0083)`.
7. **`refuseKeywordWord` returns early when the Yiddish base name equals the English one**, as
   A→B's condition does. No input reaches this today, since a Yiddish signature has no Latin.

## 6. Doubts

- **N2 against A→B itself is not verified end to end.** A→B applies a dictionary-3 entry only
  with an index store, and I did not build one for a macro project. I matched the rule by
  reading `AToBConverter`. One thing I noticed there: the `#` check applies to a use written
  after `#`, not to the declaration `macro check()`. If A→B renames the declaration but keeps
  the uses in English, that is a bug in A→B, outside this task. It needs a test.
- **A macro that a `.gikh` file already names with other Yiddish words** is not recognized from
  that file; only its Mode A source shows it. Documented in §5.2.2.
- **The exit-2 message of `gikh audit` still says "not the build directory"**. With the Gikh
  plugin the Mode C files are inside `.build`, and W08.3 passes `.build`. I left the message
  alone and explained the two cases in §4.5.
- **Regex literals** (N1) are still not read as units; documented, not fixed, as D-0083 asks.

## 7. Cleanup

- Deleted: the workspace `.build` and `.swiftpm`; in scratch the five Xcode copies and their
  DerivedData, the five audit directories with their store copies, the symbol-graph cache, both
  `gikh` binaries and the saved copies of my sources. The held suite's copy in
  `Tests/GikhCoreTests/` is deleted.
- Kept in scratch: logs, the tables in `out/`, the probe sources, the two scripts.
- `du -sh` afterwards: workspace 18M, scratch 2.6M. `df`: 30 GiB free.
- One removal was refused by the harness's safety check (a relative `rm -rf project/Sources/*`
  in a probe). I did not retry it; I used a fresh probe directory instead.

VERDICT: DONE
