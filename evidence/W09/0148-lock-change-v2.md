# Task 0148: the second version of the proposed lock change of `scripts/examples/fallbacks.py`

Lane fb0148 (claude-fable-5-2), 2026-12-14. Workspace `.worktrees/fb0148`, parent commit `4a739ba1`.

- The patch: `evidence/W09/0148-proposed-lock-change/fallbacks.py.v2.patch`, against the locked file as it is
  (SHA-256 `f43b72aa…`, the one in `Tests/tests.lock`; patched file `d1f8d35e…`; version 1's patched file was
  `ce5d83ec…`).
- It carries out required changes 1 and 2 of the review (`evidence/W09/0148-lock-change-review.md`). Required
  change 3 (the B→C defect) is task 0197, not this lane's.
- **The locked script is unchanged in this commit and nothing was re-locked.** The patch was applied only to
  copies of `scripts/examples/` in a scratch directory outside the tree; `check-10.sh` was run from those copies
  with `GIKH_ROOT` at the workspace. `python3 -I scripts/testlock.py verify` after all runs:
  `lock: 1226 locked file(s) verified`.

## What version 2 is

Version 1's code, byte for byte, plus two additions:

1. the reviewer's one-line extension (review, "What the patch still gets wrong", item 1), copied as written,
   with a one-line comment above it;
2. eight comment lines in the header (item 3).

Checked by diffing the changed lines of the two patches: version 2's `+`/`-` lines are version 1's plus those
eleven `+` lines, nothing else. The patch applies cleanly to the locked file (`patch -p1`, then `cmp` with the
scratch copy).

## The diff, line by line

**Hunk 1, the header (lines 16 to 23 of the patched file, all new, all comment):**

| Lines | What they say |
|---|---|
| 16 to 20 | A word of the keyword table is still counted where it stands as a name: after `.` (already so in the locked file, review S1; the header never said it), and as an argument label in the four positions the code now recognises: call, subscript, declaration before the parameter's own name, compound name. `self`, `Self`, `nil`, `true`, `false`, `super` are never taken for a label |
| 21 | The remaining miss: a keyword-table word as the label of a trailing closure (`} in: { … }`) |
| 22 to 23 | The three loud false failures the review names: `[try x: 1]`, `[await x: 2]`, the type `[any P: Int]` |

The existing sentence "leaving out the English side of the compiled keyword table" is kept; the new lines state
its exception.

**Hunk 2 (version 1, unchanged):** `next_sig`, the mirror of the existing `prev_sig`: for each token, the index
of the next token that is not white space, a newline, a bidi marker or a comment. Six lines; reads only.

**Hunk 3:**

| Lines | Version | What they do |
|---|---|---|
| `-` the old `if` | 1 | Replaced by the last line of this hunk |
| 3 comment lines | 1 | Say what an argument label is here and that a keyword that can be a value is left out |
| `n1`, `n2` | 1 | The next and the second next significant token |
| `as_label = (…)`, 5 lines | 1 | True when the token before is `(`, `,` or `[`, the word is none of `self Self nil true false super`, and either a `:` follows (`(for: …)`, `[keyPath: …]`) or a word and then a `:` follow (`(in bounds: …)`) |
| 1 comment line | **2** | "Or between two colons, inside a compound name" |
| `as_label = as_label or (…)`, 2 lines | **2** | The reviewer's line: also true when the token before is `:` and the token after is `:`, with the same six words left out. `f(a:in:for:)`: `in` and `for` stand between two colons. (The first label of a compound name, `f(in:for:)`, stands after `(` and before `:`, so version 1 already counts it; run below) |
| `+` the new `if` | 1 | The old condition with `and not as_label` added: a keyword-table word is skipped only if it is not a label |

**The direction.** `as_label` appears once, as `and not as_label` inside the condition that skips a token.
Version 2 only ORs a further case into `as_label`, so every token version 1 counts, version 2 counts. It cannot
count less. Measured as well (below): on the five apps and on a synthetic file, no token leaves the list from
the locked script to version 1 or from version 1 to version 2.

## Runs

All run by me, with the tool built from this workspace (`swift build -Xswiftc -warnings-as-errors`:
`Build complete!`; Apple Swift 6.4.2, Python 3.15.2).

### 1. W09x.10 on the five apps

`GIKH_ROOT=<workspace> bash <scratch copy>/scripts/examples/check-10.sh <app>`, once per script version. No
W09x.7 build is in this workspace, so each run printed the check's note that the equality of its Mode C with the
build's rests on W09x.7.

| App | Locked | Version 1 | Version 2 | Rows / tokens counted under version 2 |
|---|---|---|---|---|
| cli | exit 0 | exit 0 | exit 0 | 33 / 33 |
| swiftui | exit 1, `3 report rows name no Latin token of Mode C; first: Styling:29: keyPath` | exit 0 | exit 0 | 44 / 44 |
| charts | exit 1, `5 report rows …; first: ExplorerScreen:35: keyPath` | exit 0 | exit 0 | 36 / 36 |
| swiftdata | exit 1, `1 report rows …; first: LibraryStore:37: for` | exit 0 | exit 0 | 76 / 76 |
| viewer | exit 0 | exit 0 | exit 0 | 25 / 25 |

Per class, the same under all three versions and equal to the table in PROGRESS.md (the check compares it):

```
cli: 33 fallback tokens; per class (occurrences/distinct): requirement 14/3, variadic 16/2, macro 1/1, key-path 2/2
swiftui: 44 fallback tokens; per class (occurrences/distinct): requirement 24/6, macro 15/3, builtin-label 2/1, tuple-label 1/1, attribute 1/1, key-path 1/1
charts: 36 fallback tokens; per class (occurrences/distinct): requirement 18/3, macro 13/3, builtin-label 5/1
swiftdata: 76 fallback tokens; per class (occurrences/distinct): requirement 10/2, variadic 3/3, macro 40/11, macro-argument 15/7, key-path 8/3
viewer: 25 fallback tokens; per class (occurrences/distinct): requirement 17/9, enum-case-pattern 1/1, macro 4/3, key-path 3/2
```

This agrees with the review's table and with `evidence/W09/0148-trial.log`.

### 2. Cases that must fail

Built as the review built them: swiftdata's own report and Mode C (`gikh to-hybrid Examples/swiftdata/Sources
-o … --fallback-report …`, and `gikh lexicon --keyword-table lexicon`), one mutation per case, `fallbacks.py`
run directly. N6 is new. Mutations that change a class's count also fail on the PROGRESS.md row; that problem is
left out of the table, as in the review.

| Case | Locked | Version 1 | Version 2 |
|---|---|---|---|
| N0, control: nothing changed | exit 1 (the known `for` row) | exit 0, 76 tokens | exit 0, 76 tokens |
| N1: the row `for` of `LibraryStore:37` removed | no hidden-English problem (75 tokens) | fails | **fails**: `hidden English (a Latin token without a report row): LibraryStore:37: for` |
| N2: Mode C line changed to `…(for: סכעמע, in: קאָנפֿיגוראַציע)`, the row `configurations` removed | names only the `for` row; `in` not seen | fails | **fails**: `hidden English … LibraryStore:37: in` |
| N3: a row added for the keyword `return` on that line | fails | fails | **fails**: `report row without a Latin token in Mode C: LibraryStore:37: return` |
| N4: the row `for` twice (one token) | fails | fails | **fails**: `report row without a Latin token in Mode C: LibraryStore:37: for` |
| N5: `let hiddenName = 1` appended to Mode C, no row | fails | fails | **fails**: `hidden English … LibraryStore:59: hiddenName` |
| N6: `let ף = ב.רוקן(פֿון:in:for:)` appended to Mode C, no row | no hidden-English problem | **passes, exit 0** (76 tokens) | **fails**: `hidden English … LibraryStore:59: for` and `… LibraryStore:59: in`; `2 Latin tokens in Mode C have no report row` (78 tokens) |

N1 to N5 fail under version 2 exactly as under version 1. N6 is the case version 1 lets through and version 2
catches.

**N6 with the tool's own output** (the review's run, repeated): an English file with
`func move(from a: Int, in b: Int, for c: Int)` and `let f = mover.move(from:in:for:)`, through `to-yiddish` and
`to-hybrid --fallback-report`. Mode C: `func רוקן(פֿון a: ״גאַנץ, אין b: ״גאַנץ, פֿאַר צע: ״גאַנץ)` and
`let f = mover.רוקן(פֿון:in:for:)`; the report has no row for `in` or `for`. Version 1 counts 11 tokens, version 2
counts 13; the two more are `Mover:5: for` and `Mover:5: in`. `gikh compile` of the Mode B refuses it:
`value of type 'Mover' has no member 'רוקן(פֿון:אין:פֿאַר:)'`. (My file left `Mover`, `mover`, `a`, `b`, `f`
untranslated, so both versions fail it on those names too; the review's file had 22 and 24. The difference of
two is the point.) This defect is task 0197's.

### 3. Every counted token, version against version

Each version run on an empty report with its two `[:10]` print limits removed (the only change, made in a
temporary copy), so every counted token is printed. On the Mode C of the five apps:

| App | Locked | Version 1 | Version 2 | Left the list, locked → 1 | Left the list, 1 → 2 | Added, 1 → 2 |
|---|---|---|---|---|---|---|
| cli | 33 | 33 | 33 | 0 | 0 | 0 |
| swiftui | 41 | 44 | 44 | 0 | 0 | 0 |
| charts | 31 | 36 | 36 | 0 | 0 | 0 |
| swiftdata | 75 | 76 | 76 | 0 | 0 | 0 |
| viewer | 25 | 25 | 25 | 0 | 0 | 0 |

On a synthetic Mode C file (the review's lines plus mine): locked 10 tokens, version 1 24, version 2 28; `diff`
shows only additions at each step.

| Line of the synthetic file | Locked | Version 1 | Version 2 |
|---|---|---|---|
| `for ג in ב where ג is Int { }` | none (`Int` is a name, counted by all) | none | none |
| `for (ד, ה) in [(1, 2)] { }` | none | none | none |
| `let ו = { (ז: Int) in ז }` | none | none | none |
| `let ח = [self: 1, nil: 2]` | none | none | none |
| `let ט = (true ? 1 : 2, false ? 1 : 2)` | none | none | none |
| `switch ב { case 0: break; default: break }` | none | none | none |
| `if case (let י, var כ) = ל { }` | none | none | none |
| `outer: for וו in ב { }` | none (`outer` is a name) | none | none |
| `let אא = [ב ? 1 : nil: 2, ב ? self : self: 3]` | none | none | none |
| `let מ = ב[0, default: 1]` | none | `default` | `default` |
| `func בב(isolated גג: דד, for הה: Int, in: Int) { }` | none | `isolated`, `for`, `in` | the same |
| `let נ = ב[keyPath: \.ס]` | none | `keyPath` | `keyPath` |
| `foo(x, in: y, for: z, where: 1, is: 2, as: 3)` | none | `in`, `for`, `where`, `is`, `as` | the same |
| `let ץ = ב.רוקן(in:for:)` | none | `in` | `in`, **`for`** |
| `let ף = ב.רוקן(פֿון:in:for:)` | none | none | **`in`, `for`** |
| `let ק = [try ע: 1]` (false failure 1) | none | `try` | `try` |
| `let ר = [await פ: 2]` (false failure 2) | none | `await` | `await` |
| `let ש: [any ק: Int] = [:]` (false failure 3) | none | `any` | `any` |
| `ב.תת { } in: { }` (the remaining miss) | none | none | none |
| `case 0:` / `default: break` on the next line | none | none | **`default`** (see below) |

Keywords used as keywords are still skipped under version 2, including a ternary whose last branch is `nil` or
`self` standing as a dictionary key (between two colons, kept out by the six-word list).

## One thing the review did not name

The reviewer's line counts `default` in

```swift
switch ב {
case 0:
default: break
}
```

because `default` stands between the colon of `case 0:` and its own. This is on the strict side (a loud false
failure, nothing hidden), and such a switch does not compile: `swiftc -typecheck` on the English equivalent
gives `error: 'case' label in a 'switch' must have at least one executable statement`. So it cannot appear in a
Mode C that builds. I found no compiling Swift in which a keyword used as a keyword stands between two colons,
other than the six words the line leaves out; this is reasoning over the forms I could think of (ternary inside
a dictionary literal, statement labels, `case` and `default`, dictionary types), not a proof. I did not add it
to the script's header, which names the three the review names; the draft of D-0140 below mentions it. Whoever
applies the patch may want it in the header too; that would be one more comment line and a new hash.

## Not done, not verified

- The patch is **not applied** to the tree and nothing is re-locked. Applying it is the orchestrator's step,
  with the manifest update in its own commit.
- The header of `scripts/examples/check-10.sh` (locked) and §2.2 of `docs/w09-test-plan.md` are not edited. The
  header of `check-10.sh` says "nothing hidden (an independent tokenizer and the keyword table read from the
  tool)" and names no exception, so it is not wrong after the change; I read it, I did not change it. §2.2 is
  amended by the decision's text, as the review asks.
- The equality of the counted Mode C with a W09x.7 build's was not checked here (no build in this workspace).
- The trailing-closure label is still missed (shown above); the three false failures still fail (shown above).
- No GUI check was run. The full `scripts/check.sh` was not run; only W09x.10 and the lock verifier.

## Draft text for DECISIONS.md, D-0140

The hashes are for the patch as it is in this commit; an edit of the header changes the second one.

```markdown
## D-0140 — Lock change: W09x.10 counts a keyword-table word that stands as an argument label

- **Addresses:** checks
- **Kind:** output
- **Human review:** false
- **In effect:** yes
- **Date:** 2026-12-14
- **Decided by:** orchestrator (claude-fable-5-2); version 1 of the patch by the orchestrator,
  version 2 prepared by lane fb0148 (claude-fable-5-2) from the review's required changes
- **Tasks:** tasks/0148-swiftdata-fallback-report-row-for.md; the B→C defect the review found is
  task 0197
- **Reviewed by:** review2, independent of the patch's author;
  `evidence/W09/0148-lock-change-review.md` (`VERDICT: APPROVE WITH CHANGES`); the changes are in
  `evidence/W09/0148-lock-change-v2.md`
- **Locked paths changed:** `scripts/examples/fallbacks.py` (SHA-256 `f43b72aa…` → `d1f8d35e…`)
- **Problem:** W09x.10's independent tokenizer skipped every word of the keyword table wherever
  it stood. `for`, `in` and `keyPath` are in that table (`#keyPath` loses its `#`), so the check
  could not see them as the English argument labels they are in `ModelContainer(for: …)`,
  `func path(in bounds: …)` and `$0[keyPath: …]`. The fallback report rightly has rows for them
  (classes `variadic`, `requirement`, `builtin-label`), and the check failed on swiftui (3 rows),
  charts (5) and swiftdata (1) with "report rows name no Latin token of Mode C". It also passed
  a report that left such a row out. The check contradicted its own plan: P9 creates the class
  `builtin-label` for `keyPath:` and §2.2 says W09x.10 counts it.
- **Decision:**
  1. In `fallbacks.py` a word of the keyword table is counted as a Latin token of Mode C where it
     stands as an argument label: after `(`, `,` or `[` and before `:` (a call or subscript);
     after `(`, `,` or `[` and before a word and `:` (a declaration, before the parameter's own
     name); between two colons (inside a compound name, `f(a:in:for:)`). The words `self`,
     `Self`, `nil`, `true`, `false` and `super` are never taken for a label. Everywhere else the
     keyword table's English is left out as before.
  2. **`docs/w09-test-plan.md` §2.2 is amended by this entry.** Its first exclusion, "the English
     side of the compiled keyword table", now reads: the English side of the compiled keyword
     table, except where such a word stands after `.` as a member name (already so since review
     S1) or as an argument label as in item 1. Such a word is English text in Mode C at a place
     where a name stands, and needs a report row like any other.
  3. **Still missed:** a keyword-table word as the label of a trailing closure
     (`} in: { … }`): the token before it is `}`. No API the apps use has such a label. A
     fallback of that form would be hidden from this check until it is extended.
  4. **Known false failures**, all loud (the check fails; nothing is hidden): `[try x: 1]`,
     `[await x: 2]` and the type `[any P: Int]` count `try`, `await` and `any` as labels,
     because a keyword, a word and a colon after `[` or `,` look like `(in bounds: …)`. None is in
     the apps. If one appears, the check fails with "hidden English" naming the keyword, and the
     fix is a further reviewed lock change, not a report row. (A `default:` straight after an
     empty `case x:` is counted too, but that switch does not compile.)
  5. Outside this change and unchanged by it: the bare word of a `#` or `@` keyword (`keyPath`,
     `selector`) used as an ordinary name in Mode C is not counted. W09x.5 catches it in Mode B.
- **Alternatives:** (a) Drop the report's rows for these labels: rejected, the rows are true and
  the design document counts an argument label the compiler forces to English as a fallback.
  (b) Count every keyword-table word everywhere: rejected, every `for` loop would need a row.
  (c) Version 1 without the compound-name case: rejected by the review, because the tool writes
  `רוקן(פֿון:in:for:)` today with no report row (task 0197) and version 1 passes it.
- **Why:** the change can only add tokens to the independent list, so "a Latin token without a
  report row" gets stricter; "a report row without a token" is relaxed only for a word that is
  English text standing as a label. Evidence (`evidence/W09/0148-lock-change-v2.md`): all five
  apps pass W09x.10 with the counts of PROGRESS.md unchanged; six constructed cases that must
  fail do fail, two of which (a removed `for` row; a keyword label in a compound name) passed
  the locked script's hidden-English comparison; no token counted before is dropped, on the five
  apps and on a synthetic file.
```
