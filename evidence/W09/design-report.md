# W09 design report (design-w09)

Author: design-w09 (claude-opus-5-5). Workspace `.worktrees/w09-design`, head `f0fd0b8` plus an
empty change. Scratch: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/design-w09/`.

**The plan is `docs/w09-test-plan.md`.**
- §0: the measured starting point.
- §1: 15 prerequisite items P1–P15, the `Examples/` layout, per-app work, and how W09x.3 stays
  true.
- §2: the checks. W09.0, W09x.1–W09x.10, and the proposed W09x.11 and W09x.12, plus six locked
  Swift suites.
- §3: 30 open questions Q1–Q30, each with a recommended answer.
- §4: risks, including the viewer's nine.
- §5: lanes.

## What I verified, with commands and numbers

1. **Build at the head.** `NO_COLOR=1 swift build -Xswiftc -warnings-as-errors` in the workspace:
   `Build complete!` (67.8 s, 05:53Z).
   - The first attempt, at 05:46Z, failed with `No space left on device` (ENOSPC, in
     swift-syntax's `mkdtemp`). `df` showed 313 MB free.
   - That was a full disk, not a spurious failure. I deleted only my own `.build` and told the
     team lead. Space later rose to 25 GB, as others cleaned up.
   - The volume is near full again (14 GB at 06:30Z). See R6 in the plan.
2. **A→B→A and per-file Mode C at the head.** I ran
   `bash $S/apps/run.sh`, where `$S=/Users/yankee/.claude/jobs/7b2fa5e1/tmp/design-w09`. It is
   the t0105/w07-review method: `to-yiddish` with `--project` and `--module`, then `to-english`,
   `cmp`, `verify`, `to-hybrid`, and per-file `swift-frontend -typecheck` with the macro plugin
   flags against my `.build/out/Products/Debug`. All against the real `.mode-a/`.
   - Every app: `exact n/n`, `verify … no problems`, `warn=0`. 42/42 files in total.
   - Errors: cli 45, swiftui 22, charts 37, swiftdata 17, viewer 13 = **134**.
   - Classified with `ctxa.py` and `classify.py`, the counts are identical to the
     0108 report: missing wrapper 74, requirement 17, variadic 15, implicit names 9, keyPath 6,
     gave up 4, sin 4, @escaping 2, tuple 1, pattern 1, NSRange 1.
   - A first try against `.worktrees/w07-review`'s library failed with "no such module": its
     module names predate the respelling. I discarded that run.
3. **With the words merged (a prototype, scratch only).** I copied the workspace to `$S/proto`
   (rsync, without `.jj` and `.git`). There I:
   - copied the translator's `suggested.yaml` and `candidates.yaml`. Their first bytes are
     identical to the head's files: only additions; `canonical.yaml` identical; SHA-256
     `7065d36f…` and `302100f1…` checked;
   - appended the four D-0063 types to `bibliotek/selection.yaml`;
   - ran `gikh lexicon --check lexicon`: `1008 entries, 1064 candidates, no conflicts`;
   - regenerated `CompiledLexiconText` and `CompiledSpellingTable`. The keyword table is
     byte-identical (`cmp`);
   - ran `gikh bridge --missing-words`: **0 lines**;
   - ran `gikh bridge --generate`:
     `829 wrapped, 24 unwrapped (23 no-rename-needed, 1 variadic); 12 modules, 24 interfaces`;
   - rebuilt: `Build complete!`.

   Then I reran the apps (`$S/apps2/run.sh`). A→B→A: still 42/42, `verify` clean. Errors:
   cli 27, swiftui 11, charts 13, swiftdata 7, viewer 7 = **65**.
   - By cause: variadic 15, requirement 15, implicit names 9, missing wrapper 9 (all ArgumentParser
     property wrappers plus `ModelContainer`), keyPath 6, sin 4, @escaping 2, gave up 2, tuple 1,
     pattern 1, NSRange 1.
   - Lists: `$S/after-words-errors.tsv` and `$S/apps2/classified.tsv`. The baseline is
     `$S/baseline-classified.tsv`.
4. **Two defects found by reading Mode C:**
   - B→C does not rename requirement **labels**: `func path(אין גרענעצן:)`, `body(אינהאַלט:)`,
     `fileWrapper(קאָנפֿיגוראַציע:)`, `makeNSView(קאָנטעקסט:)`.
   - It leaves `static let קאָנפֿיגוראַציע` Yiddish in all seven cli command types.
     `configuration` *is* a requirement fallback in the manifest (`ArgumentParser.ParsableCommand`),
     but the types conform to `AsyncParsableCommand`, which refines it. So the cli would silently
     use the default configuration once it compiles. This is impl-w08's finding, explained.
5. **Lines.** Mode A, Mode B and Mode C (minus the `#sourceLocation` header) have identical line
   counts in all 42 files (`bad=0`).
6. **Latin tokens in Mode B** (the reviewer's `latin.py`): cli 3, from the regex literal; viewer 5,
   from hex literals the script mistakes because a marker is glued to them; others 0.
7. **Fallback entries in today's source maps:** 151 (requirement 63, macro 66, macro-argument 22),
   classified by English name in a throwaway script.
8. **Viewer extras.**
   - `Harness/main.swift` A→B: 13 untranslated words, 49 Latin names, and the round trip is not
     exact (lines 35–36 and 44: `/(` in string text written as `\u{2F}(`, B2).
   - `gikh verify .mode-a/viewer/Samples`: `16 problems in 4 of 4 files`.
9. **The app docs.** `evidence/W09/<app>/{CHECKLIST,SCREENS,SYMBOLS}.md` are stale copies: seven
   differ from `.mode-a/`, which has the translated strings and the D-0063 corrections. The plan
   moves the `.mode-a` versions into `Examples/`.

## Choices no decision settles (for the orchestrator to record)

All are in the plan's §3 with reasons. The ones with the most weight:
- **Q1:** Mode A originals are not committed. Only `mode-a.sha256` and the Mode A `project.yml`
  are.
- **Q2:** the layout is `Examples/<app>/`.
- **Q4:** the W09x.5 rule. Numeric and regex literals are not names; comments are scanned.
- **Q5–Q11:** four new fallback classes (`attribute`, `builtin-label`, `tuple-label`, and
  `implicit-name` only as a fallback for Q6's explicit binding) and three extensions of the
  requirement class.
- **Q17:** Accessibility permission from the user for screenshot automation; one manual
  screenshot (pinch).
- **Q21:** the added checks W09.0, W09x.11 and W09x.12.
- **Q29:** the order d, e, b, c, a.

## Files

Added (in the workspace): `docs/w09-test-plan.md`, `evidence/W09/design-report.md`. Nothing else
in the workspace was changed. `.build/` holds my build output and is gitignored. Scratch only:
`$S/apps`, `$S/apps2`, `$S/proto` (a full copy with the prepared lexicon and regenerated library;
about 1 GB, deletable), `$S/*.log`, `$S/*.tsv`. A stray `/tmp/kt.swift` I wrote by mistake has been deleted.

No jj or git write that I issued. I did run `jj log` and `jj status` to read the head, and in a
colocated repository those snapshot the working copy into jj's operation log. I mention it in case
that counts. No GUI. `lexicon/canonical.yaml` untouched. No locked file touched.

VERDICT: DONE
