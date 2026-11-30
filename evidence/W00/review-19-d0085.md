# Review 19: D-0085, a lock change to the T0104 override golden and its test (task 0124)

**Reviewer:** reviewer-locks (claude-opus-5-5), independent of the change's author.

**Change reviewed:** `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/lockchange-d0085/`, full replacements of `Tests/Fixtures/T0104/override.expected` and `Tests/GikhCoreTests/T0104_OverrideFallback.swift`.

**Method.**
- Read-only, apart from this file. I made no jj or git writes and ran no build.
- I used `swiftc -typecheck` and `-parse` on probes under `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/reviewer-locks/d0085/`.
- I read task 0124, D-0071 item 6, D-0082 items 1, 2 and 7, `evidence/W09/btoc-tests-report.md` §3 ("Rules shared by every item"), §3.1 and §6 item 1, `T0104Support.swift`, the T0104 fixtures and manifest, and `W09_1_RequirementContexts.swift`.

## 1. Hashes and diffs

| File | before (head = `tests.lock`) | proposed | corrected (this review) |
|---|---|---|---|
| `Tests/Fixtures/T0104/override.expected` | `3fd2e5a4a78f533f9df00a00278f7d16ab2e59b256c15f38f68d516848359c16` | `cf6d5c37aeb135da5d320235249a0e9872c82d8cd3a475c36ead5d5b14bad34a` | same as proposed |
| `Tests/GikhCoreTests/T0104_OverrideFallback.swift` | `6ae164cc82db66729c1f48ab04bc8b42e7103c2d6919c22924f554e77a943ce0` | `1f108f10e8ced11f8d5745ed64256fea7c124e65eef171e33a8c533a2d883df5` | `a47157d20af1a543b7b4752e9825c16e743d02aa3592b550243441a25130a6bd` |

**The proposed changes:**
- **`override.expected`:** one line, `20c20`. `override func רוק(צו: Int) {}` becomes `override func move(to צו: Int) {}`.
- **The test file:** only the header bullet, lines 11–13. "…the label only where the parameter has a separate internal name; if one such label has none, the whole declaration stays Yiddish (the compiler then reports it)" becomes "…where the parameter has no separate internal name, the English label is inserted before the Yiddish one, which stays as the internal name (D-0082 item 1, D-0085)".
- **Both files:** no CR, and the final newline is kept.

## 2. Question 1: is the rule change right, and does the new golden pin less?

**The rule change is right.**
- The fixture's Kit has `View.move(to:)` (manifest `move(to:)` = `רוק(צו:)`, context `override`).
- I type-checked against a stub of it, with `״בליק = View` and the wrapper's shape `extension View { func רוק(צו: Int) }`:
  - **old line** `override func רוק(צו: Int) {}`: `error: non-'@objc' instance method 'רוק(צו:)' is declared in extension of 'View' and cannot be overridden`;
  - **renaming only the base name** (`move(צו: Int)`): `error: argument labels for method 'move(צו:)' do not match those of overridden method 'move(to:)'`;
  - **new line** `override func move(to צו: Int) {}`: type-checks (exit 0). The same holds for `override init(frame ראם: Int)` and `required init(coder קאדירער: Int)`.
- So under D-0071 item 6 no Mode B text can give a compiling override of a label-only parameter. A→B writes `override func move(to: Int)` as `רוק(צו: Int)`, so that round trip could never compile.
- Insertion is the same mechanism D-0082 item 1 adopts for protocol requirements. It is the only consistent choice.

**The golden does not pin less. It pins more, but only if the source-map rows go with it (§3).**
- The old line pinned "nothing changes". The new one pins the base-name rename, the inserted English label, and the Yiddish label kept as internal name.
- `cToBGivesBackTheModeBText` now also pins that C→B removes the inserted `to ` and gives `רוק(צו: Int)` back byte for byte. Under the old rule that line was a trivial identity.

## 3. Question 2: is the diff minimal and consistent? No, one assertion is left stale

`everyRewrittenTokenHasAFallbackEntry` asserts that the file's `fallback` rows **equal** a fixed list of 9 rows, and that list has nothing for line 20.
- Under the new rule line 20 rewrites `רוק` → `move` and inserts `to`.
- By the file's own header ("every rewritten token gets a `fallback` source-map entry") and by D-0082 item 2 and btoc report §3 ("Each inserted token has its own entry with an empty `gikhText`, at the Mode B position of the token it precedes"), there must be two more rows.
- So an implementation that follows D-0082 **fails this locked test**. One that passes it must leave line 20's tokens without source-map entries, which the header forbids.
- **The proposed lock change is therefore incomplete.** The rows list must gain:

```
T0104.row(21, 19, 20, 24, "move", "רוק"),
T0104.row(21, 24, 20, 28, "to", ""),
```

How I derived the positions (scalar columns, computed with Python on the fixture lines):
- Mode B line 20 `    איבערשרייב פונקציע רוק(צו: Int) {}`: `רוק` at 24, `צו` at 28.
- Mode C code line 20 `    override func move(to צו: Int) {}`: `move` at 19, `to` at 24. The Mode C line is 21 because of the `#sourceLocation` directive, as in every existing row (Mode B 3 → Mode C 4).
- These are the same columns as the locked rows for line 3: `row(4, 19, 3, 24, "move", "רוק")` and `row(4, 24, 3, 28, "to", "צו")`.
- The empty Mode B text and the placement follow the locked W09 convention, for example `W09.row(.fallback, 7, 15, 6, 17, "content", "")` in `W09_1_RequirementContexts.swift`.
- Order: the existing rows are in position order, so the two rows go last.

I also updated the header bullet on source-map entries to say this ("an inserted label one with an empty Mode B text at the position of the token it precedes (D-0082 item 2)"), so that the header states what the rows pin. The corrected file passes `swiftc -parse`.

**Everything else is consistent:**
- The other lines of `override.expected` do not involve a label without an internal name. Line 5 `ראם` has no `override` context; line 21 `ווייז` has no entry; line 13 `דערהיינטיק` in `״מיין־טעקסט` uses the Kit.TextView namespace, which has no `update`. They keep their pinned behaviour.
- The other tests in the file use only labels with internal names (`רוק(צו ציל:`, `צייכן(_ ר:`) or calls, so they are unaffected.
- `withoutAManifestNothingIsRenamed` is unaffected.
- The other T0104 fixtures (`enum-case-pattern`, `variadic`, `held/`) have no override.
- The only override in a W09 fixture is `Tests/Fixtures/W09/report.gikh:7` `צייכן(_ ר: Int)` (an `_` label), and its `report.expected` / `.tsv` are unaffected.
- **The `required init` variant and "no internal name with an unchanged base name"** appear in no locked fixture or test. The fixture's inits (`אנהייב(ראם ר:` and `אנהייב(קאדירער ק:`) have internal names. See §5.
- **Does the whole `override.expected` type-check?** No, and it is not meant to, before or after. It deliberately keeps Yiddish overrides (`ראם`, `ווייז`, `דערהיינטיק` in `״מיין־טעקסט`) and empty init bodies. The changed line type-checks as an override (§2).

## 4. Question 3: does another locked file pin the old behaviour?

- `grep -rn -i "compiler then reports|left Yiddish for|D-0071 item 6|whole declaration stays|no internal name|no separate internal" Tests/ scripts/` finds only the T0104 header being changed.
- `grep -rln איבערשרייב Tests/` finds the T0104 fixture, the W09 report fixture (an `_` label, unaffected), and the two support files (keyword rows).
- No check script mentions the rule.
- So nothing else pins "stays Yiddish".

## 5. Question 4: should a test be added? Yes

The old rule's other half is untested under the new rule: a label without an internal name where the **base name does not change**. That is an `init`, where the insertion is the only rewrite, both as `override init` and as `required init`. Two things are only reached there:
- an implementation that inserts the label only when it also renames a base name;
- the `required` path.

I drafted it as a **new** file, not part of this lock change, so the lock change stays minimal. It reuses `T0104`'s helpers and the fixture manifest (`init(frame:)` = `(ראם:)`, `init(coder:)` = `(קאדירער:)`):
- `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/reviewer-locks/d0085/proposed-new/Tests/GikhCoreTests/T0124_OverrideInsertedLabel.swift`
- SHA-256 `ed0cc56773d403e96de30862355e9a1410796b39dddb772503d48e820b55d919`; passes `swiftc -parse`.

What it pins:
- `איבערשרייב אנהייב(ראם: Int) {}` → `override init(frame ראם: Int) {}`;
- `פארלאנגט אנהייב(קאדירער: Int) {}` → `required init(coder קאדירער: Int) {}`;
- exactly two fallback rows, `row(3, 19, 2, 23, "frame", "")` and `row(4, 19, 3, 21, "coder", "")`. The columns were computed in scalars and agree with the locked rows `(7,19,6,23)` and `(8,19,7,21)`;
- the round trip.

It cannot be run before the implementation. Under the process it should be committed by a tests author (or adopted by the orchestrator) before the B→C implementation lands, and counted in the W09 or T0104 test count.

## 6. Findings

1. The rule change is right, and the new golden pins strictly more than the old, with the round trip now meaningful. The new line type-checks as an override; the old one and the base-name-only variant do not.
2. **The lock change is incomplete.** `everyRewrittenTokenHasAFallbackEntry` keeps an exact 9-row list. That list contradicts D-0082 items 1 and 2 for line 20, so a correct implementation would fail a locked test. Two rows must be added. The corrected full file is ready (`a47157d2…30a6bd`).
3. No other locked file pins the old behaviour; the fixture, its other tests and the W09 fixtures are consistent.
4. Recommended: a new test for the init/required-init insertion (drafted, see §5).

**Corrected files** (put in place of the proposal), under `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/reviewer-locks/d0085/`:
- `Tests/Fixtures/T0104/override.expected`: `cf6d5c37aeb135da5d320235249a0e9872c82d8cd3a475c36ead5d5b14bad34a` (unchanged from the proposal);
- `Tests/GikhCoreTests/T0104_OverrideFallback.swift`: `a47157d20af1a543b7b4752e9825c16e743d02aa3592b550243441a25130a6bd`. Against head it changes the header bullets (lines 11–15) and adds two rows after line 37.

**D-0085 should record:**
- the bug: the golden pinned D-0071 item 6, which D-0082 item 1 amends;
- both files' before and after hashes (the corrected ones);
- the two added rows and why they follow from D-0082 item 2;
- that the lock change lands in the same merge as the W09 B→C implementation.

VERDICT: APPLY WITH CHANGES — add `T0104.row(21, 19, 20, 24, "move", "רוק")` and `T0104.row(21, 24, 20, 28, "to", "")` to `everyRewrittenTokenHasAFallbackEntry` (corrected file at /Users/yankee/.claude/jobs/7b2fa5e1/tmp/reviewer-locks/d0085/Tests/GikhCoreTests/T0104_OverrideFallback.swift, SHA-256 a47157d20af1a543b7b4752e9825c16e743d02aa3592b550243441a25130a6bd; override.expected as proposed)
