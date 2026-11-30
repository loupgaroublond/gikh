# Task 0106: tests before the fix (tests-0106)

Author: tests-0106 (claude-opus-5-5), 2026-11-30. Workspace `.worktrees/t0106`. Scratch:
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/tests-0106/` (prototype in `proto/`, survey in `survey/`, prepared lock
change in `lockchange/`). I ran no jj or git command that writes, changed no locked file and no file under `docs/`,
`Sources/` or `lexicon/`, launched no GUI app and spawned no helper agent. Only the new files listed at the end were
added.

## Summary

| Point | Pinned by | Fails today because | Prototype |
|---|---|---|---|
| F5 | check **W07.10** steps 1 and 2 (no unit test can pin it: see F5) | the three wrappers are `Swift.Double`; the sweep finds exactly those 3 mismatches | steps 1, 2 pass on a library with the three types corrected |
| F6 | `W07_10_FormArguments` (live) + W07.10 step 3 | 18 of 18 wrong bodies pass the form check | all pass; the real library (13 files) still passes `--forms` |
| F7 | held `W07_10_LatinLetters` (new API) + W07.10 step 4 | `--lexicon-check` exits 0 on `איקס־middle` | all pass |
| F9 | `W07_10_ConstantRange` (live) | the name rule leaves `init(_:row:)` (Range<Int>, no attribute) unwrapped | all pass |
| F10 | documentation: paragraph below | — | — |
| H2 | `W07_10_Autoclosure` (live) | 3 autoclosure-last wrappers carry `@_disfavoredOverload` | all pass; **needs a lock change of W07.8.sh** (prepared) |

Full suite at this head with the new files (W08 skipped): 577 tests, the 570 existing pass, **5 of the 7 new live
test functions fail**, each for its point's reason (below). On the prototype (F6, F7, F9, H2 implemented in scratch,
held test activated): **580 tests, all pass**.

Status: VERDICT line at the end.

## F6 — `--forms` checks the forwarding call's arguments

**Rule pinned** (the generator's own argument form, `BibliotekGenerating.arguments`, BG §7.3): the call of a
forwarding function, initializer, subscript accessor (get and set) or enum-case function passes exactly one argument
per parameter of the wrapper, in order, and the i-th value is the i-th parameter's internal name written as the
generator writes it: `&name` exactly for `inout`, `repeat each name` exactly for a pack expansion, `name()` exactly for
an `@autoclosure`, else bare `name` (backticks kept). A property's accessors pass no argument. Labels are not checked
(English; the compiler checks them). Violation kind `not-forwarding`, on the declaration's line.

`Tests/GikhCoreTests/W07_10_FormArguments.swift`:

| Test | Asserts | Today |
|---|---|---|
| `aForwardingCallThatDoesNotPassItsOwnParametersIsRefused` (18 cases) | one `notForwarding` violation on line 2: the reviewer's three bodies; swapped, omitted, added, repeated arguments; an argument to a parameterless function; a member of a parameter; a non-autoclosure closure called; an autoclosure not called; an initializer, subscript getter, subscript setter, enum-case function, top-level function, D-0058 class-static function and property getter each passing something else | **18 fail** (0 violations) |
| `theGeneratorsOwnArgumentFormsAreAccepted` (15 cases) | no violation for every form the generator writes (`&`, `()`, `repeat each`, `p0`, backticks, `try await`, init, subscript get/set, autoclosure subscript, enum case, top level, class static, property) | pass (guard) |
| `theExpectedWrapperFilesStayFree` | both locked expected wrapper files have no violation | pass (guard) |

Failing output (scratch run at this head, `swift test --skip-build --filter W07_10_`):
```
✘ Test aForwardingCallThatDoesNotPassItsOwnParametersIsRefused(_:) recorded an issue with 1 argument c → an argument that is an expression over self (reviewer) at W07_10_FormArguments.swift:77:9: Expectation failed: violations.count == 1
✘ Test aForwardingCallThatDoesNotPassItsOwnParametersIsRefused(_:) with 18 test cases failed after 0.055 seconds with 18 issues.
✔ Test theGeneratorsOwnArgumentFormsAreAccepted(_:) with 15 test cases passed after 0.054 seconds.
✔ Test theExpectedWrapperFilesStayFree() passed after 0.062 seconds.
```
Prototype: `BibliotekForms` gains `Forward.values` (each argument's `expression.trimmedDescription`) and an
`expected(_:isSubscript:)` list built from the parameter clause; every get/set/function/init body must have
`values == expected` (`nil` for properties). With it: all 33 cases pass, and `gikh bridge --forms` on the real library
prints `13 files: only imports, type aliases and forwarding members` (exit 0). W07.10 step 3 runs the CLI on the
reviewer's three bodies.

## F7 — a generated name with a Latin letter is refused

**Recommendation: in `gikh bridge --lexicon-check`** (check W07.4's tool), not (only) in generation. It reads
dictionaries 2 and 5 exactly as they ship (`bibliotek/manifest.yaml`, which W07.3 ties to the sources, and
`bibliotek/macros-and-selectors.yaml`, which no generator writes), so it catches a Latin letter from any origin: a
lexicon word, a generator defect, a hand edit (the reviewer's case), or dictionary 5. A refusal only in the generator
would miss the last two. `LexiconCheck.yiddishWords(of:)` cannot simply count Latin runs as missing words: the locked
W02_8 test requires `ורל־Foo` to have the single word `ורל`, so the refusal is a separate function.

**Assumed API** (held test; `Sources/GikhCore/LexiconCheck.swift`):
```swift
extension LexiconCheck {
    /// Every entry whose `yiddish` signature contains a Latin letter, in input order, each entry once. The base
    /// name and every argument label are read. The base name `subscript` of an entry whose English base name is
    /// also `subscript` is not read (Swift's keyword; today the only Latin in the manifest). A Latin letter is a
    /// scalar in U+0041–005A, U+0061–007A, U+00AA, U+00BA, U+00C0–024F except U+00D7/U+00F7, U+0250–02AF,
    /// U+1D00–1DBF, U+1E00–1EFF, U+2C60–2C7F, U+A720–A7FF, U+AB30–AB6F, U+FB00–FB06, U+FF21–FF3A, U+FF41–FF5A.
    public static func namesWithLatinLetters(in entries: [DictionaryEntry]) -> [DictionaryEntry]
}
```
and `gikh bridge --lexicon-check` exits 1 when it returns anything, printing a line per entry that contains the
entry's Yiddish signature (the prototype prints `latin: <namespace> <english> -> <yiddish>` and appends `; N with Latin
letters` to the summary line; W07.4.sh's pattern still matches).

`Tests/Fixtures/W07/t0106/held/W07_10_LatinLetters.swift.txt` (activation:
`cp Tests/Fixtures/W07/t0106/held/W07_10_LatinLetters.swift.txt Tests/GikhCoreTests/W07_10_LatinLetters.swift`):
17 cases (10 refused: `מיטל־middle`, one ASCII letter, a letter inside a word, a Latin label, `é`, fullwidth `ｍ`, the
ligature `ﬁ`, `subscript` as the base name of a non-subscript, a Latin label of a subscript, a type name; 7 accepted:
maqaf and ״, acronym ״ with digit and `_`, an initializer, `_` labels, `subscript(_:געוויינטלעך:)`, pointed letters, `×`),
order and once-only across dictionaries 2 and 5 including a module entry, and `yiddishWords` unchanged. Passes on the
prototype. W07.10 step 4 runs the real command on copies: unchanged → exit 0; manifest `איקס` → `איקס־middle` → exit 1
naming it; dictionary 5 `״מאָדעל` → `״מאָדעלX` → exit 1 naming it. At this head step 4 fails:
```
573 distinct Yiddish words checked in 808 entries of dictionaries 2 and 5; 0 missing
FAIL: F7: a manifest name with a Latin suffix passes gikh bridge --lexicon-check (exit 0) or is not named
```

## F9 — constant-range overloads by the SDK's attribute

**Rule pinned:** a declaration (initializer or function) carrying `@_semantics("swiftui.requires_constant_range")` is
unwrapped as `unsupported-feature`; nothing else makes it so: not the group name SwiftUI with a first parameter
`Range<Int>` (today's `InterfaceReading.swift` rule in `readInitializer`), not another `@_semantics`. Measured in the
27.2 SDK: every declaration with the attribute has a first parameter `Range<Int>`, but three public SwiftUI
initializers over `Range<Int>` have no attribute (SwiftUI interface lines 23192 and 23205, the slider-tick `ForEach`;
28689, the table-row `ForEach`, disfavored): the name rule leaves them unwrapped wrongly (none is selected today).

Fixture `Tests/Fixtures/W07/t0106/range/` (real swiftc 6.4.2 interface of `Kit.swift`, every case commented; the
group is named SwiftUI). `Tests/GikhCoreTests/W07_10_ConstantRange.swift`:

| Test | Asserts | Today |
|---|---|---|
| `theSDKsAttributeAloneMakesAnOverloadUnsupported` (6 cases) | attribute + Range first → unwrapped; Range first, no attribute → wrapped `(_:שורה:)`; attribute, no Range → unwrapped; other `_semantics` → wrapped; attribute on a function → unwrapped; function over Range, no attribute → wrapped | **1 fails** (`init(_:row:)`: no entry, unwrapped instead) |
| `theUnattributedRangeInitializerIsWrittenAsAForwardingWrapper` | one wrapper `init(_ data: Swift::Range<Swift::Int>, שורה row: …)` forwarding `self.init(data, row: row)`; no wrapper of an attributed overload | **fails** (`blocks.count == 1`) |

Prototype: the `Range<Int>` block in `readInitializer` removed; the attribute test in `base()` narrowed from
`contains("requires_constant")` to the exact `"swiftui.requires_constant_range"`. Both tests pass; the real
`--generate --check` (below) shows no change from F9.

## H2 — an `@autoclosure` last parameter is not a trailing closure

**Rule pinned:** in "can be called without writing a Yiddish label" (D-0061 item 2(b)), the last parameter counts as a
trailing closure only when its type is a function type that is not `@autoclosure` (a call cannot pass a closure to an
autoclosure: `Table(1) { 0 }` gives "add () to forward '@autoclosure' parameter", checked with swiftc 6.4.2 on the
fixture module). An autoclosure with a default value is still reachable through the default.

Fixture `Tests/Fixtures/W07/t0106/autoclosure/` (real interface). `Tests/GikhCoreTests/W07_10_Autoclosure.swift`:

| Test | Asserts | Today |
|---|---|---|
| `anAutoclosureIsNotATrailingClosure` (6 cases) | without the attribute: autoclosure-last subscript (the `Dictionary.subscript(_:default:)` shape), autoclosure-only init, escaping autoclosure last after `_`; with: autoclosure with a default, ordinary closure last on a subscript and on an init | **3 fail** (`total == 0`) |
| `theRunWritesExactlyTheSixWrappers` | 6 wrappers, 3 with the attribute | **fails** (6 with) |

Prototype: `&& !p.isAutoclosure` in `finish()`'s reachability. Both pass.

**Lock change needed (H2).** Check W07.8 step 4 has its own reader of the same rule (`reachable_params` in
`scripts/checks/W07.8.sh`), and its `is_function` strips `@autoclosure`, so it requires the attribute on
`Dictionary.subscript(_:געוויינטלעך:)`. After the fix the generator drops it there and W07.8 would fail with
"attribute missing … (reachable without a Yiddish label)". The one-condition change is prepared, not applied:
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/tests-0106/lockchange/W07.8.sh` (diff `W07.8.sh.diff` there: the last
parameter counts only when `"@autoclosure"` is not in its type; docstring updated). I am not W07.8.sh's author
(tests-w07 is); per the handover it needs the author or a reviewed lock change. The script's header (step 4's
description, "the last parameter and a function") could say "a function, not an autoclosure" too; I left the header
alone to keep the diff to the rule.

## F5 — `CGFloat` is not flattened to `Double`

**What happens.** `swift-synthesize-interface` prints a C `CGFloat` (the typedef in `CFCGTypes.h`) as `Swift.Double`
in the Clang syntheses of **CoreFoundation** and **Foundation**, while Swift imports it as `CoreFoundation.CGFloat`.
In the syntheses of CoreGraphics and AppKit it prints `CoreFoundation.CGFloat` correctly. No flag changes this
(`-language-mode 6`, `-swift-version 5`, `-I <sdk>/usr/lib/swift`, without `-print-fully-qualified-types`: all print
`Double`). Within the same syntheses, `Swift.Double` is also the honest type of real C doubles (Foundation: 29 of 44
probed members with `Double` really are `Double`; CoreFoundation: 2 of 16), so **the interface text alone cannot tell
the two apart**: no rule over the text can fix this, and so no unit test over fixture text can pin it. The general
rule, by measurement: *the typedef is `CGFloat`, and only `CGFloat`; the modules are CoreFoundation and Foundation.*
Every other declaration probed agrees with the compiler.

**Survey** (`survey/`; every probe type-checked with swiftc 6.4.2 against the 27.2 SDK; a probe compiles only if the
synthesized type equals the compiler's: metatypes for properties, function types for functions and initializers):

| Synthesis | Probed | Differ (all `CGFloat` printed as `Double`) |
|---|---|---|
| clang:CoreFoundation | 273 struct fields and top-level vars; 12 functions/inits with `Double`; 16 instance members with `Double` | `CGPoint.x/y`, `CGSize.width/height`, `CGVector.dx/dy`, `CGAffineTransform.a/b/c/d/tx/ty`, `CGAffineTransformComponents.horizontalShear/rotation`; `CGAffineTransform.init(a:b:c:d:tx:ty:)`, `CGAffineTransformComponents.init(…)` (and the memberwise `init(x:y:)`, `init(width:height:)`, `init(dx:dy:)`, printed `Double` while the overlay also declares real `Double` overloads) |
| clang:Foundation | 1011 struct fields and top-level vars; 24 functions/inits; 44 instance members | `NSEdgeInsets.top/left/bottom/right`, `NSAffineTransformStruct.m11/m12/m21/m22/tX/tY`, `NSAffineTransform.translateX(by:yBy:)`, `rotate(byDegrees:)`, `rotate(byRadians:)`, `scale(by:)`, `scaleX(by:yBy:)`; `NSEdgeInsets.init`, `NSAffineTransformStruct.init`; `NSMakePoint`, `NSMakeSize`, `NSMakeRect`, `NSMaxX`, `NSMaxY`, `NSMidX`, `NSMidY`, `NSMinX`, `NSMinY`, `NSWidth`, `NSHeight`, `NSEdgeInsetsMake`, `NSInsetRect`, `NSOffsetRect`, `NSDivideRect` |
| clang:CoreGraphics | 184 fields/vars, 1 function, 0 members with `Double` | none |
| clang:AppKit | 233 fields/vars, 2 functions, 41 members | none |
| clang:ObjectiveC, Symbols, UniformTypeIdentifiers | 31 + 85 + 0 fields/vars, members | none |

(The few other compiler errors in the field probes were my probe's own artefacts: C arrays the synthesizer abbreviates
in a comment, `mutating get` accessors, an IUO; none is a type difference.)

**Wrapped symbols whose wrapper type differs from the original's** (the library at this head, 284 wrappers probed by
name, 242 cleanly, 39 not formable, others generic/constrained/mutating): exactly **`CGPoint.x`, `CGSize.width`,
`CGSize.height`** (`״יסוד.swift`, `Swift.Double` for `CGFloat`). The two initializers `CGPoint(איקס:איגרעק:)` and
`CGSize(ברײט:הײך:)` take `Double` and forward to the overlay's real `Double` overloads, so they keep their original's
type (as the reviewer said).

**How the fix can know** (for the implementer; a choice no decision settles): since the text cannot say, the type must
come from the compiler. My recommendation: `gikh bridge` (not GikhCore, which stays free of subprocesses) type-checks
one probe per wrapped declaration of a Clang synthesis whose type text contains `Swift.Double` (as W07.10 step 2 does,
a second or so) and passes the corrections to the generator as an input (for example a map from declaration to
corrected type text), recorded in the manifest so that `--generate --check` stays reproducible. The alternative, a
hand-kept table of `CGFloat` declarations in `bibliotek/config.yaml`, is simpler but drifts with the SDK. Whatever the
mechanism, check W07.10 pins the outcome on the real SDK:

- **Step 1** (named): `let _: CoreFoundation.CGFloat.Type = type(of: p.<Yiddish>)` for the three, through the built
  library, names read from the manifest, with the English control.
- **Step 2** (general): every wrapper probe-able by name (properties; non-generic, non-mutating functions and
  initializers without `where`), its declared type against the original's, SDK only; a probe the compiler cannot form
  is counted as not probed, any other error fails; at least 200 clean probes (242 today).

At this head:
```
FAIL: F5: a wrapper of CGPoint.x, CGSize.width or CGSize.height does not have type CGFloat
mismatch: ״יסוד.swift: public var איקס: Swift.Double { :: cannot convert value of type 'CGFloat.Type' to specified type 'Double.Type'
mismatch: ״יסוד.swift: public var הײך: Swift.Double { :: cannot convert value of type 'CGFloat.Type' to specified type 'Double.Type'
mismatch: ״יסוד.swift: public var ברײט: Swift.Double { :: cannot convert value of type 'CGFloat.Type' to specified type 'Double.Type'
F5 sweep: 284 probes, 242 type-check cleanly, 39 could not be formed, 3 mismatches
```
Prototype check of the check: in the scratch prototype (F6, F7, F9, H2 implemented) I changed the three property
types in `״יסוד.swift` to `CoreFoundation.CGFloat` by hand (standing in for a generator fix) and ran W07.10 there:
exit 0, `F5: CGPoint.x, CGSize.width and CGSize.height have type CGFloat through ביבליאָטעק, as in English`,
`F5 sweep: 284 probes, 245 type-check cleanly, 39 could not be formed, 0 mismatches`, and steps 3 and 4 pass
(full log `w0710-proto.log` in scratch). (W07.1's `--generate --check` then reports `differs: …/״יסוד.swift`, as it
must for a hand edit; the real fix is in the generator.)

## F10 — the paragraph for `docs/bibliotek-generator.md`

Proposed as a new last paragraph of §14 (`gikh bridge`), or a §3.4 "Host and SDK"; I did not edit `docs/`:

> **Host and SDK.** `gikh bridge` reads one SDK: the one `--sdk <path>` names, or else the selected Xcode's macOS SDK
> (`xcrun --sdk macosx --show-sdk-path`), and records its `Version` from `SDKSettings.json` as the manifest's
> `sdkVersion` (`"27.2"` today, Xcode 27.2). Whatever the host, it reads the `arm64e-apple-macos` interface files that
> `bibliotek/config.yaml` names and synthesizes the Clang modules with `-target arm64-apple-macos<deploymentTarget>`,
> so the generated files are the arm64 view of the SDK on any Mac. On an Intel Mac they are the same bytes, but the
> library is then compiled against the `x86_64-apple-macos` interfaces; in SDK 27.2 those differ from arm64e in one
> declaration (Charts declares `Float16: PrimitivePlottableProtocol` only for arm64), which nothing wraps, and a
> wrapper of such a declaration would fail to build there with the compiler's error on its line. With another SDK the
> generator never succeeds silently: an interface the SDK lacks stops it with the missing file's path, and a different
> version or API makes `gikh bridge --generate --check` print `differs: <path>` for each generated file that would
> change (always `bibliotek/manifest.yaml` and `Sources/GikhCore/Generated/CompiledBibliotek.swift`, which carry `sdkVersion`) and exit 1. To move to a new SDK, run
> `gikh bridge --generate` with it and review the change (`gikh bridge --diff`, §13, lists added and removed symbols).
> Nothing else depends on the host: every order is by Unicode scalars, no locale and no file-system order is read, and
> two runs on one SDK are byte-identical (§17).

Evidence for the failure modes: `gikh bridge --generate --check --sdk /nonexistent` exits 1 with
`Error Domain=NSCocoaErrorDomain Code=260 … NSFilePath=/nonexistent/usr/lib/swift/Swift.swiftmodule/arm64e-apple-macos.swiftinterface`
(the path is named, inside Foundation's error text; a plainer message would be a small improvement). A copy of the
27.2 SDK (symlinks) whose `SDKSettings.json` says `28.0`: exit 1 with exactly
`differs: bibliotek/manifest.yaml` and `differs: Sources/GikhCore/Generated/CompiledBibliotek.swift`
(`f10-othersdk.log` in scratch). The Intel case I could not run (Apple-silicon host); the Charts difference is a
`diff` of the two interface files in the SDK.

## What a wrong implementation could still pass

- **F6:** a check that compares argument *texts* but not their count would fail "a parameter left out"; one that
  ignores the decorations would fail the `()`/no-`()` cases. Still passing: an implementation that also accepts
  arbitrary labels (labels are deliberately not checked; a wrong label would not compile anyway), and one that
  special-cases the test's parameter names (no such names are in the real library, but W07.1 runs `--forms` on it).
- **F7:** the tests pin Latin only. A name in Cyrillic or Greek would pass (my recommendation would be to refuse any
  alphabetic scalar outside the Hebrew block U+0590–05FF; no decision says so, so I did not pin it). An implementation
  that refuses Latin in generation only would pass the held unit test but fail W07.10 step 4 (which runs the CLI).
- **F9:** an implementation keeping a name rule for a group other than SwiftUI would pass (the fixture group is named
  SwiftUI only). The tests do not pin exactly which `_semantics` string counts beyond the SDK's one and one other.
- **H2:** an implementation that treats every `@autoclosure` parameter (not only the last) specially passes; that is
  harmless. One that drops the trailing-closure rule altogether fails the two "with" closure cases.
- **F5:** step 2 cannot form probes for generic members, members of generic types, mutating and `Self`-typed members,
  or wrappers in constrained extensions (402 today); a type change there is not seen. Step 1 names only the three
  known cases. A fix that hard-codes the three (and nothing for, say, a later-selected `NSEdgeInsets.top`) passes
  today; step 2 would catch it as soon as such a member is wrapped.

## Choices no decision settles (for the orchestrator to record)

1. F7's refusal lives in `gikh bridge --lexicon-check` (W07.4's tool), via `LexiconCheck.namesWithLatinLetters(in:)`,
   with the Latin ranges above and the `subscript` exception; the output line format is left to the implementer
   (W07.10 requires only exit 1 and the name printed).
2. F6's rule: arguments must equal the generator's own value forms; labels unchecked; property accessors pass none.
3. F9: the exact attribute string `swiftui.requires_constant_range` is the only marker, in every group.
4. H2: an autoclosure parameter is never a trailing closure; with a default it is reachable through the default.
5. F5: the type of a Clang-synthesized declaration is the compiler's, not the synthesizer's text; the mechanism (my
   recommendation: a type-check probe in `gikh bridge`, corrections recorded in the manifest) is for the implementer
   and the orchestrator.
6. The new check id is W07.10 (as the brief assigned); the new unit suites are named `W07_10_…`, which W07.10.sh does
   not run (it does not run `swift test`); `scripts/check.sh` finds the script by its glob.
7. Lock change for H2 in `scripts/checks/W07.8.sh` (prepared, above).

## Other results on the prototype

- `gikh bridge --generate` on the real SDK with F6, F7, F9, H2: exactly one line of the library changes,
  `״גיך.swift:342`, `Dictionary.subscript(_:געוויינטלעך:)` loses `@_disfavoredOverload` (H2); the manifest and every other
  file are byte-identical (F9 changes nothing selected today).
- Checks W07.3 and W07.4 pass on the prototype (W07.4.sh still reads the summary line); W07.1 passes `--forms` and
  fails only `--generate --check` on the hand-edited `״יסוד.swift` (above).
- `python3 -I scripts/testlock.py verify` at this head: 34 problems, all about the 17 new unlocked files (none about a
  locked file).
- Disk: my first build failed with "out of space" (254 MiB free on the data volume); I reported it to the
  orchestrator and reran after space was freed. Not a source problem, so no `evidence/spurious/` log.

## Files added (all new)

- `Tests/GikhCoreTests/W07_10_FormArguments.swift`
- `Tests/GikhCoreTests/W07_10_ConstantRange.swift`
- `Tests/GikhCoreTests/W07_10_Autoclosure.swift`
- `Tests/GikhCoreTests/W07T0106Support.swift`
- `Tests/Fixtures/W07/t0106/range/{Kit.swift,Kit.swiftinterface,config.yaml,selection.yaml}`
- `Tests/Fixtures/W07/t0106/autoclosure/{Kit.swift,Kit.swiftinterface,config.yaml,selection.yaml}`
- `Tests/Fixtures/W07/t0106/lexicon/{canonical.yaml,suggested.yaml,candidates.yaml}`
- `Tests/Fixtures/W07/t0106/held/W07_10_LatinLetters.swift.txt`
- `scripts/checks/W07.10.sh`
- `evidence/W07/0106-tests-before-lock.sha256`, this report

Commands used: `swift build --build-tests -Xswiftc -warnings-as-errors`; `swift test --skip-build --filter 'W07_10_'`;
`swift test --skip-build --skip '\.W08_'`; `NO_COLOR=1 GIKH_ROOT=$PWD bash scripts/checks/W07.10.sh`;
`python3 -I scripts/testlock.py verify`.

VERDICT: DONE
