# Task 0121: independent review (reviewer-0106-0121)

Reviewer: reviewer-0106-0121 (claude-opus-5-5), 2026-11-30. Workspace `.worktrees/review-0106-0121` at `87bd0e84`
(contains 710e6c6f, 175a63cd, 11e17547, c0c581bb). Per the orchestrator's resumed brief (economy, D-0094) I made no
build and did not rerun the suite (`evidence/W08/0121-build-and-tests-87bd0e8.log` is the orchestrator's run). I read
the diffs against the task, the locked tests, D-0083, D-0090 and D-0093, and checked the two open doubts against the
converter's code. No jj/git writes; no locked file touched.

## What holds

- **Nothing bent.** `python3 -I scripts/testlock.py verify`: `lock: 813 locked file(s) verified`; canonical SHA-256
  `8fd811ad667848c731f0140d97060635ada2cd00184f118d85a7e72348a49c6e`. `cmp` of
  `Tests/GikhCoreTests/T0121_6_AddPoundKeyword.swift` with `Tests/Fixtures/T0121/held/T0121_6_AddPoundKeyword.swift.txt`:
  identical. No rule names a fixture or symbol.
- **R1** (`Audit.swift` `callLabels`, `skipTrivia(newlines: true)` before the first `{`). `skipTrivia` skips blank
  lines, `//` and nested `/* */` comments, so comments and blank lines between the call and the brace are read through,
  and the same for `label:` and its `{`. A `#if` between the call and the brace stops the read (the `#` is not trivia),
  which is right: Swift ends the statement there, so it is not a trailing closure. A `{` on the next line that is
  "really a separate block" is, to Swift, a trailing closure too, so reading it agrees with the compiler. The cases
  where it over-reads (the body of `if`/`for`/`switch` after a condition ending in a call) can only add labels, that is
  keep a row; the unsafe direction (dropping a row that spells English) is not widened. The `(` still has to be on the
  callee's line, as Swift parses it.
- **R2** (`callLabels`): `[` is skipped as one group, so nested sugar `[[Int]]`, `[Int: [String]]`, and a tuple
  type's labels inside the brackets are not read as call labels; `?` is taken only when glued to the type, so
  `a ?? T(…)` and the ternary are unaffected; `[Int]?(…)` and `Array<[Int]>(…)` go through the same paths.
- **R3** (`SyntacticScanner.swift` `sugar`, `isTypeExpression`): sugar is recognised only when every name inside is
  capitalized, so array or dictionary literals of values (`[1]`, `[one]`, `[.red]`, `[a: b]`) are not types; and only
  in callee or `.init` position, where a literal cannot be called anyway. Type names inside the sugar are recorded.
  `[T].self` and `[T].f(…)` are the documented gap (D-0093 item 2).
- **R4** (`LexiconTools.swift` `refuseKeywordWord`): the two exceptions are exactly A→B's step 4
  (`AToBConverter.swift:357-366`): the name left untranslated (`sameScalars(yiddish, english)`) and the keyword whose
  English is the name itself.
- **R5, R6, N1** (`docs/tooling.md`): the usage line (`main.swift:28`), the missing-option error
  (`ToolingCommands.swift:588`) and §4.5 now agree; §4.2 describes the next-line first closure and sugar as the code
  does (comments and blank lines included); §9 item 7 lists the regex literal, `[T].init` counted twice and `T?(…)`;
  §5.2.2 states A→B's exception.

## Findings

**1. should-fix: the exit-2 message of `gikh audit` misdirects a plugin user.** `ToolingCommands.swift:611-615` says
"--compiled must name the directory that holds the Mode C sources, not the build directory or the index store". For a
plugin build `.build` *is* the build directory and is the right answer (§4.5, W08.3 passes it); the cases that really
fail are a build directory beside the Mode C sources and the store root. The locked test (`W08R_2_AuditNoModeC.swift:55-56`)
pins only the `gikh: ` prefix and the words `Mode C`, so the wording is free. Proposed exact text:
```
gikh: audit: no Mode C file (first line #sourceLocation(file: "…", line: 1)) among the files the index records inside <dir>; --compiled must name a directory that contains both the Mode C sources and their index store (for a plugin build: .build or the package directory), not a build directory beside the Mode C sources nor the index store root
```
and the same sentence in `docs/tooling.md:499-501`.

**2. should-fix (follow-up in A→B, not in this task): the `#` rule agrees with A→B at uses, but A→B does not apply it at
the declaration.** First doubt of D-0093, answered from the converter's code. `--add`'s second refusal
(`LexiconTools.swift:138-145`) uses the same predicate and exception as A→B (`AToBConverter.swift:361-366`:
`keyword(readingName:afterPound: true)`, `keyword.english != "#" + bare`), so they agree end to end *for the tokens A→B
checks*. But A→B checks only a token that directly follows `#` (`followsPound`, `AToBConverter.swift:251-257`), i.e.
uses `#foo`, not the name in `macro foo(…)`. Without `--add`'s refusal, A→B would write the declaration in Yiddish and
every use in English with a `keywordCollision` warning: Mode B not 100% Yiddish. The refusal therefore prevents a real
inconsistency, which is the right call; but (a) its message "so A→B never writes it as the macro's name" is not quite
true: say "so A→B cannot write it after `#`, and every use `#<english>` would stay English"; and (b) the same
mixed result still happens when the colliding Yiddish comes from word-by-word translation rather than a dictionary-3
entry, since `--add` is not involved. A→B should apply the `#` check to a `macro` declaration's name as well (a small
task for the converter's owner). I did not build a macro project to show it, because a project macro needs a
compiler-plugin target and the code path is unambiguous.

**3. note: `namesProjectMacro` reads sources only under `--project` and skips dot directories** (`ToolingCommands.swift`
`projectSourceTexts`). A project whose Mode A lives in a dot directory (this repository's apps keep theirs in
`.mode-a`, outside the project) is read through its `.gikh` files, which suffices. A macro declared in a dependency
is out of scope, as D-0090 item 3 implies; docs/tooling.md §5.2.2 could say so in one clause.

## D-0093

1 right (the safe direction). 2 right as a known gap. 3 right; the source read only when the rule would refuse keeps
`--add` cheap and keeps stderr empty for the locked test. 4 right; reword as finding 2(a). 5 (count files) right: a
new locked file per activated suite needs no lock change and keeps W00.7's total true.

## Disk

No build was made. Workspace `.build` is 12K (not mine to grow); removed together with the workspace.

VERDICT: AGREES WITH FOLLOW-UPS
