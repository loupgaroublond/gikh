# Review of the proposed lock change of task 0148 (`scripts/examples/fallbacks.py`, to be D-0140)

Reviewer: independent of the patch's author (the orchestrator). Date: 2026-12-14. Workspace `.worktrees/review2`,
parent commit `717f2b63`. The patch was applied in the workspace for the runs below and then restored
(`jj restore`); `python3 -I scripts/testlock.py verify` afterwards: `1226 locked file(s) verified`. Nothing was
re-locked and the patch is not committed.

## The question

Is `evidence/W09/0148-proposed-lock-change/fallbacks.py.patch` a correction of a wrong check, or does it weaken a
check so that code passes?

**It corrects a wrong check.** The reasons, each checkable:

1. **The check contradicted its own plan.** `docs/w09-test-plan.md` P9 creates the fallback class `builtin-label`
   for the label `keyPath:` and §2.2 lists that class among those W09x.10 counts. The locked script cannot count
   it: line 69 (`keywords |= {k.lstrip("#@") for k in keywords}`) turns the keyword-table row `#keyPath` into the
   bare word `keyPath`, and line 108 then skips every `keyPath` token. So the script demanded that a class the plan
   tells it to count has no rows. The same holds for P7(a), which names `path(in:)` as a requirement label B→C must
   write in English: `in` is in the keyword table and is skipped.
2. **The report rows are true.** Read in the Mode C of the apps (my own `to-hybrid` runs):
   `$0[keyPath: שליסל־וועג]` (swiftui `Styling:29`, twice; charts 5 rows), `func path(in גרענעצן: ק״ג־רעקט)`
   (swiftui `Styling:98`), `״מאָדעל־באַהעלטער(for: סכעמע, configurations: קאָנפֿיגוראַציע)` (swiftdata
   `LibraryStore:37`). In each the Mode B has a Yiddish word (`שליסל־וועג`, `אין`, `פֿאַר`) and Mode C an English one
   at a place where a name stands, not a keyword. The design document says a transformation knows each name's role,
   "argument label" among them (B→C, step 3 of the list before "B→C in stages"), and that every English name the
   compiler forces is a fallback recorded as a bug.
3. **A program's own keyword-named labels stay Yiddish in Mode C**, so the patch does not make the check demand rows
   for ordinary code. Run: an English file with `func move(from a: Int, in b: Int, for c: Int)`, a call, a
   `Dictionary` subscript with `default:` and an own subscript with `default:`, through `to-yiddish` and
   `to-hybrid`. Mode C: `func רוקן(פֿון a: ״גאַנץ, אין b: ״גאַנץ, פֿאַר צע: ״גאַנץ)`, `b.רוקן(פֿון: 1, אין: 2, פֿאַר: 3)`,
   `d["a", געוויינטלעך: 0]`. No English label, no report row needed.
4. **The patch can only add tokens to the independent list.** It adds `and not as_label` to the condition that
   skips a token; every token counted before is still counted. So the "hidden English" direction gets stricter. The
   "report row without a token" direction is relaxed only for a keyword-table word standing where a label stands,
   and such a word is English text in Mode C that the plan's sentence "a Latin token without a report row is a
   hidden English name" is about. Before the patch a tool that left out the row for `for:` passed (run N1 below).

## What I ran

All with the tool built from this tree (`swift build -Xswiftc -warnings-as-errors`: `Build complete!`).

| Run | Locked script | Patched script |
|---|---|---|
| `check-10.sh cli` | exit 0 | exit 0 |
| `check-10.sh swiftui` | exit 1, `3 report rows name no Latin token of Mode C; first: Styling:29: keyPath` | exit 0, 44 rows, 44 tokens |
| `check-10.sh charts` | exit 1, 5 rows (`keyPath`) | exit 0, 36 and 36 |
| `check-10.sh swiftdata` | exit 1, 1 row (`LibraryStore:37: for`) | exit 0, 76 and 76 |
| `check-10.sh viewer` | exit 0 | exit 0 |

The counts per class are unchanged by the patch and equal the table in PROGRESS.md. This agrees with
`evidence/W09/0148-trial.log`. The patch applies cleanly to the locked file (its SHA-256 before, `f43b72aa…`, is the
one in `Tests/tests.lock`).

**Cases that must fail** (constructed from swiftdata's own report and Mode C; `fallbacks.py` run directly; the
PROGRESS.md count mismatch that some mutations also cause is left out of the table):

| Case | Locked script | Patched script |
|---|---|---|
| N1: the row `for` of `LibraryStore:37` removed from the report | **passes** (75 tokens, no problem) | fails: `hidden English … LibraryStore:37: for` |
| N2: Mode C line changed to `…(for: סכעמע, in: קאָנפֿיגוראַציע)`, the row for `configurations` removed | names only the `for` row; the new `in` is not seen | fails: `hidden English … LibraryStore:37: in` |
| N3: a row added for the keyword `return` on that line | fails | fails: `report row without a Latin token … return` |
| N4: the row `for` twice (one token) | fails | fails: `report row without a Latin token … for` |
| N5: a plain English name put into Mode C (`hiddenName`) | fails | fails: `hidden English … hiddenName` |

So the patched check still fails where it should, and fails in two cases (N1, N2) where the locked one does not.

**Keywords used as keywords are still skipped.** A synthetic Mode C file, empty report, every counted token listed
for both versions. Not counted by the patched script, as intended: `for ג in ב where ג is Int`,
`for (ד, ה) in […]`, `{ (ז: Int) in ז }`, `[self: 1, nil: 2]`, `(true ? 1 : 2, false ? 1 : 2)`,
`case 0: break; default: break`, `if case (let י, var כ) = …`, `outer: for וו in ב`. Counted, as intended:
`ב[0, default: 1]`, `func בב(isolated גג: דד, for הה: Int, in: Int)`, `ב[keyPath: …]`,
`foo(x, in: y, for: z, where: 1, is: 2, as: 3)`.

## What the patch still gets wrong

1. **A keyword label inside a compound name is not counted** (`f(a:in:for:)`): the token before it is `:`, and the
   patch looks only after `(`, `,` and `[`. This is not hypothetical. The tool writes such tokens today, wrongly:
   the English `let f = mover.move(from:in:for:)` with `func move(from a: Int, in b: Int, for c: Int)` in the same
   file becomes, in Mode C, `func רוקן(פֿון a: …, אין b: …, פֿאַר צע: …)` and `let f = mover.רוקן(פֿון:in:for:)`. The
   report has no row for `in` and `for`, the patched check passes them (22 tokens counted; 24 with the change
   below), and `gikh compile` refuses the program: `value of type 'Mover' has no member 'רוקן(פֿון:אין:פֿאַר:)'`.
   So an English name the report hides still passes the check, in the very position the patch is about.
   Tried in a scratch copy, added after the patch's `as_label`:

   ```python
   as_label = as_label or (prev_sig[i] is not None and prev_sig[i].text == ":" and n1 is not None
                           and toks[n1].text == ":" and word not in ("self", "Self", "nil", "true", "false", "super"))
   ```

   With it the two tokens are counted, the synthetic file's keyword uses are still skipped, and all five apps
   still pass with the same counts.
2. **A keyword label of a trailing closure** (`} in: { … }`) is not counted either (the token before it is `}`).
   No Apple API I know has such a label; not constructed beyond the synthetic file.
3. **Three false failures**, all on the strict side (the check fails loudly, nothing is hidden): `[try ע: 1]`,
   `[await פ: 2]` and the type `[any ק: Int]` count `try`, `await` and `any` as labels, because a keyword, a word
   and a colon after `[` or `,` look like `(in bounds: …)`. None is in the apps.
4. **The script's own description is not updated.** Lines 10 to 13 of `fallbacks.py`, the header of `check-10.sh`
   and §2.2 of `docs/w09-test-plan.md` still say the English side of the keyword table is left out, without the
   exception.

Outside the patch, seen on the way and not part of this verdict: line 69 also hides `keyPath`, `selector` and every
other `#`/`@` keyword's bare word where it is an ordinary name (`let keyPath = 1` in Mode C is not counted, before
or after the patch). W09x.5 would catch it in Mode B.

## Changes required before it is applied

1. Count a keyword-table word between two colons as a label (item 1 above, or an equivalent), and rerun the five
   apps and N1 to N5.
2. Update the description in `fallbacks.py` (item 3 of its header) so it states the exception; record in D-0140
   that `docs/w09-test-plan.md` §2.2 is amended by it, the two known misses that remain (trailing-closure labels)
   and the three false failures.
3. Open a task for the B→C defect found here: a keyword-named label in a compound name is written in English while
   the declaration keeps the Yiddish word (`רוקן(פֿון:in:for:)`), with no report row. It is not this patch's fault,
   and the check should be able to see it.

The manifest update goes in its own commit, as the handover says.

VERDICT: APPROVE WITH CHANGES
