# Review 15: D-0062, the lock change for the mirror rule (D-0061)

**Reviewer:** claude-opus-5-5, independent of the W07 test author.

**What I read and ran.**

- I read `DECISIONS.md` D-0059 and D-0061.
- I read the new tests in `.worktrees/t0105`: `W07_9_Mirror.swift`, the `review2/` fixtures and the templates.
- I read everything in `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/t0108/lockchange/`.
- I compared the files with the main checkout, `Tests/tests.lock` and git history.
- I ran the build-free step 4 (`mirror.py`, identical to the script's heredoc; checked with `diff`) and my own scanners on copies under `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/d0062-review/`.
- I did not build anything. For the build steps 1–3 and 5–6 I rely on the author's logs `tmp/t0108/w078-{today,proto}.log`, and I say so wherever it matters.

**Process note.** In `.worktrees/t0105` I ran `jj st` once to list the new files. It is read-only in intent, but jj may record a working-copy snapshot when it runs; it changed no file. Every other command was read-only.

## 1. Is the change forced by a decision? Is D-0061 coherent with the tests that remain?

**Forced by a decision: yes.**

- D-0061 item 2 (`DECISIONS.md:1812-1823`) replaces D-0057 item 1, the rule that D-0059 locked.
- Three things the locked files assert are now contradicted:
  1. every wrapper carries the attribute (the 13 + 2 lines of the expected wrappers, `W07_4_Senses.swift:32-33`, and `W07_8_Disfavored` items 1–2);
  2. `count(of:)` carries one added attribute;
  3. `make(value:)`, whose original is disfavored, is not wrapped.
- No generator can satisfy both those assertions and the new locked `W07_9_Mirror` tests.

**Every assertion about the attribute that remains after the change:**

- **`W07_8_Disfavored`, item 1.** For each of 11 markers, the attribute appears exactly 0 or 1 times on the declaration line and leads it when present, and appears nowhere else in the block. I checked the expected flags against `Tests/Fixtures/W07/review/disfavored/Kit.swiftinterface`:
  - `init(_ text:, label: = "")` is true: reachable, because the labelled parameter has a default.
  - `init(value: = 0)` is true: reachable.
  - `make(value:)` is true: the original is disfavored and needs a label.
  - The two functions, the static function, the two properties, the labelled subscript and the two enum cases are false.

  All 11 agree with D-0061.
- **`W07_8_Disfavored`, `copiedAttributesStayBesideTheAddedOne`.** It now requires the whole block to equal the expected text with zero attributes. That is stronger than before, which compared the block without the attribute. The test's name now misdescribes it; that is harmless.
- **`W07_8_Disfavored`, the renamed test** (`aDisfavoredOriginalThatNeedsAYiddishNameIsWrappedDisfavored`). It requires:
  - exactly one block byte-equal to the full wrapper of `make(value:)`, including the leading attribute;
  - the manifest entry `מאך(ווערט:)`;
  - `unwrapped == [init() noRenameNeeded]`.

  This is at least as strong as the old test: it pins the presence, the form and the manifest, where the old one pinned absence.
- **`W07_8_Disfavored`, `typeAliasesAndImportsCarryNoSuchAttribute`:** unchanged and consistent with D-0061.
- **`W07_8_Mutability`, `W07_8_StaticReceivers`, `W07_8_Ownership`:** neutral. They compare `withoutDisfavored(…)` or feed hand-written sources to the form check and derivation, which accept both forms.
- **`W07_9_Mirror`** (new): it states the reachability rule in its header (`:10-15`) and pins 23 cases, including the "absent" case of a disfavored original that is reachable without a Yiddish label.

No remaining assertion contradicts the mirror rule.

## 2. My own diffs

**The three reverted files are byte-identical to their content before D-0059.** I ran `git show f9132e8^:<path> | cmp - <proposed>` for `״קיט.swift`, `״הויפן.swift` and `W07_4_Senses.swift`. All three are identical, with SHA-256 `277bf165…`, `9229fc53…` and `21e1fb02…`.

**"No wrapper in these two fixtures is reachable without a Yiddish label or has a disfavored original" is true.** I worked it out from the interfaces:

- Neither `Tests/Fixtures/W07/Kit.swiftinterface` nor `pile/Pile.swiftinterface` contains `@_disfavoredOverload`.
- The only wrapped initializer is `Box.init(value:)`. Its wrapper `init(ווערט value: Value)` needs its label: there is no default and no closure.
- The only subscript is `subscript(slot index:)`. It has a two-name parameter, so it is labelled, and the wrapper `subscript(שפאלט index:)` needs that label.
- Every other wrapper is a function, property or enum case with a Yiddish base name.
- The pile wrappers are the two `שפיץ()` functions.
- The unwrapped initializers (`Box.Label.init()`, `Store.init()`, the pile `init(items:)`) produce no line.

So the revert is right for every line.

**`W07_8_Disfavored.swift`.** `diff` shows exactly:

- the header comment;
- the marker list, which became pairs and gained the `make(value:)` marker;
- the item-1 expectation;
- the `copiedAttributes` expectation;
- the renamed test.

Nothing else changes. The Kit fixture's other expectations are untouched.

## 3. `W07.8.sh`: `1ef85110…` → `c8d2de6b…`

**Steps 1–3 are unchanged apart from three additions:**

- the template list gains `Sendable.swift.in` and `Ranking.swift.in`, written to `probes/`;
- one `os.makedirs` line;
- header comments.

The old step 4 (the D-0057 scan) is replaced by the mirror scan. Step 5 (the Sendable and ranking probes) and step 6 (`-dump-ast` comparison) are new. Nothing else in the file changed.

**Are the scanner's rule, the unit tests' rule and D-0061 the same?**

- The scanner (`mirror.py:156-160`) and the unit tests (`W07_9_Mirror.swift:10-15`) state the same rule. Each parameter is either:
  - `_`;
  - a label that stays English (`y == e`, which generalises the tests' "`wrappedValue`");
  - a parameter with a default;
  - or the **last** parameter with a function type.

  The rule applies only to `init` and `subscript`. A subscript's English labels are read from the forwarding call, so a one-name subscript parameter counts correctly as unlabelled.
- D-0061's own text ("whose labelled parameters all have defaults or are trailing closures") is looser than this. With several trailing closures, only the first may drop its label, so the tests' "last parameter" rule is the correct reading. D-0062 should say so.
- **Variadic parameters and SE-0286 forward scanning are not modelled**, neither by the generator rule nor by the script:
  - a labelled variadic parameter can be left out of a call entirely;
  - a required closure followed only by defaulted parameters is reachable with a trailing closure.

  I checked the prototype library with my own Swift-accurate rule (`d0062-review/reach2.py`). Of its 175 `init`/`subscript` wrappers, none has either shape, and both rules give **the same 63 reachable wrappers**. So this is latent, not a defect today.

**A real bug in the script's parameter splitter: `split_top` treats the `>` of `->` as a closing bracket.**

- `split_top("content: () -> C, label: Swift::Int = 1")` returns **one** parameter.
- Any parameter list where a function-typed parameter comes before another parameter is therefore mis-split.
- Then `len(english) != len(ps)`, and the wrapper is silently treated as not reachable.
- On the prototype this hits 4 wrappers: `Binding.init(get:set:)` ×2 (`״גיך־ו״י.swift:486, 494`), `NavigationSplitView` ×2 (`:1574, 1581`) and `Slider` (`:1843`). All of them happen to be correctly not reachable.
- Mutations on a reachable wrapper of that shape (`init(_ f: () -> Int, צעטל label: Int = 1)`):
  - **m5a**, the correct attribute present: a **false failure**, "attribute without reason".
  - **m5b**, the attribute missing: **passes silently**.
- The same splitter builds the keys for disfavored originals on both sides, so key matching stays symmetric. But the reachability verdict is wrong for that shape.
- See "Fix before applying".

**Floors.**

| Floor | Prototype | Today |
|---|---|---|
| declarations ≥ 550 | 691 | 629 |
| computed properties ≥ 200 | 245 | 243 |
| disfavored originals ≥ 700 | 839 in 17 interfaces | 839 in 17 interfaces |
| reachable ≥ 40 | 63 | 63 |
| wrappers of disfavored originals ≥ 50 | 62 | 0 (fails today, as intended) |

- These floors are sensible against vacuity.
- **But the last one tolerates 12 missing 62-class wrappers.** In mutation **m4** I deleted one such wrapper (`Button<S>(_:role:action:)`): 61 ≥ 50, so step 4 passes.
- D-0061 says the 62 "get wrappers again". Nothing in this change notices if the generator quietly drops a few of them and lists them as `unsupported-feature`. See "Fix before applying".

**My mutations of step 4** (base: a copy of the prototype `tmp/t0108/gproto2`):

| Mutation | Result |
|---|---|
| m1: attribute removed from a reachable wrapper (`Button(_ titleKey:, פּעולה:)`, line 502) | `attribute missing: 1 (reachable without a Yiddish label)` |
| m2: attribute added to a function with no reason (line 478) | `attribute without reason: 1` |
| m3: a 22-class wrapper inserted (`Button<S>(_ title: S, פּעולה action:)`, its original `@_disfavoredOverload` at SwiftUI interface line 29744) | `wrapper of a disfavored original reachable without a Yiddish label: 1` |
| m4: one 62-class wrapper deleted | **passes** (floor 61 ≥ 50) |
| m5a / m5b: the splitter cases above | false failure / silent pass |

The unmutated prototype scans clean with my run: 691 / 245 / 125 / 63 / 62 / 839 / 17 and 0 offenders. Today's library gives 566 "attribute without reason" and fails the 0 ≥ 50 floor. These numbers match the author's.

**Step 5 (from the code; I did not build).**

- The ranking probe reads, for each line marked `// first: T`, the first `decl=` node on that source line whose type matches `) -> (T[,)]`. That is the first parameter type of the declaration the call resolved to.
- The outer call's declaration reference comes before its base expression in `-dump-ast` order, so on `Text("x").navigationTitle(title)` it reads `navigationTitle`, not `Text.init`.
- It does distinguish `LocalizedStringKey`, `LocalizedStringResource`, `String` and `Substring`. A Yiddish call that resolved to the wrong overload would show a different first type and fail.
- It cannot tell a wrapper from its original, but step 6 covers that.
- It requires ≥ 14 marked calls.
- The Sendable probe is a plain compile.
- The author's logs show both probes failing today for the G1 and G2 reasons and passing on the prototype.

**Step 6.**

- It compares sorted `decl="…"` lists (locations stripped) of English code with and without `import ביבליאָטעק`. Those lists include full signatures, so a change of overload shows.
- The committed sample (108 lines, 2750 references) has a floor of 2000, so it can never skip.
- **Two gaps:**
  - The five apps' Mode A sources are compared only when `.mode-a` exists. Otherwise a line is printed and nothing fails.
  - The apps have no per-app floor. A `swiftc` crash that prints no `error:` line gives two empty lists, which compare equal.

  I recommend failing when `.mode-a` is missing under `GIKH_SAVE_EVIDENCE`, and a per-app floor (for example 1000).

**Review 14's open points.**

- "Properties in the disfavored-original cross-check": **closed**. `var` keys are read from the interfaces (`mirror.py:91-94`), and on the prototype all 125 attributed wrappers are accounted for, with 0 "without reason".
- "Floors on step 4": **closed**, apart from the tolerance of the 62-class floor noted above.
- "A missing interface file is skipped silently": now only covered indirectly, by the 700-originals floor. That floor would miss the loss of a small interface.

## 4. Is anything weakened?

No.

- D-0059's step 4 was one-sided: the attribute had to be everywhere. The new step 4 is two-sided: the attribute is missing where required, or present without a reason, and either fails. It is stricter wherever D-0061 makes a claim.
- Is the set exactly right?
  - On the prototype, the scanner's 125 = 63 reachable + 62 wrappers of disfavored originals, with 0 offenders.
  - My independent rule over all 175 `init`/`subscript` wrappers finds exactly the same 63 reachable.
  - The remaining 62 attributed wrappers are those whose originals the scanner keys as disfavored. The earlier review found no false positive in that key.
  - The 22 are absent: m3 shows the scanner would see one.
- Lost compared with D-0059: nothing that D-0061 still requires.

## 5. The author's notes

- **ArgumentParser's mode.** Its committed interface says `-language-mode 6`. The package's manifest is `swift-tools-version:6.0` with no `swiftLanguageModes` (`.build/checkouts/swift-argument-parser/Package.swift`), so mode 6 is genuine.
  - Of the 17 configured interfaces, the only other one in mode 6 is ObjectiveC's (`usr/lib/swift/ObjectiveC.swiftmodule/…`); all the rest say 5.
  - **D-0061's "mode 5 for every framework today except ObjectiveC" is wrong in its wording; its rule (the interface's own mode) is right.** D-0062 should correct the text: "except ObjectiveC and ArgumentParser".
- **W07.2 does not compare the per-target language mode with the manifest.**
  - The new `W07_9_LanguageMode` tests pin the generator's manifest.
  - Nothing pins the hand-editable `Package.swift` `swiftSettings` against it, and the locked `fp(WrapperModule)` ignores the new field.
  - The step-5 Sendable probe catches mode drift only for SwiftUI's `Button`/`onAppear`.
  - It would be cheap to add to W07.2 in this same lock change. Otherwise, record it as a follow-up task.
- **The cost:** two SwiftUI expressions that already contain an error now end in "unable to type-check this expression in reasonable time" instead of naming the missing member.
  - This only affects diagnostics for code that is already wrong; correct code is unaffected.
  - That is acceptable for this attempt, but it is a user-visible cost of the mirror rule (more overloads without the attribute). It belongs in D-0062 or `QUESTIONS.md` H7, beside the tentative underscore attribute.

## 6. Other findings

- `W07_8_Disfavored`'s test names (`everyForwardingWrapperCarriesTheAttributeExactlyOnce…`, `copiedAttributesStayBesideTheAddedOne`) now say the opposite of what the tests assert. If renaming would disturb the recorded test count, a comment would do.
- The combined patch: I did not re-apply it, because the six full copies are what will be applied. Their SHA-256 values match the author's README.

## Fix before applying

Each of these is cheap now and would be a lock change later.

1. **`split_top` in step 4** (the script's heredoc and `mirror.py`): do not count the `>` of `->` as a closing bracket (`ch == ">" and s[i-1] != "-"`).
   - Make `len(english) != len(ps)` a failure ("cannot read the parameters of …"), not a silent "not reachable".
   - Today this changes no verdict on the 175 wrappers, but it removes a silent pass (m5b) and a false failure (m5a).
2. **The 62-class floor:**
   - raise it to the recorded count (62), or close to it;
   - better, also assert from the manifest that the `unsupported-feature` entries caused by disfavored originals are exactly the 22-class symbols.

   Otherwise up to 12 of the wrappers D-0061 restores can go missing unnoticed (m4).
3. **Step 6:** add a per-app floor on references, and fail (rather than print) when `.mode-a` is missing under `GIKH_SAVE_EVIDENCE`.
4. **Optional, same change:** have W07.2 compare each wrapper target's `swiftLanguageMode` in `Package.swift` with the manifest's `languageMode`.

Also needed (decision text, not locked files): D-0062 should record that "trailing closure" means only the last parameter, that variadic parameters and forward scanning are not modelled (none exist today), the ArgumentParser wording correction, and the type-check cost.

## SHA-256 of the six files

| File | Before (locked, = main checkout) | After (proposed) |
|---|---|---|
| `Tests/GikhCoreTests/W07_8_Disfavored.swift` | `f86debf17964da8bb293b926c75dab2cf95b531f3a098416bdc095d00a0a5f42` | `112f22fc3b4fb5f039b90fd84abd83568637244ca49a99e0b7eb04b91ca7288e` |
| `Tests/Fixtures/W07/expected/״קיט/״קיט.swift` | `aca8ee88eda48f5931dad7cb94c61a8d19d18c11204ec5ac4dbf12906e0bcce9` | `277bf165dace6f5223b61adb360b6663164d2e74eff0429fed85299a83be6f6a` |
| `Tests/Fixtures/W07/pile/expected/״הויפן/״הויפן.swift` | `851078329da916f6fdaee05e6846e7ca56d95ef1dc435c93db8da2980397277c` | `9229fc538daa0b0ee3ec3ac3a3944600e6c45412c49be63111f85228dd11dd34` |
| `Tests/GikhCoreTests/W07_4_Senses.swift` | `616aecd5cf3cd11c9206892046ee6dd496304274931fe5cc5c1ff42ea0b73993` | `21e1fb02ab59ba6536131e361cb8e36ee6576871a7b5c87c74b6a2bb91efa7d0` |
| `scripts/checks/W07.8.sh` | `1ef851106d6d90a8af3f65ab100f5e25715ff010afc7b03e9e239acd1a942864` | `c8d2de6bd8ef47d83ce874fe0036b57e457d18fbb8e33000075073d3b9f278b9` |
| `Spikes/bibliotek-calls/README.md` | `0dc5b11a6f22688b20002c35d88f9cb0acb1cb314ce3d7e0b8f7df46cc1ca687` | `a42d135fb48b8a1384e35c632b5fd2f3055df9b3b31b601bf62db99eb663c9bd` |


<!-- first-part verdict: AGREE WITH FINDINGS — forced by D-0061, reverts byte-exact and correct, rule set verified (63 + 62, the 22 absent); before applying fix W07.8 step 4's `->` splitter (silent miss on closure-first inits), raise the 62-class floor, and give step 6 per-app floors -->

## Second part: the corrections

Scope: the corrected `scripts/checks/W07.8.sh` (`6815695b…`). I checked it with my own `diff` against the version I reviewed (`tmp/t0108/W07.8.sh.prev`, `c8d2de6b…`), and I reran the step-4 scan on my scratch copies under `d0062-review/`.

**Method.**
- Step 4 is the script's own heredoc, extracted unchanged. It is identical to the updated `lockchange/mirror.py`.
- My base copy is unchanged from the prototype `tmp/t0108/gproto2`: same `Sources/ביבליאָטעק`, same manifest.
- I did not build anything. Steps 1–3, 5 and 6 are judged from the code and from the author's logs.

### Does the diff contain anything other than the three corrections?

No. The `diff` shows only these changes:

1. **The splitter.** The fix is `ch == ">" and s[i-1] != "-"`. It is applied in all three places: the sweep's splitter (`:145-147`), step 4's `split_top` (`:418-422`) and `is_function` (`:473`).
   - The reachability rule is factored into `reachable_params`. It is the same rule as before.
   - Unreadable parameters now fail with "cannot read the parameters": a count mismatch, no call found, or a property whose forwarded member is missing.
   - A property whose body uses an implicit member (`.leading`) is now read: the receiver in `bm` is optional.
   - The interface reader now records every public func, init and subscript overload, each with its own reachability (`overloads`). It adds a key to `disfavored` only when the declaration is disfavored, so that set is the same set as before.
   - Because the splitter is fixed, the count of disfavored originals rises from 839 to 848. More of their parameter lists can now be read. The recorded comment says 848.
2. **The 62-class.**
   - The floor is now 62, the recorded count.
   - Two manifest checks are added.
3. **Step 6.**
   - The five apps are named, with a floor of 1000 references per app.
   - A Mode A directory that exists but lacks one of the apps fails.
   - Under `GIKH_SAVE_EVIDENCE`, missing apps fail. Without it, the run prints "NOT compared".

Nothing else changed: no other step, line or message.

**The other five files are unchanged since my review.** Their SHA-256 values are as before. Applying the regenerated `lockchange.patch` with `patch -p1` to copies of the six locked files reproduces all six copies byte for byte, with no `.rej` or `.orig` files.

### My reruns (corrected step 4, build-free)

| Run | Counts: declarations / properties / with / reachable / of-disfavored / originals / interfaces | Result |
|---|---|---|
| base (the prototype) | 691 / 245 / 125 / 63 / 62 / 848 / 17 | 0 offenders |
| **m4** (one 62-class wrapper deleted) | of-disfavored = 61 | Step 4's own scan reports nothing. The shell then fails it on the floor (`61 -ge 62` is false). **Fixed.** |
| **m5a** (closure-first reachable init, with the attribute) | — | 0 offenders. **The false failure is gone.** |
| **m5b** (the same init, without the attribute) | — | `attribute missing: 1 … (reachable without a Yiddish label)`. **The silent pass is gone.** |
| m1 (one reachable wrapper without the attribute) | — | `attribute missing: 1`. Unchanged. |
| m3 (a wrapper of a 22-class original) | — | `wrapper of a disfavored original reachable without a Yiddish label: 1`. Unchanged. |
| today's library | — | 566 "attribute without reason", 0 of-disfavored, and `a disfavored original that needs a Yiddish label is listed unsupported-feature: SwiftUI.View overlay(_:alignment:)`. |

The `overlay` finding is a true positive:
- D-0057 dropped `overlay(_:alignment:)` because its original is disfavored.
- The symbol needs its Yiddish label (`alignment:` has a default, but `overlay` is a modifier, so its base name is Yiddish).
- So under D-0061 the symbol must be wrapped.

### Does the author's argument against exact 22/62 counts from the interfaces hold?

Yes. I accept it.

**Why an interface-side count is the wrong measure:**
- The interfaces contain `#if compiler(…)` duplicate declarations, deprecated or unavailable overloads, and declarations outside the selection.
- So a count by (type, name, labels) over the interfaces cannot equal the number of wrappers the generator should write.
- I did not reproduce the author's figures of 35 and 68.
- The wrapper-side count, by full key (`of-disfavored`), gives exactly 62, and the floor uses that count.

**What the two manifest checks give, and their limit:**
- They are sound, and they caught the real `overlay` defect.
- On the corrected library they judge nothing. The prototype's manifest has no `unsupported-feature` entry (`0 … symbols`). Each 22-class original is one overload of a symbol whose other overloads are wrapped, and the manifest does not record overloads.
- So per-overload completeness rests on the exact floor of 62 together with the per-wrapper checks:
  - attribute missing or without reason;
  - a 22-class wrapper present.
- The manifest checks guard a different regression: a whole symbol wrongly marked unsupported.

**My conclusion:** together these give what I asked for. A single missing 62-class wrapper fails, and a present 22-class wrapper fails. They do not prove that every interface overload of the 62-class is wrapped. That is acceptable: such proof would need the generator's own selection logic.

### Small notes (no action needed before the lock)

- **The sweep's coverage drops**, from 87 to 62 wrappers today and from 65 to 62 on the prototype. The old count was inflated by the splitter bug.
  - The floor of 50 now has only about 19 % margin.
  - That is still acceptable, but it is worth recording in D-0062.
- **Variadic parameters and forward scanning are still not modelled.** No such shape exists today; this is as noted in part one. D-0062 should state it.
- The new `W07_9_Mirror` closure-first cases (25 cases in total) are in the unlocked test set. They should be locked together with the rest of task 0108's tests.

### The six files, final (ready to apply)

| File | Before (locked) | After (final) |
|---|---|---|
| `Tests/GikhCoreTests/W07_8_Disfavored.swift` | `f86debf17964da8bb293b926c75dab2cf95b531f3a098416bdc095d00a0a5f42` | `112f22fc3b4fb5f039b90fd84abd83568637244ca49a99e0b7eb04b91ca7288e` |
| `Tests/Fixtures/W07/expected/״קיט/״קיט.swift` | `aca8ee88eda48f5931dad7cb94c61a8d19d18c11204ec5ac4dbf12906e0bcce9` | `277bf165dace6f5223b61adb360b6663164d2e74eff0429fed85299a83be6f6a` |
| `Tests/Fixtures/W07/pile/expected/״הויפן/״הויפן.swift` | `851078329da916f6fdaee05e6846e7ca56d95ef1dc435c93db8da2980397277c` | `9229fc538daa0b0ee3ec3ac3a3944600e6c45412c49be63111f85228dd11dd34` |
| `Tests/GikhCoreTests/W07_4_Senses.swift` | `616aecd5cf3cd11c9206892046ee6dd496304274931fe5cc5c1ff42ea0b73993` | `21e1fb02ab59ba6536131e361cb8e36ee6576871a7b5c87c74b6a2bb91efa7d0` |
| `scripts/checks/W07.8.sh` | `1ef851106d6d90a8af3f65ab100f5e25715ff010afc7b03e9e239acd1a942864` | `6815695b71d4b1369d87bef878cba9ef97e87ec5dce1489dd70025cc4a60b052` |
| `Spikes/bibliotek-calls/README.md` | `0dc5b11a6f22688b20002c35d88f9cb0acb1cb314ce3d7e0b8f7df46cc1ca687` | `a42d135fb48b8a1384e35c632b5fd2f3055df9b3b31b601bf62db99eb663c9bd` |

### Is the change ready to apply?

The three fix-before-applying items are done and confirmed by my reruns, and nothing else changed. The change is ready to apply once D-0062 records:
- the "last parameter" reading of D-0061's trailing-closure rule, and that variadic parameters and forward scanning are not modelled;
- the ArgumentParser wording correction (it is mode 6, like ObjectiveC);
- the type-check cost;
- the sweep's corrected coverage.

The comparison of the language mode in W07.2 remains an optional follow-up.

VERDICT: AGREE WITH FINDINGS — all six files ready to apply; the corrections are right and complete (m4, m5a, m5b rerun), nothing else changed; D-0062 must record the last-parameter reading, the unmodelled variadic and forward-scan shapes, the ArgumentParser mode-6 wording, the type-check cost and the sweep's corrected coverage
