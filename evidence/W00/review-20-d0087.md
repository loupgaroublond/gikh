# Review 20: D-0087, a lock change to two held W09 target-facts files (task 0120)

**Reviewer:** reviewer-locks (claude-opus-5-5), independent of the change's author.

**Change reviewed:** `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/lockchange-d0087/`, full replacements of:
- `Tests/Fixtures/W09/held/W09_1_TargetFacts.swift.txt`;
- `Tests/Fixtures/W09/held/target/facts.txt`.

**Method.**
- Read-only, apart from this file. I made no jj or git writes and ran no build. The suites are held, so there is nothing to run.
- I compared the files byte by byte with Python.
- I derived the three new lists by hand from `held/target/{models,uses}.gikh`, using the rules in the header of `Tests/Fixtures/T0120/held/T0120_TargetDeclarations.swift.txt`, before comparing with the proposed file.
- Also read: task 0120, D-0080, D-0082 item 5, and §7 of the W09 B→C tests report (worktree copy).

## 1. Hashes and diffs

| File | before (head = `tests.lock`) | after (proposed) |
|---|---|---|
| `Tests/Fixtures/W09/held/W09_1_TargetFacts.swift.txt` | `b10eed36ca3dd2d74a08e40eaf98df56ab3ab59dc579a5628540b557427d576c` | `2d7590d2b9333a373f69c437d2071b3b025128e40e3d4ab223aedf829cb4b589` |
| `Tests/Fixtures/W09/held/target/facts.txt` | `22158c8477cc732e516accd2a0c2afac9b114cfe95393a313dc7cacf9e515a45` | `f27a11b468a0d8d7733c098e624f38b2459b5d345afdd3e3738722d7e8cff334` |

**`W09_1_TargetFacts.swift.txt`: 164 → 166 lines.**
- Lines 1–38 and everything after the old line 39 are byte-identical.
- The old comment line 39 becomes three comment lines.
- The old line's tail ("fields escaped as in the source map (`\\`, `\t`,") is kept verbatim.
- No code line changes, and there are still 7 `@Test`s.
- No CR, and the final newline is kept.

**`facts.txt`: 7 → 31 lines.**
- The old 7 lines are an exact prefix.
- 24 lines are appended (15 `declared`, 9 `own-member`), each a kind and its fields separated by tabs (2 fields for `declared`, 3 for `own-member`).
- No CR, no BOM, and the final newline is kept.

## 2. Question 1: does anything get weaker, and is facts.txt right?

**Nothing gets weaker.** All seven tests of the held W09 suite are unchanged in code:
- the property list (4 entries, in declaration order) and the memberwise list (2) are still pinned by their own `#expect`s;
- the six malformed cases are unchanged;
- the round trip `parse(facts.text) == facts` is unchanged, and the empty-facts file is unchanged;
- the Mode C goldens, the fallback rows, the invariants and round trips, and the `.empty` guard are unchanged.

`thePrepassFindsTheRenamedPropertiesAndTheMemberwiseTypes` compares `facts.text` scalar for scalar with `facts.txt`, so it now pins more: the three new lists for this target. The round trip now also covers the new lines.

**My own derivation.** I applied the T0120 header rules to the two sources.

`declaredNames`: file scope or directly in any member block, including extensions and nested types. Parameters, locals, closure parameters and generic parameters are left out.
- **models.gikh:**
  - types `״רעצעפט ״פונקט ״מיט־אנהייב ״ארבעטס־פלאץ ״אנדער`, and nested `״אינעווייניק`;
  - bindings `איידי` (several, including the nested type's) and `נאמען`;
  - functions `גרייס ווייזן צייל ק`.
- **uses.gikh:** member functions `ענלעך ערשטער` and the file-scope function `מאך`.
- **Correctly left out:**
  - the local `איידי` in `ווייזן` and the closure parameter `איידי` in `צייל` (their name is in the list anyway, through the properties);
  - the local `פ` and the locals `ר פ א מ` in `מאך`;
  - the parameter `אנדער` of `ענלעך`, which is distinct from the type `״אנדער`;
  - `אנהייב` (init), and the extensions, which declare no name;
  - `״אידענטיפיצירבאר`, which is the manifest's protocol and is not declared here.
- That gives **15 names**, equal to the proposed list.
- The fixture still separates right from wrong: an implementation that also collected parameters or locals would add `אנדער`, `ר`, `פ`, `א` or `מ` and fail.

`ownMembers`: member declarations without `override`/`required`, kind `func`/`init`/`var`, and the signature as the override rule forms it.
- `func`: `גרייס()`, `ווייזן()`, `צייל()`, `ק()` (models), and `ענלעך(_:)`, `ערשטער()` (uses);
- `init`: `(איידי:)`, from `״מיט־אנהייב` and `״ארבעטס־פלאץ`, unique;
- `var`: `איידי`, `נאמען`;
- `מאך` is at file scope, so it is not a member.
- That gives **9 entries**, equal to the proposed list.

The Python comparison of my sets with the file: `declared equal mine: True 15`, `own equal mine: True 9`. Every declared name occurs verbatim in the sources: U+05F4 `״`, U+05BE maqaf, and no other scalars.

**Why there is no `own-case` line: correct.** `ownCases` holds enum cases and `static`/`class` members declared in member blocks. Neither source has an enum, a `case`, or a `static`/`class` member, so the list is empty, and an empty list writes no line. The T0120 override target's golden has no `own-case` line either, so the convention is the same.

**A coupling to note (not a defect).** Because `facts.txt` now holds the 0120 lists, the held W09_1_TargetFacts suite can only be activated once `TargetFacts` also has `declaredNames`, `ownMembers` and `ownCases`. The W09 prepass and task 0120's lists must land together, or 0120 first. The orchestrator should plan the W09 implementation with this in mind.

## 3. Question 2: format version stays `gikh-target-facts 1`

I agree.
- Nothing has shipped with version 1.
- The file is written by the plugin's prepass and read by the per-file commands of the same `gikh` binary in the same build, so writer and reader cannot differ in version.
- `("gikh-target-facts 2\n", 1)` stays pinned as malformed.

**An unknown line kind is already pinned as `.malformed`.** W09's case `("gikh-target-facts 1\nmember\tא\n", 2)` covers it, and the T0120 held suite pins the malformed shapes of the new kinds: `declared` with 2 fields, `own-member` of kind `subscript`, `own-member` with 1 field, and `own-case` with 0 fields.

Not pinned (optional, for a later tests author, not needed for this change):
- a `declared` line with no field;
- an `own-member` line with 3 fields after the kind;
- **line kinds out of order** (a `declared` before a `property`). The header says "then", but neither suite says whether `parse` must refuse that.

None of these weakens anything existing.

## 4. Question 3: consistency between the two files and the T0120 suite

- **Order of kinds:** `property`, `memberwise`, `declared`, `own-member`, `own-case`. This is the T0120 header's order ("after the `memberwise` lines, in this order") and the order the proposed W09 header states. `facts.txt` has `property, memberwise, declared, own-member`.
- **Sorting:**
  - `declared` (and `own-case`) are sorted by Unicode scalar values, so the `״` names (U+05F4) come after the plain letters;
  - `own-member` is sorted by kind (`func` < `init` < `var`), then by signature, by scalar values;
  - Python confirms `declared sorted: True`, `own sorted: True`.
- **It is pinned exactly:**
  - here, by the scalar comparison of `facts.text` with `facts.txt`;
  - in T0120, by `theFactsOfTheOverrideTarget` (exact text: the `declared` names sorted with `״` last, `func` before `var`) and by `theFactsOfTheEnumTarget` (arrays in sorted order).
- The `property` lines stay in declaration order. The W09 suite pins that separately, and that is unchanged.
- **The W09 header's API block** still shows only `properties` and `memberwiseTypes`. That is fine: the new text points to the T0120 held file for the extension and the new `init` parameters (which have defaults, so the existing `init` calls still compile).

## 5. Question 4: anything else under Tests/

- `grep -rln "gikh-target-facts|target-facts|facts.txt|TargetFacts" Tests/ scripts/ docs/` finds, besides the two files and T0120's held suite, only `tests.lock` and a comment in `Tests/GikhCoreTests/W09_1_RequirementContexts.swift:2` that points to the held file. Neither is affected.
- No check script reads the facts format.
- Test counts are unchanged (W09_1_TargetFacts still has 7 tests). `scripts/test-counts/T0120-review-follow-ups` = 7 counts the active T0120 suites (2 + 5); the held T0120 suite's 9 are added when it moves, as its header says. `W09-btoc` = 61 is untouched.

## 6. Findings

1. Both files change only where they say: three comment lines in the held suite, and 24 lines appended to `facts.txt`. Nothing gets weaker; the facts test and the round trip now pin more.
2. The appended lines are exactly what the T0120 rules give for `models.gikh` and `uses.gikh` (my derivation: 15 declared names, 9 own members, 0 own cases). The absence of `own-case` is correct.
3. Keeping version 1 is fine. Unknown kinds and malformed new-kind shapes are already pinned. The ordering of line kinds within the file is not pinned for `parse` (an optional later test).
4. The two files agree with the T0120 suite on kind order and sorting, and the sorting is pinned exactly.
5. Coupling: the W09 held suite now needs task 0120's lists to pass, so they must land together (or 0120 first).

**D-0087 should record:**
- the two hashes before and after;
- that the change is additive (header comment, and the facts lines of task 0120 for the W09 target);
- the kind order and sort keys;
- that the format stays version 1, because nothing has shipped;
- the coupling of the W09 prepass with task 0120.

VERDICT: APPLY
