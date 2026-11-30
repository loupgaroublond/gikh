# Handoff: the independent lock-change reviewer (reviews 11–16, and task 0016)

**Written by:** claude-opus-5-5, at about 413k tokens of context, on the team lead's instruction.

**Purpose:** a fresh reviewer should be able to continue from this file alone.

## 1. Task 0016 review: complete, not in progress

The review was finished before the handover request arrived.

- `evidence/W04/0016-review.md` ends with `VERDICT: ACCEPT WITH FOLLOW-UPS`.
- I left that verdict in place. Replacing it with "NOT DONE — handed over" would misstate the file.
- If the lead still wants it reopened, a successor can do so. Nothing in it is half-done.

**What I checked**

- The code against D-0067. The shared check in `GikhBaseNames.swift` works like this:
  - stem = last path component, minus a lower-case `.gikh`;
  - key = NFD, then Foundation `.caseInsensitive` folding, then NFD again;
  - one `sameBaseName` problem per group of clashing files;
  - `reservedName` problems are not grouped;
  - problems are ordered by the input position of their first path.
- Where the check runs:
  - the plugin runs it for SwiftPM and Xcode before creating any command;
  - `transpile-for-build` runs it before reading its single input.
- The two copies are byte-identical.
- Nothing was bent:
  - no locked file changed after `32791d7`;
  - `testlock.py verify --tree-only` passes (658 files);
  - the active test is byte-identical to the held `.swift.txt`.
- **A file-system probe on this APFS volume.** I created one name and tested whether the other exists, for 23 pairs (`ß`/`ss`, `ﬁ`/`fi`, `ſ`, Kelvin K, `Σ`/`ς`, `İ`/`i`+U+0307, `İ`/`i`, `ı`/`i`, and others). I ran the implementation's `key` function verbatim with `xcrun swift`, and it agrees with APFS on all 23 pairs.

**Findings, recorded as follow-ups in the review**

1. The tests do not pin full case folding. An implementation using `lowercased()` would pass every test, yet miss `ß`/`ss`, `ﬁ`/`fi` and `Σ`/`ς`, letting generated files overwrite each other silently. New tests should cover these pairs.
2. `gikh compile` now refuses the reserved stem case-insensitively. This is sound, but D-0067 does not decide it. It should be recorded in `DECISIONS.md`.
3. `docs/b-to-c.md` §9.1 says "swiftc likewise" refuses a repeated name, but `swiftc` compares exactly, so the wording overstates the match.
4. Minor: there are two constants for `_GikhImplicitImports` (`GikhPlugin.implicitImportsName` and `GikhBaseNames.reservedStem`).

**Doubts outside this verdict**

- `x.gikh` beside a hand-written `x.swift` in one target hits swiftc's "filename used twice", and that error names only `x.swift`.
- The compiler snippet at `y.gikh:4` shows the wrong line. My hypothesis: the snippet is taken from the generated buffer and is offset by the directive line (from W04).
- W04.10 depends on `NO_COLOR` (task 0111).

## 2. How I review lock changes

Do this every time, and verify everything yourself. Never trust the author's report or the lead's summary.

1. **Write the report file first.** Its last line is `VERDICT: NOT DONE — in progress`; the machine sleeps often. When a review gains a second or third part, preserve the earlier verdict as an HTML comment, so that exactly one `VERDICT:` line remains, as the last line.
2. **Hashes.**
   - Run `shasum -a 256` on the locked original, the proposed copy and the `tests.lock` entry.
   - Report both "before" and "after" in a table.
3. **My own diff.**
   - `diff` the original against the proposed file, and list the hunks.
   - Confirm that every pre-existing step is byte-identical, except where the decision requires a change.
   - For reverts, compare with `git show <commit>^:<path> | cmp - <proposed>`.
   - Verify that the patch reproduces the full copies: run `patch -p1` on copies of the locked files, then `cmp`, and look for no `.rej` files.
4. **Byte-level check of "prefix only" or "message only" claims.** Use Python to check, line by line:
   - the line counts are unchanged;
   - each changed line equals the old line with the claimed insertion and nothing else;
   - there are no CRs, the final newline is kept, and there are no new invisible characters.
5. **Is the change forced by a recorded decision, or by the code?** Work out from the fixture or interface whether the old expectation and the new decision can both hold. Read the decision text and the locked tests that implement it. Then list every remaining assertion about the property, so you can show that none contradicts the new rule.
6. **Scalar-by-scalar comparison** of any expected message against the template in the decision's tests: ASCII quotes, punctuation, the English word.
7. **Run the build-free parts myself, on scratch copies.**
   - Extract each check script's heredoc Python unchanged (with `awk` between the `<<'PYTHON'` line and `PYTHON`). Run it on copies under `$CLAUDE_JOB_DIR/tmp/<review>/`.
   - Never build inside a workspace's `Tests/`, `scripts/` or `Spikes/`, and stay out of `.worktrees/checks`.
   - Do one build at a time; other agents are building.
8. **Mutate both ways.** For each rule:
   - a violation must fail;
   - a legitimate case must pass;
   - a vacuous input must fail.

   Also check that a floor exists for every count, and that a missing input fails rather than being skipped silently.
9. **Write my own independent scanner or count** and compare its result with the author's number (for example 719 declarations, or 63 reachable wrappers).
10. **Look for "narrower than the decision" as hard as for "broader".** For example, a span filter that skips member-call spans, or a union of qualifiers that hides a pair.
11. **End the report with a section headed "Fix before applying"** when something is cheap now but would need another lock change later. Also list what the decision record must contain.

**Mistakes I caught**

| Review | Change | What I caught |
|---|---|---|
| 14 | D-0059 | The sweep regex at `W07.8.sh:153` matched nothing once the attribute led the line, so the sweep passed vacuously. No check required the attribute on the real library. |
| 14, part 2 | — | The 4b cross-check skipped `var`. Three wrappers of disfavored originals slipped through. |
| 15 | D-0062 | `split_top` treated the `>` in `->` as a closing bracket: closure-first inits were silently "not reachable". The floor of 50 tolerated 12 missing wrappers. Step 6 had no per-app floors. |
| 16 | D-0063 | Hard-coded NICKNAMES hid the real types `MarkStackingMethod` and `AxisMarkPosition`. Then a qualifier union per token let removing `Axis.Set` or `Edge.Set`, or a wrong qualifier, pass. Then 45 member-call spans were skipped, hiding `Angle`, `AxisMarkValues`, `MarkDimension` and the wrong name `OverflowResolution`. |
| 13 | — | Verified that SwiftPM's rewrite of `Package.resolved` is forced and byte-reproducible, and checked the tag with `git ls-remote`. |

**The mistake I made (review 11, D-0048)**

- I claimed that row 0 of the compiled spelling table (`מיטטיפ` → `מיטטיפּ`) "is not a keyword word".
- It is: it is `associatedtype`'s word. Because of that, W05.4.sh's real-variant step failed.
- Cause: I never opened `CompiledKeywordTable.swift`.
- **Lesson:** never assert a fact about data you have not decoded, and never assert one from memory or by analogy. When a check depends on "row 0 of table X", decode that row and test it against every relevant table.

**Process note**

- Once, in `.worktrees/t0105`, I ran `jj st` to list new files. That may record a jj working-copy snapshot.
- Avoid every jj command as a reviewer. Use `find` or `ls`, and `git diff --stat` in read-only form.

## 3. Standing doubts recorded nowhere else

These are only partly recorded in my reports. A successor should check whether D-0062 and D-0063 took them up.

- **W07.8 step 4 (D-0062).**
  - Variadic parameters and SE-0286 forward scanning are not modelled, either by the generator rule or by the check. None occur today.
  - Step 6 passes with a "NOT compared" line when `.mode-a` is absent, unless `GIKH_SAVE_EVIDENCE` is set.
  - The sweep floor of 50 against 62 now leaves only about 19 % margin.
  - The manifest checks for disfavored-only symbols judge nothing on the fixed library. Completeness rests on the exact floor of 62.
- **W07.5 (D-0063).**
  - Prose spans (`X:`, `X/`, `A == B`, `X { … }`) are not read.
  - A plain mention of a name declared only as a nested type is satisfied by any declaration. For example, removing `Identifiable.ID` passes.
  - App generic parameters across all of an app's files shadow framework names (`Content`, `Coordinator`, `Element`).
  - Once the change is applied, W07.5 fails until the selection gains `Angle`, `AxisMarkValues`, `MarkDimension` and `AnnotationOverflowResolution.Strategy`.
- **W07.2.** The language-mode equality covers wrapper targets only. The umbrella target and non-wrapper targets are not checked.
- **W05.4.sh.** The real-variant row is now "the first row whose official spelling is no keyword word". If D-0049 (the `#` keyword parts) widens the rule, the filter must widen too, or the step fails.
- **D-0055.** Every future dependency of the root package forces a lock change of three fixture `Package.resolved` files. The long-term question, generating them and checking freshness instead of locking them, is open.
- **Scratch evidence** is under `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/`:
  - `d0062-review/` holds `reach2.py`, `mk.py` and `mirror` mutation copies;
  - `d0063-review/` holds `step2*.py`, `suggested-fix.diff` and `membercall-probe.diff`;
  - `d0059-review/` holds `myscan.py`, `step4.py` and `mut.py`.

HANDOFF: COMPLETE
