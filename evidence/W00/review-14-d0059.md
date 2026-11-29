# Review 14: D-0059, the W07 expected wrappers gain `@_disfavoredOverload`

**Reviewer:** claude-opus-5-5, independent of the W07 test author.

**Method:** read-only. I made no jj or git writes and built nothing. I diffed the locked files in the main checkout against the proposed copies in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0105/lockchange/` with `diff`, and byte by byte with Python.

## 1. Is the change forced by a decision?

Yes. D-0057 item 1 (`DECISIONS.md:1688-1692`) says every forwarding wrapper (function, initializer, subscript, property) is declared `@_disfavoredOverload`. The locked `W07_8_Disfavored` tests pin that rule.

**The rule as tested.** The attribute appears exactly once per wrapper block, on the declaration line, and on no other line (`Tests/GikhCoreTests/W07_8_Disfavored.swift:36-56`). Copied attributes stay on their own lines above it (`:58-75`). The forwarding wrappers include:

- a top-level function;
- functions and initializers;
- static functions and static vars standing for enum cases;
- get-only and settable properties;
- subscripts (`:23-34`).

**Why the old expected files cannot survive the fix.** The six affected tests compare the generator's output for the Kit and pile fixtures with the two expected files byte for byte:

- `W07_1_Generate.swift:16,45`;
- `W07_4_Senses.swift:22,31-41,64`;
- `W07_4_Words.swift:40`.

The old expected files carry no attribute. So no generator can satisfy both these tests and W07_8 without special-casing a fixture. The change is forced by a recorded decision, not by code.

## 2. Is the diff exactly what is claimed?

Yes: the right lines, the exact prefix, and nothing else.

**Byte-level comparison** (lines split on LF):

| File | Lines before → after | Lines changed | Each change |
|---|---|---|---|
| `״קיט.swift` | 111 → 111 | 13: 15, 25, 31, 37, 43, 49, 60, 71, 79, 85, 91, 99, 107 | the old line with `@_disfavoredOverload ` inserted after the indentation, nothing else |
| `״הויפן.swift` | 22 → 22 | 2: 12, 18 | same |
| `W07_4_Senses.swift` | 100 → 100 | 2: 32, 33 (the two string literals) | same, inside the literal |

In all three files:

- No CR appears, before or after.
- The final newline is kept.
- The only new characters are the ASCII letters of the attribute. There are no invisible characters.

**Coverage.** Every member declaration in both expected files carries the attribute:

- `״קיט`: the top-level `מאך־קעסטל`; `צאל`; `init(ווערט:)`; `מאפע`; `אפשטעל`; the subscript; `ווערט`; `שטח`; `באשרייב`; the enum cases `אייגן`, `פארנט`, `הינטן`; `לאד`.
- `״הויפן`: both `שפיץ`.

Nothing else is touched:

- the 5 top-level type aliases and the nested `״צעטל` alias (line 20);
- `@_exported import` and `import Swift`;
- `@discardableResult` (line 24, on its own line);
- the `@_transparent get`/`set` accessor lines;
- the bodies.

**Placement.** The placement matches W07_8. The attribute comes first on the declaration line, before `@_transparent public` or `public`, and after any copied attribute lines (`W07_8_Disfavored.swift:73`, `W07_8_StaticReceivers.swift:91,96`).

**D-0057 items 2-4 and D-0058 do not apply to these fixtures**, so no other line needs to change:

- `Tests/Fixtures/W07/Kit.swiftinterface` has:
  - no class static member (`Store` is an open class with only `init` and `load`);
  - no `_modify` or `modify` and no unsafe addressor;
  - no ownership words and no disfavored original;
  - no protocol member alias.
- `Box.value` and `subscript(slot:)` already have `set`, and their wrappers already forward `set` (lines 49-67).
- `pile/Pile.swiftinterface` has none of these either. Its `top()` comes from an internal protocol extension; no doubled declaration differs only in ownership.
- I grepped all W07 interfaces for `_modify|disfavored|__shared|__owned|borrowing|consuming|static|associatedtype`. The only hit is the line `open class Store`.

## 3. Is anything weakened?

No.

**What the six tests prove after the change.** They are exactly as strong as before, plus one property: whole-file byte equality now also pins the attribute on every wrapper of these fixtures. The line-number edits the tests make stay valid because no line was added or removed:

- `deletingLines(48...58)` in W07_4_Words: the subscript block;
- `deletingLines(42...47)` in W07_4_Senses: the `אפשטעל` block.

**`W07_4_Senses.swift:32-33`.** `replacingLine` requires the old text to occur exactly once (`W07Support.swift:133-140`). The new literal is line 43 of the new expected file, verbatim. The replacement differs only in the Yiddish name (`אפשטעל` → `נייסטארט`). So the test still pins "the other sense changes this one name and nothing else", and "nothing else" now also covers the attribute.

**The form check and derivation tests.** `W07_1_Forms` and `W07_3_Derivation` also read the expected files (`W07_1_Forms.swift:11,18`, `W07_3_Derivation.swift:12,36`). After the change, these tests also show that the form check and the derivation accept attributed wrappers.

## 4. Is there a smaller or sounder alternative?

No.

- **Putting the attribute on a line of its own** would shift line numbers and so need edits to four locked test files.
- **A generator option that omits the attribute in tests** would special-case the tests and leave the expected files untrue to real output.
- **Leaving the generator's fixture output without the attribute** contradicts D-0057.

The proposed change is the minimal one. It matches the placement decision recorded in `W07_8_Disfavored.swift:7-10`.

## 5. Is the "accept both forms" constraint sound, and which check catches a forgotten attribute?

**The constraint itself is sound.** The form check (`BibliotekFormCheck`) and the derivation read wrapper sources. They must accept both forms because locked tests and checks hand-write sources without the attribute:

- `W07_3_Derivation` has 6 such declarations;
- `W07_1_Forms` has 2;
- `forms-bad.swift`;
- `scripts/checks/W07.1.sh:76`.

The attribute does not change which name a wrapper gives, so the derivation has nothing to gain from it.

**It does leave a hole for the real library.** If the generator forgets the attribute on one wrapper, these catch it:

- `W07_1_Generate`/`W07_4_*`, after this change, for any wrapper of the Kit and pile fixtures;
- `W07_8_Disfavored` for its ten fixture shapes;
- `W07_8_StaticReceivers` (`:91,96`) for class statics.

Nothing scans the generated ביבליאָטעק itself. A generator bug that drops the attribute only for a shape the fixtures lack would pass every structural check. W07.8.sh would catch it only if that wrapper causes an ambiguity in one of its compiled calls.

**Recommendation (not a blocker for D-0059):** add one assertion to the W07 checks, for example in W07.2 or W07.8. Every forwarding declaration line in `Sources/ביבליאָטעק/**` (every non-alias member of an `extension` block, and every top-level function) must start with `@_disfavoredOverload `.

## 6. Other: a latent defect in the locked check `scripts/checks/W07.8.sh` (outside this diff, but caused by the same placement decision)

The sweep in step 3 ("no label-free initializer call becomes ambiguous") finds initializer wrappers with this pattern (`W07.8.sh:153`):

```
decl = re.compile(r"^\s*@_transparent public (?:(?:convenience|nonisolated(?:\([^)]*\))?)\s+)*init([?!]?)(<[^()]*?>)?\(")
```

It requires `@_transparent` at the start of the line. With D-0057 item 1 implemented as placed here, every initializer wrapper's line starts with `@_disfavoredOverload @_transparent public init(`. Then:

- the pattern matches no line, so `considered` is 0 and the sweep file holds no calls;
- there is no minimum count anywhere (`:152-240` only prints `sweep: %d …`);
- so the sweep passes without testing anything.

Worse, the only initializers the sweep would still pick up are those whose attribute was forgotten.

The check's own fixture of real calls (the englishcalls and calls targets) still runs. But part 3 of its stated purpose, written on its own line 2, becomes empty once the fix lands. This is a locked script, and it was written in the same task as this placement decision. It needs its own reviewed lock change: accept an optional `@_disfavoredOverload ` prefix, and fail when `considered` is 0 or below a recorded floor. This should be settled **before** W07.8 is counted as evidence for task 0105.

## SHA-256 of the files reviewed

| File | Before (locked, main checkout) | After (proposed) |
|---|---|---|
| `Tests/Fixtures/W07/expected/״קיט/״קיט.swift` | `277bf165dace6f5223b61adb360b6663164d2e74eff0429fed85299a83be6f6a` | `aca8ee88eda48f5931dad7cb94c61a8d19d18c11204ec5ac4dbf12906e0bcce9` |
| `Tests/Fixtures/W07/pile/expected/״הויפן/״הויפן.swift` | `9229fc538daa0b0ee3ec3ac3a3944600e6c45412c49be63111f85228dd11dd34` | `851078329da916f6fdaee05e6846e7ca56d95ef1dc435c93db8da2980397277c` |
| `Tests/GikhCoreTests/W07_4_Senses.swift` | `21e1fb02ab59ba6536131e361cb8e36ee6576871a7b5c87c74b6a2bb91efa7d0` | `616aecd5cf3cd11c9206892046ee6dd496304274931fe5cc5c1ff42ea0b73993` |


<!-- first-part verdict: AGREE WITH FINDINGS — forced by D-0057 item 1 and exactly the claimed prefix on every wrapper line, nothing weakened; but locked W07.8.sh:153 will match no initializer once the attribute leads the line (the sweep goes vacuous, needs its own lock change and a floor), and no check yet requires the attribute on every wrapper of the real library -->

## Second part: the correction of W07.8.sh

I worked on scratch copies under `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/d0059-review/`, made no jj or git writes, and built nothing. In what follows, "the correction" is `lockchange/scripts/checks/W07.8.sh` (`1ef85110…`), and "the locked original" is `scripts/checks/W07.8.sh` (`5f7703e1…`).

### 2.1 My own diff, and the additions

`diff` of the locked original against the correction gives exactly five hunks:

| Hunk | What it is |
|---|---|
| `18a19,27` | A header comment describing the floors and step 4. |
| `153c162` | The sweep pattern gains `(?:@_disfavoredOverload\s+)?` before `@_transparent public`; the rest of the pattern is unchanged. |
| `240a250,251` | The sweep's Python step writes `considered` and `len(calls)` to `sweep-counts.txt`. |
| `348a360,538` | The floors, then step 4 (4a and 4b), inserted after the existing sweep-result check. |
| `354c544` | The final success message, which now also states the counts and the attribute rule. |

- Only two old lines change: the pattern and the success message.
- Every other line of the locked original, including line 2 (`# name:`) and steps 1–3, is byte-identical.
- The combined `lockchange.patch`, applied with `patch -p1` to copies of the four locked files, reproduces all four replacement copies byte for byte (`cmp`), with no `.rej` or `.orig` files.

**Floors (50 wrappers considered, 6 calls synthesised).**

- Measured values: 87/11 today; 65/9 on the author's declaration-line prototype.
- The floors catch the vacuous case of §6 (0/0) and any large loss.
- They leave about 23 % margin on wrappers and 33 % on calls after the fix, so they are not brittle against ordinary selection or lexicon changes.
- A failure reads "fewer than its floor", which is clear.
- **Minor finding:** the call floor counts synthesised calls, including those excluded because they fail without the library too. On the prototype, 3 of the 9 are excluded, so only 6 calls are effectively compared. A floor on the compared calls (`synthesised − excluded`) would be tighter. This is not a defect.
- If the sweep's Python step dies before writing its counts, `read` falls back to 0/0 and both floors fail. That is correct.

**Step 4a (the attribute on every forwarding declaration line).**

- It requires exactly one `@_disfavoredOverload`, leading after the indentation, on every line at indentation 0 (outside extensions) or 4 that, after any attributes, is `public` or `open`, then modifiers, then `func`, `init`, `subscript` or `var`.
- It flags every other line carrying the attribute as "stray".

**Step 4b (no wrapper of a disfavored original).**

- It matches each wrapper's key (type, English name, labels, normalised parameter types, `where` requirements, result) against the `@_disfavoredOverload` declarations of the 17 configured interfaces.

### 2.2 Is the scanner right about what a forwarding declaration line is?

Yes, for the real library as generated today. My own scanner (`d0059-review/myscan.py`) splits each file by brace depth and takes the first non-attribute line of every depth-1 member of each `extension`, plus every top-level declaration that is not an import or a type alias.

**Counts:**

- 713 extension members that are not type aliases (245 `var`, 265 `func`, 202 `init`, 1 `subscript`), all at indentation 4;
- plus 6 top-level functions (`״גיך.swift:85,89,93,97`, `״גיך־ו״י.swift:351`, `״קערן־גראַפֿיק.swift:14`);
- total **719**, the author's number.

**Agreement with the author's `decl_re`:**

- Every one of my 713 member lines matches `decl_re`.
- `decl_re` matches no line my scanner does not count as a member, apart from those 6 top-level functions.

**Shapes in today's sources:**

- No declaration line has an unclosed parenthesis. Long declarations are written on one line; two top-level functions continue onto further lines, which does not affect 4a.
- No modifier comes before `public`. `nonisolated`, `static`, `mutating` and `convenience` always follow it.
- No member is at another indentation, and there are no nested extensions.
- The only subscript, and computed properties with accessors, are recognised by their first line. Accessor lines are at indentation 8 and are correctly not counted.
- There are no operators, but `func ==` would match `func ` anyway.

**Escapes:**

- A declaration whose first line does not fit `decl_re` would escape 4a only if it also lacked the attribute. Examples: a future `nonisolated public func`, an indentation of 2, or a declaration whose attributes sit on the line before `public` without the leading prefix.
- A line in such a form that does carry the attribute is reported as "stray", so it fails.

**No legitimate line is flagged:**

- Type aliases are excluded.
- `@_disfavoredOverload` lines of the original, copied onto their own line today, are correctly "stray" under the placement decision.

**Minor finding:** 4a has no floor of its own on `declarations`. If a future generator format stopped matching `decl_re` and also dropped the attribute, 4a would pass while checking nothing; 4b would then also be weakened. Recommendation: add a floor (for example `declarations ≥ 500`), the same idea as the sweep's.

### 2.3 Does the correction fail today for the right reason, and pass only when the fix is real?

**Today.**

- I extracted step 4's Python unchanged (`d0059-review/step4.py`) and ran it on a copy of today's `Sources/ביבליאָטעק` and `bibliotek/`, with the real SDK (`MacOSX27.2.sdk`).
- Output: `719 forwarding declarations …; 719 without exactly one leading @_disfavoredOverload; 84 stray attribute lines` and `829 disfavored originals in 17 interface files read; 81 wrappers forward to one of them`. These are the author's numbers.
- I did not run the build steps. The author's log shows that the first failure is still the English calls (`ambiguous use of 'init'`), as before the correction.

**Build-free mutations** (`d0059-review/mut.py`), each on a fresh copy. The base mutation **dedup** removes every own-line `@_disfavoredOverload` and prefixes every declaration line with one.

| Mutation | 4a: lines without the attribute | 4a: stray lines | 4b: wrappers of disfavored originals |
|---|---|---|---|
| dedup | 0 | 0 | 81 → **fails on 4b only** |
| dedup, plus one wrapper without the attribute | 1 | 0 | 81 |
| dedup, plus one own-line attribute | 0 | 1 | 81 |

So 4a catches a single missing attribute and a single misplaced one, and 4b catches wrappers of disfavored originals when the copied attribute has been deduplicated away. The author's build mutations (m2, an ambiguous initializer; m3, the floor) are consistent with the code, but I did not rerun them.

**Finding F1 (the question asked: yes, a wrapper of a disfavored original can slip through).**

- Today 84 wrappers forward to a disfavored original. 4b finds 81 of them and has no false positive (`comm` of its full list against the 84 shows 0 extra).
- The 3 it misses:
  - `״יסוד.swift:891` and `:900`, the two `static var איסאָ8601` (`ParseStrategy where Self == …ISO8601FormatStyle`). 4b skips every `var`, and its interface reader only collects `func`, `init` and `subscript`.
  - `״גיך־ו״י.swift:1544`, `List.init(selection:content:)`, whose key does not match the interface.
- The author argues these 3 are "covered by 4a while the generator still copies the attribute". That holds only while the copy is kept: today a copied attribute is a stray line or a second count.
- A fix that does exactly what 4a demands (one leading attribute, no copied duplicate), and skips disfavored originals for functions but not for properties, would leave these 3 wrappers in place and pass every step: 4a clean, 4b blind to them.
- The locked unit test `W07_8_Disfavored.anOriginalThatIsItselfDisfavoredIsNotWrapped` covers only a function (`make(value:)`), so it would not catch a property either.
- Recommendation, cheap and better made before this lock than in a later one:
  - extend 4b to `var` (key: type, name, `where` requirements, type);
  - fix the key for the `List.init` shape;
  - add a floor on 4b's coverage. For example, fail if today's library no longer yields at least the known number of matches before the fix, or record the count; that is the only way to tell the key from going blind.
- **Also:** 4b reads only the `sdk:` and `file:` interfaces. The `clang: true` parts are not checked at all, which is the author's own note.
- **Minor finding:** 4b skips a missing interface file silently (`if not os.path.isfile(path): continue`). Today 17 of 17 are read. An SDK change that moves a path would quietly shrink 4b. It should fail when `read` is less than the number configured.

### 2.4 Is anything weakened, or does the check assert more than was decided?

**Nothing is weakened.**

- Steps 1–3 are byte-identical except for the pattern, which now finds initializers with and without the attribute, which is strictly more.
- The floors and step 4 only add failures.

**Does it assert more than D-0057 and D-0058 decide?**

- "Every forwarding wrapper is `@_disfavoredOverload`" and "a disfavored original is not wrapped" are D-0057 item 1.
- "Exactly once, leading, on the declaration line, nowhere else" is the orchestrator's placement decision for task 0105. It is quoted in the header of the locked `W07_8_Disfavored.swift:7-10` but **not yet in `DECISIONS.md`**: there is no D-0059 and no placement entry.
- Unless D-0059 records the placement and the step-4 rule, the check enforces a rule no decision contains. With that record, it asserts nothing beyond the decisions.

### 2.5 Do other W07 checks or tests go vacuous the same way?

No. I grepped `scripts/checks/W07*.sh` and `Tests/GikhCoreTests/W07*.swift` for `@_transparent public`:

- `W07.1.sh:76`, `W07_1_Forms.swift:42,65`, `W07_3_Derivation.swift:82-116` and `W07_8_Ownership.swift:52`: hand-written inputs, not patterns searched in generated text.
- `W07_4_Senses.swift:33` (part one) and `W07_8_Disfavored.swift:65,73`: exact expected text.
- `W07_8_StaticReceivers.swift:40-62`: markers searched in `withoutDisfavored(text)` (`:68`), so the attribute cannot hide them. `W07Review.block(containing:)` throws unless exactly one block matches (`W07ReviewSupport.swift:120-126`), so none of these can pass by finding nothing.
- `W07ReviewSupport.declarationLineIndex` (`:92-98`) looks for `public ` anywhere on the line, so it is placement-independent.

The only anchored pattern was `W07.8.sh:153`, which this correction fixes.

### SHA-256 of the complete lock change (four files)

| File | Before (locked, `Tests/tests.lock`) | After (proposed) |
|---|---|---|
| `Tests/Fixtures/W07/expected/״קיט/״קיט.swift` | `277bf165dace6f5223b61adb360b6663164d2e74eff0429fed85299a83be6f6a` | `aca8ee88eda48f5931dad7cb94c61a8d19d18c11204ec5ac4dbf12906e0bcce9` |
| `Tests/Fixtures/W07/pile/expected/״הויפן/״הויפן.swift` | `9229fc538daa0b0ee3ec3ac3a3944600e6c45412c49be63111f85228dd11dd34` | `851078329da916f6fdaee05e6846e7ca56d95ef1dc435c93db8da2980397277c` |
| `Tests/GikhCoreTests/W07_4_Senses.swift` | `21e1fb02ab59ba6536131e361cb8e36ee6576871a7b5c87c74b6a2bb91efa7d0` | `616aecd5cf3cd11c9206892046ee6dd496304274931fe5cc5c1ff42ea0b73993` |
| `scripts/checks/W07.8.sh` | `5f7703e17af3ed39cbb01f6fce8ca7c1c27197c96ba39ffba1cdbde6d073a178` | `1ef851106d6d90a8af3f65ab100f5e25715ff010afc7b03e9e239acd1a942864` |

### Verdict for the whole change

- The three fixture and test files are right (part one).
- The W07.8.sh correction fixes the vacuous sweep, adds sensible floors and a sound attribute scan that matches my independent count of 719, and weakens nothing.
- Before applying, D-0059 must record the placement rule that step 4 enforces.
- Strongly recommended in this same change: extend 4b to `var`, fix the `List.init` key, and add floors on 4a's declaration count and 4b's interface count. Otherwise a fix that drops wrappers of disfavored functions but not of disfavored properties passes W07.8 with 3 such wrappers left, which I demonstrated on a copy of today's library.

VERDICT: AGREE WITH FINDINGS — all four files correct and nothing weakened; D-0059 must record the declaration-line placement step 4 enforces, and 4b should cover `var` (3 wrappers of disfavored originals slip past it today) with floors on 4a/4b counts
