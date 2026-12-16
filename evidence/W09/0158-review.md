# Tasks 0157 and 0158: independent review (generator, regenerated library, three proposed lock changes)

Reviewer workspace `t0158`, change on top of `lpqsktsm`. Under review: `twwvmuox` (generator), `xomwozyv`
(library), `lpqsktsm` (report, parity outputs, `evidence/W09/0158-proposed-lock-change/{w07,t0151,w07.8}.patch`).
Written early, extended as the review goes.

## Findings (most severe first)

No finding blocks. The notes below are for follow-up tasks.

**N1 (note; task 0157 trades one context for the other).** `viaProtocol` makes every wrapper of a static in
`extension ShapeStyle where Self == T` reach the PROTOCOL's static. In a generic context (`foregroundStyle(.x)`,
`func take<S: ShapeStyle>(_: S)`, the apps' usage) the English reaches the protocol's too: fixed. In a CONCRETE
context (`HierarchicalShapeStyle.secondary`, `let s: HierarchicalShapeStyle = .secondary`, `Material.bar`,
`let m: Material = .bar`) the English reaches the concrete type's own static (`HierarchicalShapeStyle.secondary`,
`Material.bar`), which the OLD wrapper (`Self.E`) matched and the new one no longer does, because the library has
no wrapper of those concrete statics (it has one for `Color.yellow`/`Color.white`, which therefore stay right in
a `Color` context). SIL per function (`swiftc -emit-sil -Onone` against the built library; probes
`english/E.swift`, `yiddish/Y.swift`, `oldform/O.swift` = the generator's old `Self.E` form):

| probe | English | Yiddish (new) | old form |
|---|---|---|---|
| `HierarchicalShapeStyle.secondary` / `: HierarchicalShapeStyle = .secondary` | `HierarchicalShapeStyle.secondary` | `ShapeStyle<>.secondary` | `HierarchicalShapeStyle.secondary` |
| `: Material = .bar` | `Material.bar` | `ShapeStyle<>.bar` | `Material.bar` |
| `: Color = .yellow` / `.white` | `Color.yellow` / `.white` | same as English | same |
| `take(.secondary)`, `take(.yellow)`, `take(.bar)`, `Text.foregroundStyle(.secondary)` | `ShapeStyle<>.…` | same as English | `HierarchicalShapeStyle.secondary`, `Color.yellow`, `Material.bar` (differ) |
| `d.formatted(.dateTime)` | `FormatStyle<>.dateTime` | same as English | `ParseableFormatStyle<>.dateTime` (differs) |
| `d.formatted(.iso8601)` | `FormatStyle<>.iso8601` | same as English | `ParseableFormatStyle<>.iso8601` (differs) |
| `Date(s, strategy: .iso8601)` | `ParseStrategy<>.iso8601` | same as English | `ParseableFormatStyle<>.iso8601` (differs) |

So `FormatStyle`/`ParseStrategy` are fixed in every context tried, and `ShapeStyle` in the generic contexts the
five apps use (W09x.11: no new line, see below); the concrete-context form is newly different. Values are equal
(D-0132: "not observable in today's SDK"). Not blocking: no example app and no ordinary SwiftUI program on the
normal path writes a style through a concrete-typed binding as often as through `foregroundStyle(.x)`, the
difference is in declaration identity only, and no locked check passes wrongly. Follow-up: wrap the concrete
types' own statics (`HierarchicalShapeStyle.secondary` etc., `Material.bar` etc.) under the same Yiddish word,
as `Color.yellow` already is, so that both contexts match; record the trade-off in D-0132's successor.

**N2 (note).** `w07.8.patch` reads only static PROPERTIES of the `viaProtocol` form; a static FUNCTION of
such an extension (none generated today) would be reported loudly as "cannot read the parameters", never pass
wrongly. When one appears, the check's function branch needs the same alternative.

**N3 (note, pre-existing).** W07.8's disfavored key is `(context, name)` without the `Self ==` type, so a
getter that forwarded to ANOTHER member that is also disfavored in the same protocol (e.g. `ParseStrategy.dateTime`
for `ParseStrategy.iso8601`) is not caught. Same for the old form; the patch neither adds nor removes this.

**N4 (note).** A `mutating get` with a `nonmutating set` original would get a `nonmutating _modify` that does
not compile (yielding a mutating access). Loud, and none exists in the library; recorded for completeness.

### Task 0158's `_modify`: behaviour (all equal to the original)

Form replica (`form/main.swift`, `swiftc -Onone` and `-O`, both `ALL SAME`): the generator's exact accessor
text (get/set/_modify) and the old one (get/set) over originals of each kind; event logs compared:

| original | `+=` / `append` through the original | new wrapper | old wrapper |
|---|---|---|---|
| stored, `willSet`+`didSet` | willSet, didSet | same | same |
| stored, simple `didSet` (no oldValue), append | didSet-simple | same | same |
| stored, `didSet` using `oldValue`, append | didSet-old 1 | same | same |
| computed get/set | get, set | same | same |
| `nonmutating set` (struct over a class box) | box-didSet, `[1]` | same | same |
| class, `willSet`/`didSet`, overridden with `didSet` in a subclass | C.willSet, C.didSet, D.didSet | same | same |
| protocol requirement `{ get set }` via extension | QS.didSet | same | n/a |
| `@Observable` `+=`, `append` | `onChange` fired 1 | same | same |
| `@Published` `+=` | `objectWillChange` 1, `$n` `[1]` | same | same |

Real wrappers of the regenerated library (`rev` executable, built against the workspace, `ALL SAME`):

| call | English | Yiddish |
|---|---|---|
| `d["k", default: f()] += 1`, key absent: evaluations of `f` | 1 | 1 (the old get/set form: **2**, reproduced with the old accessor text) |
| same, key present | 0 | 0 |
| `d["k", default: []].append(…)` twice | `["k": [1, 2]]` | same |
| `s.unicodeScalars.append`, `.removeFirst()` | `bcd` | same |
| `NSMutableParagraphStyle.lineSpacing += 2` with a KVO observer (`.prior`) | prior 1, after 1, 2.0 | same |
| `NSTextView.isEditable.toggle()` with KVO | prior 1, after 1, false | same |
| `DateInterval.start += 60` | equal intervals | same |
| `CGRect.origin.x += 5` (origin `_modify`, then the type-corrected `x`), `size.width *= 2` | `(6, 2, 6, 4)` | same |
| `EnvironmentValues.layoutDirection = .rightToLeft` | `rightToLeft` | same |
| `d["k", default: d.count] += 1` (overlapping access) | runtime exclusivity trap | same trap (the old form traps too) |

Throwing/`async` getters: the reader marks a property settable only through `set`/`_modify`/`modify`/…
accessors and Swift forbids a setter beside an effectful getter, so none can get `_modify`; the library has no
effectful getter today (`grep 'get throws|get async'`: 0).

The four excepted fields (`CGPoint.x/y`, `CGSize.width/height`, the regeneration's "4 corrected"): the
wrapper module's compiler sees the C field as a `Double` while the wrapper declares `CGFloat` (D-0074 F5,
D-0132 item 7; taken from those records, not re-derived here); an `inout` yield needs the identical type, so `_modify` cannot be written there, and get/set of a plain scalar C
field loses nothing (no observers, no buffer). Right, and confirmed above (`origin.x +=`, `size.width *=`
through the wrappers equal the English).

## Verdict per patch

### `w07.patch`: APPROVE

- Golden `״קיט.swift`: two `_modify` blocks of three lines, exactly the generator's form (`yield &<the
  setter's access>`), after the subscript's `set` (old line 55) and the property's `set` (old line 66).
  Nothing else changes; get and set stay.
- `W07_3_Derivation.expectedLines`: checked against the patched golden: entries before old line 55
  unchanged, 60 → 63 (one insertion before it), 71/79/85/91/99/107 → +6 (two insertions). In the patched
  golden line 63 is `public var ווערט: Value {` (39 + 24), as old 60 was. Arithmetic only.
- `W07_4_Words`: `deletingLines(48...58)` → `48...61`: in the patched golden the subscript's extension is
  lines 48 (`extension Kit::Box {`) to 60 (`}`) plus the blank 61, as 48…57 plus blank 58 were before.
  Same block, same assertion.
- `W07_8_Mutability`: the two helpers that build the EXPECTED text append the `_modify` accessor after
  `set`, `nonmutating _modify` exactly when `set` is `nonmutating set`. Every assertion stays; the expected
  text is stricter (one more accessor that must be present, with the right mutability), not looser. The
  get-only cases (`set: nil`) still expect no setter AND no `_modify`.

### `t0151.patch`: APPROVE

`count("self.height") == 2` → `== 3`. The fixture's `Base.Size.height` comes from the pure generator (no
Clang probes), so it is not type-corrected and gets `_modify` under D-0132 item 6; the count is exact
(`==`), not loosened to `>=`. The other assertions of the test (the plain imports) are untouched. Note: the
test's purpose (the module whose wrappers name the type imports it) is unaffected by the count.

### `w07.8.patch`: APPROVE

What W07.8 guards (header item 4, D-0061 item 2): every forwarding declaration of the real library carries
`@_disfavoredOverload` exactly when its original is disfavored or an English call can reach it. For a
computed property the check reads the forwarded property's name from the first four lines after the
declaration (pattern `<base>.<name>`) and looks `("var", context, name)` up among the disfavored originals.
The 37 new getters have no `<base>.<name>` line, so the unpatched check reports
`37 cannot read the parameters` and, the name being unknown, `2 attribute without reason`
(`״יסוד.swift:1020`, `:1031`, the two `ParseStrategy.iso8601` wrappers, whose originals ARE disfavored).
Reproduced exactly with the extracted mirror at `lpqsktsm`.

The patch adds one alternative pattern, `^let member = (?:try )?(?:await )?viaProtocol\(\.(\w+)\)$`,
tried only when the old one did not match; the old pattern is unchanged, nothing else in the check changes,
the floors are unchanged. It is the smallest change that reads the name: the `let member = …` line is the one
line of the three that names the member, and it lies within the four lines the check reads.

Does the patched check still catch what it caught? Mutations of a scratch copy of the library, mirror alone:

| mutation | patched mirror reports |
|---|---|
| none | all offender counts 0; 76 wrappers of disfavored originals (74 unpatched: the two `ParseStrategy.iso8601` now read) |
| `@_disfavoredOverload` removed from `״יסוד.swift:1020` (`ParseStrategy.iso8601`) | `1 attribute missing … :1020 (original disfavored)` |
| `@_disfavoredOverload` added to `״גיך־ו״י.swift:1245` (`FormStyle.grouped`, not disfavored) | `1 attribute without reason … :1245` |
| getter of 1020 returns `.standard` (another member, not disfavored) | `1 attribute without reason … :1020` |
| getter of 1020 returns `.dateTime` | nothing: `ParseStrategy.dateTime` is itself disfavored in Foundation (interface line 4676), and the check's key is (context, name), not the `Self ==` type: a pre-existing limit of the check, the same for the old `Self.E` form |
| `viaProtocol(.iso8601).foo` | `1 cannot read the parameters` and `1 attribute without reason` (loud) |
| `let member = try await viaProtocol(.iso8601)` | read (as intended; the generator writes these prefixes for effectful getters) |
| helper line deleted, `let member` kept | nothing from the mirror; the library then does not compile, which W07.2/W07.8's own build catch |

Not covered (note, not blocking): static FUNCTIONS in such an extension (`let member = viaProtocol(.e(args))`):
none is generated today; one would fail the check loudly as "cannot read the parameters", never pass
wrongly.

## What was run

1. `git apply --check` then `git apply` of the three patches in the working copy: all apply cleanly
   (`jj diff --stat Tests scripts`: 6 files, +23 −5).
2. `swift build -Xswiftc -warnings-as-errors` (patches applied): `Build complete!`, 0 warnings.
3. ONE whole `swift test` (patches applied): 0 lines with `✘`; last line
   `✔ Test run with 1319 tests in 189 suites passed after 724.259 seconds.` The six suites the patches
   touch or fix (`W07_1_Generate`, `W07_3_Derivation`, `W07_4_Senses`, `W07_4_Words`, `W07_8_Mutability`,
   `T0151_1_TypeImports`) all pass.
4. The W07.8 "mirror" part (step 4 of the check, the Python heredoc extracted byte for byte from the
   locked script at `lpqsktsm` and from the patched one) run alone against a copy of
   `Sources/ביבליאָטעק` (scratch), unpatched and patched, then against deliberately wrong copies
   (results under "w07.8.patch" above).
5. `NO_COLOR=1 GIKH_MODE_A_DIR=<main>/.mode-a scripts/check.sh --only W07` (patches applied): **PASS** W07.1,
   W07.2, W07.3, W07.4, W07.5, W07.6, W07.7, W07.8, W07.9, W07.10, W07.11. W07.8's mirror: 797 declarations,
   247 computed properties, 76 wrappers of disfavored originals, every offender count 0. The runner's own
   `FAIL LOCK`, `LOCK-PINNED`, `LOCK-AFTER` lines fail with 12 problems, exactly the six patched files twice
   ("changed without a manifest update", "uncommitted change to a locked path"), because the patches are not in
   the manifest: expected, not counted. (The implementer's "62 pre-existing problems" do not appear in this
   workspace's lock log; only these 12.)
6. App build checks, same environment, one at a time: **PASS W09a.7, W09b.7, W09c.7, W09d.7, W09e.7**
   (each with the same three expected LOCK lines).
7. `jj restore Tests scripts`; `jj diff --stat Tests scripts`: empty.
8. Behaviour programs (above): the form replica (`swiftc -Onone` and `-O`), a scratch package depending on the
   workspace by path (`rev`, real wrappers, run), three probe targets compiled to SIL (English, Yiddish, old
   form), the exclusivity probe, the old-form default-count probe.
9. `.build/debug/gikh bridge --generate` in the workspace (exit 0; "type probes: … 4 corrected: CGPoint x, y;
   CGSize height, width"; "871 wrapped, 25 unwrapped"): `jj diff --stat bibliotek Sources` **empty**:
   the committed library is reproducible.
10. Mode C: the tool built from `attempt-003` (`mnxzlqnq`; a scratch copy of the tree with the nine changed
    source files taken from it, `swift build --product gikh`) and the workspace's tool, `gikh to-hybrid
    Examples/<app>/Sources` from the same directory: **byte-identical for all five apps** (cli 14, swiftui 16,
    charts 16, swiftdata 20, viewer 18 output files; a first run from the copy's own directory differed only in
    the absolute `#sourceLocation`/`.gikhmap` paths). `gikh to-english Examples/<app>/Sources`: exit 0,
    "0 ambiguous places", `diff -r` with the main checkout's `.mode-a/<app>/Sources` empty for all five.
11. Parity re-run (`GIKH_EVIDENCE_OUT` in scratch): **W09d.11 1 line** (`BookEditorView:20`), **W09b.11 3 lines**
    (`Styling:101, 102, 104`); both outputs identical to the report's `0158-parity/after/…` (apart from the
    timing line), and every remaining line is present in the report's BEFORE output (8 and 10 lines). No new
    differing line. (The checks themselves still FAIL, on the pre-existing lines, as before.)

No command was refused by the permission system; no unexplained failure (nothing under `evidence/spurious/`).
Nothing under `Tests/`, `scripts/`, `Spikes/`, `bibliotek/`, `Sources/` is changed by this review.

## Verdict

Fit to merge, and to relock with the three patches as proposed (manifest updated in the same change).

BLOCKS: nothing.

Can follow (one task or notes):
- N1: concrete-context `ShapeStyle` statics (`HierarchicalShapeStyle.secondary`, `Material.bar`, …) now resolve
  to the protocol's static, the English to the concrete type's; wrap the concrete statics too, and record the
  trade-off.
- N2: W07.8's function branch for a future `viaProtocol` static function.
- N3: W07.8's disfavored key ignores the `Self ==` type (pre-existing).
- N4: `mutating get` + `nonmutating set` would give a non-compiling `_modify` (loud; none exists).
- `TextStatistics:72` (cli) stays for task 0160's tolerance, as D-0132 item 10 says.

VERDICT: APPROVE
