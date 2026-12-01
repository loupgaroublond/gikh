# Review 22: lock change D-0105, `scripts/checks/W07.9.sh` step 4 (check W07.9)

Reviewer: reviewer-d0104 (independent; did not write the change). Date: 2026-12-01.

- Current file: `scripts/checks/W07.9.sh`, SHA-256 `fedf600d4dec904f1b833f7776250ff04108c863574bade847f31a46a3446c11`.
- Proposed file: `…/tmp/lockchange-d0105/scripts/checks/W07.9.sh`, SHA-256 `9d412a5ef7358fc437b2405e338a10a8c812b2e6501ee51a993253f15d7a500a`.
- `diff`: the header comment of step 4 (lines 21-22 become 21-23) and line 411, the `want`
  dictionary: 22 `{Button 2, LabeledContent 2, Section 5, WindowGroup 3, ForEach 5, Group 5}` becomes
  25 `{Button 2, DragGesture 1, ForEach 6, Group 5, LabeledContent 2, Section 5, SpatialTapGesture 1,
  WindowGroup 3}`. Nothing else.

Method: read D-0061, D-0074 item 3, D-0084; read `bibliotek/manifest.yaml` (the working copy equals
`HEAD`, `sdkVersion: "27.2"`); read the interfaces in the SDK the scripts use
(`xcrun --sdk macosx --show-sdk-path`, MacOSX27.2.sdk; plain `xcrun --show-sdk-path` gives the
Command Line Tools SDK here, whose line numbers do not match); extracted step 4's Python from each
version of the script and ran it alone on the manifest and on four altered copies.

**Not run:** the whole check (it builds the library and compiles the probes; no builds were
allowed). Steps 1-3 and the `gikh bridge --families` half of step 4 are untouched by every version
discussed here.

## 1. Are the three rightly `disfavored-original`? Yes, all three. No generator defect.

D-0061 item 2: an original that is itself `@_disfavoredOverload` and can be called without writing
a Yiddish label is not wrapped. D-0084 item 3: such a gap is recorded, not withheld.

| record | SwiftUI interface | marked | reachable without a label | constant range |
|---|---|---|---|---|
| `DragGesture init(minimumDistance:coordinateSpace:)` | 4885-4890: `@_disfavoredOverload … public init(minimumDistance: CGFloat = 10, coordinateSpace: CoordinateSpace = .local)` | yes | yes, both have defaults: `DragGesture()` | no |
| `SpatialTapGesture init(count:coordinateSpace:)` | 31091-31096: `@_disfavoredOverload nonisolated public init(count: Int = 1, coordinateSpace: CoordinateSpace = .local)` | yes | yes: `SpatialTapGesture()` | no |
| `ForEach init(_:content:)` | 28689: `@_disfavoredOverload nonisolated public init<V>(_ data: Range<Int>, @TableRowBuilder<V> content: …)` | yes | yes: unlabelled value and a trailing closure | no `@_semantics` on it |

- (a) The two gestures: the manifest's `incompleteFamilies` lists each with its siblings
  (`init(minimumDistance:coordinateSpace:)` over `CoordinateSpaceProtocol`, and the `inputKinds:`
  form), all of which are entries (step 4's R3 test passes). Their word was `coordinate`, one of
  D-0084 item 7's eleven. That the family was withheld before the word arrived I take from the
  implementer's report; the rule (R2) makes it so, I did not rebuild the old state.
  Both are also soft-deprecated (`deprecated: 100000.0`). The generator counts a deprecation only
  when its version is at or below the deployment target (`InterfaceReading.swift:779`), an older
  rule that this change does not touch; either label would be an R3 gap with the same effect (no
  wrapper, recorded).
- (b) The table-row `ForEach` over `Range<Int>`: of the 11 `requires_constant_range` uses in the
  SwiftUI interface none is on line 28689. The three constant-range `ForEach` overloads that do
  carry it (SwiftUI 13521, 13524; SwiftUICore 22304) are recorded `unsupported-feature`. That is
  exactly D-0074 item 3 ("the attribute is the only marker … No name list").
- All 25 `disfavored-original` records, not only the three, are marked `@_disfavoredOverload` at
  the interface and line the manifest names, and none carries the constant-range attribute
  (checked by program, see §3).

The old number was a snapshot of SDK 27.2 with the lexicon and selection of 30 November; it was
not catching anything here.

## 2. Does the proposed expectation pin less than the old one? No.

Same form (exact dictionary by type), same other tests. On today's manifest the current script's
step 4 reports 1 problem (the dictionary), the proposed one 0:
`36 unwrappedOverloads (variadic 5, disfavored-original 25, unsupported-feature 6), 44 incompleteFamilies items (deprecated 4, variadic 6, disfavored-original 25, unsupported-feature 9)`.

## 3. Is an exact dictionary the right kind of pin? I recommend changing the form now.

The exact dictionary says "something changed", not "something is wrong". It has now been wrong
twice in substance within two days (22 was a snapshot; 25 is one too), and W09 adds words and
selection items steadily (task 0130 alone found six missing symbols). Each arrival that completes a
family with a disfavored member needs another reviewed lock change that verifies by hand what a
program can verify.

Corrected file: `/Users/yankee/.claude/jobs/7b2fa5e1/tmp/review-d0105/scripts/checks/W07.9.sh`,
SHA-256 `4cb93a6af25d1f929cffd1931856bf532604c0041667121ece7c19da3227e20b`. Against the proposed
file it changes only the header comment of step 4 and, in step 4's Python:

1. **Floors by type** instead of equality: the 25 of today (`Button ≥ 2, DragGesture ≥ 1,
   ForEach ≥ 6, Group ≥ 5, LabeledContent ≥ 2, Section ≥ 5, SpatialTapGesture ≥ 1,
   WindowGroup ≥ 3`). None of the known records may disappear; more, and other types, may come.
2. **Every `disfavored-original` record is checked against the SDK**: the declaration at the
   record's `interface` and `line` (its `@available` lines, then the declaring line) must carry
   `@_disfavoredOverload`, and must not carry `swiftui.requires_constant_range`. The SDK is found
   as the other checks find it (`xcrun --sdk macosx --show-sdk-path`); if it or an interface is
   missing, the step fails.
3. Unchanged: every record is in `incompleteFamilies`, its signature has an entry, R2 and R3 on
   siblings, the `--families` line count.

Measured with step 4's Python alone:

| manifest | corrected step 4 |
|---|---|
| today's | 0 problems |
| a `variadic` record (`Schema init(_:version:)`) relabelled `disfavored-original` | fails: "the interface does not mark it @_disfavoredOverload" |
| the constant-range `ForEach` (13521) relabelled `disfavored-original` | fails: "is a constant-range overload … (D-0074 item 3)" |
| one `Button` record removed | fails: "SwiftUI.Button has 1, at least 2 expected" |
| one record's line number off by one | fails: not marked |
| no SDK path | fails: 25 "cannot be read in the SDK" |

The first two the exact dictionary catches only as a wrong number (and not at all if a
compensating record disappeared); the fourth it never catches.

**What the corrected form no longer catches, stated plainly:** a new record that is genuinely
`@_disfavoredOverload` in the interface but should have been wrapped because it cannot be reached
without a Yiddish label (D-0061 item 2's second condition; "the other 62 get wrappers"). The exact
dictionary would notice that as a count change; nothing else does (W07.8 step 4 judges the wrappers
that exist, not missing ones). Testing reachability in the check would mean repeating the
generator's label logic with the lexicon, which I did not want to put, unrun, into a locked script.
If the orchestrator weighs that gap more than the repeated lock changes, the proposed file is
correct as it stands and can be applied unchanged (SHA-256 `9d412a5e…`); it is not wrong, only
short-lived.

Because I could not run the whole script, the corrected file needs one full W07.9 run before it is
locked.

## 4. `bash -n`

Passes on the current, the proposed and the corrected file.

Scratch: only the corrected script remains.

VERDICT: APPLY WITH CHANGES — the three records are correct and the 25 are right, but make step 4 hold its meaning: floors by type (today's 25) plus a test of every `disfavored-original` record against the SDK interface (`@_disfavoredOverload`, no constant-range attribute); corrected file SHA-256 4cb93a6af25d1f929cffd1931856bf532604c0041667121ece7c19da3227e20b; the proposed file unchanged is an acceptable fallback
