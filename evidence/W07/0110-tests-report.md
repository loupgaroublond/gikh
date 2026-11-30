# Task 0110 and the recording half of task 0107: tests report

Authors: tests-0110 (retired for context size; braindump `evidence/handoffs/tests-0110.md` in the main
checkout) and tests-0110b (this report, which supersedes the draft). Tests-first: nothing under `Sources/`
was touched; the rules were validated against a throwaway prototype in scratch.

## The count (D-0065, SDK 27.2, the current selection)

**Without any change, 25 overload families are incomplete: 59 overloads** of a base name and type with a wrapped
member that a call of the same shape can reach have no wrapper. By class (prototype with completion disabled,
the predecessor's measurement; the 22 after `requires_constant_range` / `Range<Int>` ForEach overloads were
classed `unsupported-feature`):

| class | overloads | families |
|---|---|---|
| not selected | 24 | 14: `View.overlay`, `Shape.fill(style:)`, `View.gesture`, `View.onTapGesture` (3), `View.contextMenu`, `withAnimation`, `Slider` (7), `ScrollView`, `SortDescriptor` (4), `NSAttributedString.init(string:)`, `URLSession.data(from:)`, `Sequence.joined()`, `String.init(localized:)` |
| D-0061 disfavored original (task 0107's 22) | 22 | Button 2, LabeledContent 2, Section 5, WindowGroup 3, ForEach 5, Group 5 |
| unsupported feature | 7 | ForEach (Range) 4, List 3 |
| missing words | 2 | `Argument.init(parsing:…)` (`parsing`), `keyboardShortcut(_:modifiers:)` (`modifiers`) |
| variadic | 2 | `Schema.init` |
| deprecated | 2 | `frame()`, `onChange(of:perform:)` |

The reviewer's other families (`badge`, `help`, `toolbar`, `transition`, `searchable`, `confirmationDialog`,
`navigationTitle`, `chartYAxisLabel`, `PlottableValue.value`, `iso8601`) are complete: all their overloads share
one signature and are wrapped together. W07.9 compiles a pair for each and they resolve correctly.

**With the rules below (prototype, regenerated at SDK 27.2):** R1 adds 36 overloads; R2 then **withholds 9
selected symbols until 11 words exist** (`parsing, comparator, criteria, indicators, maximum, neutral, ticks,
modifiers, coordinate, kinds, edges`): `overlay(_:alignment:)` (`edges`), `keyboardShortcut(_:)`,
`ScrollView.init(_:content:)`, `Slider.init(value:in:label:onEditingChanged:)`,
`Slider.init(value:in:step:onEditingChanged:)`, `onTapGesture(count:perform:)`, `withAnimation(_:_:)`,
`SortDescriptor.init(_:order:)`, `Argument.init(help:completion:)`. Entries 786 → 784. The manifest records 31
`unwrappedOverloads` (disfavored-original 22, unsupported-feature 7, variadic 2) and 55 `incompleteFamilies`
items (missing-words 22, disfavored-original 22, unsupported-feature 7, variadic 2, deprecated 2).

**H2 (D-0074 item 4) does not change the 22.** With "an `@autoclosure` last parameter is not a trailing closure"
applied to both the D-0061 reachability rule and the call shapes, the regenerated manifest is byte-identical
in `entries`, `unwrapped` and `unwrappedOverloads` to the one without it: still exactly 22 `disfavored-original`
overloads, same types. No disfavored original in the selection's families has an autoclosure last parameter. The
fixture gains two cases (14, 15) so the rule is pinned anyway.

**Consequence for the apps (needs a decision before 0110 is implemented).** The Mode A sources of the examples
use five of the nine withheld symbols: `.overlay(…)` (swiftui `Styling.swift:10`), `.keyboardShortcut("n")` and
`.keyboardShortcut(.defaultAction)`, `withAnimation(…) {…}` (3 places), `Slider(value:in:) {…}` and
`Slider(value:in:step:)`, `SortDescriptor(\.x, order:)`. Under R2 those become `unwrapped` (fallback
`untranslated`): W07.5 stays satisfied, but the apps' Mode B would show English for them until the words exist.
Recommendation: a translation task for the 11 words (suggested tier, which agents may add; no canonical change)
that lands before or with 0110's implementation. Then nothing is withheld that an app uses.

## The rules the tests pin (each a design point; recommendation first)

- **Call shape.** What a call writes: the labels in parentheses (a defaulted or variadic parameter may be left
  out) plus trailing closures (a suffix of the written parameters with function types that are **not
  `@autoclosure`**; none for subscripts). Two overloads of one base name, in one namespace, both static or both
  not, both called or both read, are *confusable* when they share a shape. For initializers and subscripts a
  shape that writes no translated label (only `_`, and a property wrapper's `wrappedValue`) is ignored: it
  reaches the English originals directly (D-0061). A protocol requirement and its default implementation are one
  member. Cross-type families (`Text.font` vs `View.font`) are out of D-0065's scope; W07.9 keeps guard pairs
  for them, and they pass.
- **R1 completion (recommended over refusing).** An overload that no rule of its own skips and that is
  confusable with a selected or added overload is added and wrapped like a selected one, to a fixpoint (case 13:
  two hops). Refusing the selection would make 25 families an error today and translation would block the
  build; `gikh scan` regenerating the selection would drop hand-added siblings.
- **R2 together or not at all.** When a selected or added overload lacks words (missing, ambiguous, another
  keyword's word), the whole connected family is withheld: a selected member becomes `unwrapped` with that word
  reason, fallback `untranslated`, `words` = the missing words in the order of the overloads lacking them; no new
  `UnwrappedReason`. Added-but-withheld overloads are not in `unwrapped` (not selected). `--missing-words` lists
  the added overloads' words for the translator (`usedBy` names them). See the app consequence above.
- **R3 recorded, not withheld.** An overload skipped by a rule of its own (D-0061's disfavored original,
  variadic, unsupported feature, deprecated) never withholds its family; it is recorded in `incompleteFamilies`
  when confusable with a wrapped one, and in `unwrappedOverloads` when a wrapped signature has it as an overload
  (task 0107). W07.9 step 3 shows the D-0061 ones are loud: the labelled Yiddish `Button`, `Section` and
  `LabeledContent` with a `String` value do not compile (no silent sibling).
- **R4 (new, found by W07.9 against the prototype): disfavoring follows the English winner.** D-0061 item 2(b)
  disfavors an initializer or subscript wrapper an English call could reach. With R1 that can flip a Yiddish
  call: `Panel(1, align: 2)` takes `init(_:align:)` in English, but its wrapper is disfavored (its `align` has a
  default) while the added `init(_:align:edges:)` wrapper is not, so `Panel(1, גלייכונג: 2)` took the sibling
  (`evidence/W07/0110-w079-prototype-before-R4.log`, fixture pair 4). The prototype's rule: for a shared shape that
  writes a Yiddish label, when the overload English takes (approximated as the one with the fewest parameters,
  if unique) is disfavored only by 2(b), every other wrapper of that shape is disfavored too. It changes nothing
  in the SDK library (regenerated: byte-identical) and keeps the locked `W07_9_Mirror` passing (Box's
  `init(_:label:)` is its shape's winner and stays without the attribute). **This amends D-0061 item 2's
  "exactly when (a) or (b)"; it needs a decision.** The unit tests do not pin the attribute (only W07.9's
  compiled pair does), so an implementer may choose another fix that makes pair 4 resolve correctly.
- **Never an error.** Incomplete families are recorded, not refused (D-0065 left error vs warning to these
  tests).
- **Where it is listed: `gikh bridge --families`** (not `scan`: families need interfaces, selection and lexicon,
  which only `bridge` reads). It prints `BibliotekManifest.familiesText`, exit 0.
- **Manifest format.** Two optional sections after `unwrapped`, written only when non-empty (every locked
  expected manifest stays byte-identical):
  `unwrappedOverloads: - {namespace, english, gap, interface, line}` and
  `incompleteFamilies: - {namespace, english, gap, [words], siblings, shape, interface, line}`; `words` only for
  word gaps; R2 records only word gaps that withheld something; sorted by namespace, English, interface order,
  line. `gap` values: `missing-words, ambiguous-words, keyword-word, disfavored-original, variadic,
  unsupported-feature, deprecated`.
- **Open, not tested:** the sense choices of added siblings (the prototype inherits the family's choices for
  shared words); Swift's forward scan of trailing closures and multiple trailing closures are approximated; two
  English base names mapping to one Yiddish base name; R4's "fewest parameters" approximation of Swift's
  ranking; a family whose English winner has a disfavored original next to a 2(b)-disfavored sibling.

## Finding F-A (not 0110's rule; needs its own task)

The two `ParseStrategy.iso8601` wrappers (Date and DateComponents) forward to `ParseableFormatStyle.iso8601`, not
to their own originals. Their originals are `@_disfavoredOverload`; inside `extension ParseStrategy where Self ==
Date.ISO8601FormatStyle`, the forwarding expression `Self.iso8601` also sees the non-disfavored member of
`ParseableFormatStyle` (the style conforms to both) and takes it. Present at head `39abf6c` (JSON dump of the
`_יסוד` wrapper module: wrapper `s:10Foundation13ParseStrategyP009___Ghcfp…iso8601…vpZ` → body refers to
`s:10Foundation20ParseableFormatStylePA2A4DateV07ISO8601cD0VRszrlE7iso8601AGvpZ`). The value is the same, the
declaration is not. W07.9 leaves this pair out (comment in the probe) because the Yiddish call does take the
right wrapper; the check that would catch it compares each wrapper's forward with its own original, which
needs the interface position of the original, not just a call. `gikh bridge --forms` checks the syntax only.

## The API the held tests assume

Held file: `Tests/Fixtures/W07/families/held/W07_11_Families.swift.txt` → `Tests/GikhCoreTests/W07_11_Families.swift`
(suite `W07_11_Families`, 21 tests; `W07_9_` belongs to task 0108 and `W07_10_` to task 0106, so the suite takes
`W07_11_` while the check is W07.9). New in `GikhCore`:

- `public enum OverloadGap: String, Hashable, Sendable, CaseIterable` with cases `missingWords = "missing-words"`,
  `ambiguousWords = "ambiguous-words"`, `keywordWord = "keyword-word"`, `disfavoredOriginal = "disfavored-original"`,
  `variadic`, `unsupportedFeature = "unsupported-feature"`, `deprecated` (in this order: `familiesText` counts follow it).
- `public struct UnwrappedOverload: Hashable, Sendable { namespace: Namespace; english: Signature; gap: OverloadGap;
  interface: String; line: Int }` (`interface` = the manifest `inputs` label; `line` 1-based).
- `public struct FamilyGap: Hashable, Sendable { namespace: Namespace; english: Signature; gap: OverloadGap;
  words: [String]; siblings: [Signature]; shape: String; interface: String; line: Int }` (`shape` written as a
  call: `cover(_:)`, `show {}`, `init(_:action:)`, `subscript(_:slot:)`).
- `BibliotekManifest.unwrappedOverloads: [UnwrappedOverload]` and `.incompleteFamilies: [FamilyGap]`, empty by
  default, part of `==`, rendered by `text` and read by `load`; `load` refuses a bad `gap` (`invalidValue(…, key:
  "gap", problem: "unknown gap")`), a bad `line` (`"not a line"`), a bad sibling (`key: "siblings", problem: "not a
  signature"`), an unknown key (`unknownKey`) and a missing one (`missingKey`), at the item's line.
- `BibliotekManifest.familiesText: String`: one line per `incompleteFamilies` item, `<namespace> <english>: <gap>[
  (<words>)]; shares <shape> with <siblings, comma-separated>`, then `<n> overloads in incomplete families[: <gap>
  <count>, …]` in `OverloadGap` order, each line ending in `\n`.
- `gikh bridge --families` prints it (exit 0).
- Unchanged signatures: `BibliotekGenerator.generate(…)`, `BibliotekGenerator.missingWords(…)` (its
  `usedBy` lists added overloads too, as `"Kit.Shown tint(_:zoom:)"`).
- Helpers from locked support files only (`W07`, `W07Review`, `W07Review2`, `fp`, `scalars`, `expectW07Bytes`,
  `W07Failure`); identical at head.

## Check W07.9

`scripts/checks/W07.9.sh` (exports `NO_COLOR=1`, D-0076). Observes the declaration each call resolves to with
`swiftc -dump-ast -dump-ast-format json` (`decl_usr`, exact even between same-signature overloads); a wrapper's
target is the first USR referenced in its body. Steps: (1) the fixture generated with the built `gikh` in a
temporary root, 7 English/Yiddish pairs including the H1 shape (`card.cover(Paint())`, `Paint` fits both
overloads) and R4's pair 4, plus the withheld `tint` family having no Yiddish name; (2) the SDK library: the
reviewer's `overlay` pairs, pairs for `fill`, `badge`, `help`, `toolbar`, `transition`, `searchable`,
`confirmationDialog`, `navigationTitle`, `chartYAxisLabel`, `PlottableValue.value`, and cross-type guards
(`font`, `foregroundStyle`, `opacity`, `padding`, `frame`, `max`); a withheld pair (R2) is reported, not
compared; at least `SDK_MIN_COMPARED=24` pairs are compared (28 in the probe; 26 compared with R1–R3 because the
overlay pairs are withheld; two more may go before the probe is too thin); (3) D-0061's labelled forms are
loud; (4) the manifest's records (exactly the 22 by type; R2/R3 consistency) and `gikh bridge --families` (one
line per item plus the count). Runtime about 1.5 minutes after the builds.

Against the prototype (all new files, prototype sources; `evidence/W07/0110-w079-prototype.log`):

```
fixture: 7 pairs compared, 7 resolve to the wrapper of their English twin's declaration, 0 do not, 0 unreadable
fixture: the family of tint(_:) is withheld (no Yiddish name), as its sibling lacks the word zoom
sdk: withheld families (R2; their Yiddish calls do not exist until the words are added), pairs not compared:
   SwiftUI.View overlay(_:alignment:) (missing-words)
sdk: 26 pairs compared, 26 resolve to the wrapper of their English twin's declaration, 0 do not, 0 unreadable
d0061: Button(s, …: …) with a String is a compile error in Yiddish only (no silent sibling)
…
manifest: 31 unwrappedOverloads (…), 55 incompleteFamilies items (…), 0 problems
bridge --families: 55 overloads in incomplete families: missing-words 22, disfavored-original 22, variadic 2, unsupported-feature 7, deprecated 2
W07.9 passed: …
```

Against the unmodified head sources (`39abf6c`, copied to scratch with only the new files added;
`evidence/W07/0110-w079-head.log`), it fails for the right reasons:

```
FAIL: fixture: the probe's Yiddish names are not all wrapped (R1: … are added)
   pair 1: different: English s:3Kit5ShownPAAE5cover_5edges… / Yiddish forwards to s:3Kit5ShownPAAE5cover_5align…
FAIL: fixture: tint(_:) has a Yiddish wrapper although its sibling tint(_:zoom:) lacks a word (R2)
   pair 1: different: English s:7SwiftUI4ViewPAAE7overlay_20ignoresSafeAreaEdges… / Yiddish forwards to s:7SwiftUI4ViewPAAE7overlay_9alignment…
FAIL: sdk: 1 Yiddish calls resolve to another declaration than their English twins (first: pair 1)
FAIL: manifest: 1 problems; first: unwrappedOverloads disfavored-original by type {}, expected {…}
FAIL: gikh bridge --families failed
W07.9 FAILED: fixture: the probe's Yiddish names are not all wrapped …
```

The SDK `pair 1` line is the reviewer's H1 reproduced: English `overlay(_:ignoresSafeAreaEdges:)`, Yiddish the
wrapper of `overlay(_:alignment:)`.

## Validation of the unit tests

In the prototype (scratch copy of this workspace's base plus the prototype sources, the held file un-held):
`swift build --build-tests -Xswiftc -warnings-as-errors` clean; `swift test --skip-build --skip '\.W08_'` →
`✔ Test run with 591 tests in 73 suites passed` (570 + the 21 new; every locked suite of the base passes with
R1–R4 and H2 applied). Before the fixture's new cases (14, 15) were in the expected manifest, the two
whole-manifest tests failed as they should. `python3 -I scripts/testlock.py verify` in the workspace reports only
the new, unlocked files (20 problems, all under `Tests/Fixtures/W07/families/` or `scripts/checks/W07.9.sh`): no
locked file changed.

## What a wrong implementation could still pass

- Completion that gets trailing-closure shapes wrong beyond the fixture's cases (3, 14), or Swift's forward-scan
  matching of several trailing closures.
- R4 done another way, or not needed elsewhere: only one compiled pair (fixture 4) exercises it; the SDK has no
  such family today.
- Loudness of the D-0061 class is probed for Button, Section and LabeledContent only (not ForEach, Group,
  WindowGroup).
- A withheld SDK family is only checked to be `unwrapped` with a word reason; that its Yiddish name is absent is
  probed in the fixture (case 4) only.
- `SDK_MIN_COMPARED` tolerates two more withheld pairs.
- Sense choices of added siblings are not checked.

## Choices no decision settles (for the orchestrator to record)

1. R1–R3 as above (completion, together-or-not-at-all, own-rule gaps recorded): D-0065 left error vs warning open;
   this makes it neither (recorded, never refused).
2. R4 (amends D-0061 item 2), or another fix for the flip it addresses.
3. The 11 words to be translated before or with 0110 so no app symbol is withheld.
4. Manifest sections and their format; `gikh bridge --families`; the `OverloadGap` names.
5. Suite prefix `W07_11_` for check W07.9 (the prefixes `W07_9_` and `W07_10_` are taken).
6. Fixture cases 14 and 15 assume H2 (task 0106) is implemented first; 0110's implementer builds on it.
7. F-A goes to a new task; W07.9 leaves the iso8601 pair out.
8. `SDK_MIN_COMPARED=24`.

## Files

Added (all new; hashes in `evidence/W07/0110-tests-before-lock.sha256`):
- `Tests/Fixtures/W07/families/Kit.swift` (cases 1–15), `Kit.swiftinterface` (swiftc 6.4.2:
  `swiftc -emit-module -emit-module-interface-path … -enable-library-evolution -module-name Kit -swift-version 6
  -target arm64-apple-macosx27.0 Kit.swift`), `config.yaml`, `selection.yaml`, `lexicon/{canonical,suggested,candidates}.yaml`
  (placeholder words; `zoom` missing on purpose), `expected/manifest.yaml`, `held/W07_11_Families.swift.txt`
- `scripts/checks/W07.9.sh`

Evidence (not to be locked): `evidence/W07/0110-tests-report.md` (this),
`evidence/W07/0110-tests-before-lock.sha256`, `evidence/W07/0110-w079-prototype.log`,
`evidence/W07/0110-w079-prototype-before-R4.log` (older script revision; shows pair 4 before R4),
`evidence/W07/0110-w079-head.log`, `evidence/W07/0110-prototype.diff` (the prototype's source changes against
this workspace's base, for reference only; it includes the H2 change of task 0106 that the measurement needed).

Changed after the predecessor: the held file renamed from `W07_10_Families` (collision with task 0106); fixture
cases 14–15 with their words and selection items; W07.9: `NO_COLOR=1`, withheld pairs reported instead of
failing as unreadable, the fixture compares the pairs it can even when some names are missing, wrapper USR
shown, iso8601 pair left out (F-A), the dead tuple line removed, threshold settled.

## Cleanup

Deleted: the prototype copy and its `.build` (956 MB), the scratch copy of head and its `.build`, the fixture
roots, probe and synthesis outputs in scratch, the workspace's empty `.build`. Afterwards: workspace `du -sh` 11M,
scratch (`tests-0110b/`, logs and manifests only) 1.9M. No spurious build failure occurred.

VERDICT: DONE
