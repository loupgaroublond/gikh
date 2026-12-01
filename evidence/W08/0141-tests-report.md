# Task 0141: tests before the fix (tests-0141)

Workspace `.worktrees/t0141-tests` at head 58ecc71b. Nothing under `Sources/`, no existing file
under `Tests/`, `scripts/`, `Spikes/` and no lexicon file was changed. No jj or git write. No
command was refused.

## 1. New files

| File | What |
|---|---|
| `Tests/GikhCoreTests/T0141_OwnNameSyntactic.swift` | suite `T0141_OwnNameSyntactic`, 14 tests; helper `enum T0141`; uses the locked `T0130.syntacticRows` |
| `Tests/Fixtures/T0141/Review/a.swift` | the reviewer's reproduction (F1), byte for byte |
| `Tests/Fixtures/T0141/Review/expected-rows.txt` | its 12 rows, `namespace signature kind` |
| `Tests/Fixtures/T0141/TwoFiles/Model.swift`, `Views.swift` | declarations in one file, uses in another |
| `scripts/test-counts/T0141` | `14` (941 + 14 = 955) |
| `evidence/W08/0141-tests-before-lock.sha256` | hashes of the six files above |
| `evidence/W08/0141-tests-at-head.log` | result per test at the head |
| `evidence/W08/0141-prototype.diff` | the throwaway prototype (never in the workspace's `Sources/`) |

No held `.swift.txt`: the tests need no API that does not exist. Run:
`swift test --filter '\.T0141_'`.

## 2. The tests and their state at the head

At the head: 10 fail, 4 pass (`✘ Test run with 14 tests in 1 suite failed … with 42 issues`).
All ten fail for one reason: `isFrameworkMember` (`SyntacticScanner.swift:288-290`) asks
`declared.contains(name)`, and `declared` holds every name of the project.

| Test | Pins | Head |
|---|---|---|
| `theReviewersReproductionGivesItsTwelveSymbols` | the scan of `Review/a.swift` is exactly the 12 rows of `expected-rows.txt` (7 types; `?.Calendar current`, `?.Date now`, `?.Double pi`, `?.Font title`, `?.UserDefaults standard`) | fails: 8 rows |
| `aStoredPropertyHidesNothing` | `var`, `let`, `lazy var`, a class's property against `Font.title`, `UserDefaults.standard`, `URLSession.shared`, `FileManager.default` | fails |
| `aComputedInstancePropertyHidesNothing` | a computed instance property of an own type, and one in `extension Calendar` itself, against `Date.now`, `Calendar.current` | fails |
| `anInstanceMethodOrAFreeFunctionHidesNothing` | an instance method and a free function against `T.p` and against the call `T.f(…)` (`Int.random(in:)`) | fails |
| `aGlobalOrALocalHidesNothing` | global `let`, global computed `var`, local `let`, `for` variable, `if let`, `case let` | fails |
| `aParameterHidesNothing` | function parameter (first and second name), initializer parameter, enum case parameter, closure parameter (typed and bare) | fails |
| `anOwnTypeHidesNoMemberOfAFrameworkType` | own `struct`, `typealias`, generic parameter against `Calendar.Component.day`, `Font.Weight.bold`, `Image.Scale.large` (rows `?.Calendar Component var` and so on, as before task 0130) | fails |
| `anEnumCaseHidesNothing` | cases, one with a payload label, against `Font.title`, `Date.now`, `Int.random(in:)` | fails |
| `aStaticMemberOfAnOwnTypeHidesNoMemberOfAFrameworkType` | type A / type B: `static`/`class` members of an own struct, enum, class, actor, in the declaration and in an extension of it, hide no framework member; the own uses (`Theme.title`) give no row | fails |
| `declarationsInAnotherFileHideNothing` | the same across files; the fixture's own `extension Font { static var recipe }` stays out | fails |
| `anOwnStaticMemberOfAnExtensionOfTheFrameworkTypeIsStillLeftOut` | cross-check against "nothing is own": `static let`, `static var`, `static func`, `class var`, `class func` in an extension of the framework type stay out, also when the same names are a stored property, a parameter and a local elsewhere | passes (control) |
| `ownNamesAreStillLeftOutEverywhereElse` | §3.4's "names declared anywhere" is unchanged for `x.p`, `x.f()`, `f()`, an own type and its members | passes (control) |
| `aMemberTypeInATypePositionIsReportedBesideAnOwnTypeOfThatName` | `Calendar.Component` in a type position is reported beside an own `Component` | passes (control) |
| `ownInitializersOfOtherTypesAndOwnNamesHideNoFrameworkInitializer` | an initializer of an own type (declaration or extension), a function, a property named like the labels hide no `?.Array init(repeating:count:)`, `?.Set init(minimumCapacity:)`; sugar and `.init` forms included | passes (control) |

Not duplicated from the locked `T0130_3`: own static members of `extension Array`/`Double`, the
protocol-extension case (`extension Collection { static var kind }`, `Array<Int>.kind`), own
initializers by type and labels.

**Initializers (measured):** no such looseness. `ownInitializers` is keyed by extended type and
labels; names never enter it. Two edges remain, both from what syntax cannot know, neither
pinned: `extension Array where Element == Int { init(minimumCapacity:) }` hides
`Array<String>(minimumCapacity:)`; `extension Collection { init(single:) }` does not hide
`Array<Int>(single:)` (already listed as not covered in docs/tooling.md §3.4).

## 3. Validation against the prototype

Scratch copy of the workspace (deleted), `evidence/W08/0141-prototype.diff` applied:
`swift build --build-tests -Xswiftc -warnings-as-errors` → `Build complete!`; `swift test` →

```
✔ Suite T0121_3_AuditEndToEnd passed after 17.931 seconds.
✔ Test run with 955 tests in 133 suites passed after 17.932 seconds.
```

955 = the 941 locked + 14. `gikh scan` of the reproduction with the prototype:
`gikh scan: rev: 12 symbols, 12 covered, 0 untranslated (resolution: syntactic)`.

The prototype's rule: `T.member` on a framework type is own when `member` is a `static` or
`class` function or variable declared directly in an extension (found through `#if` too) whose
extended type is not a struct, enum, class or actor the project declares. By name across such
extensions, since the locked protocol test needs it.

`python3 -I scripts/testlock.py verify`: 12 problems, all for my six new files (`file is not
locked` and `uncommitted new file under a locked directory`, one each); no other line.

## 4. Choices no decision settles

1. **Framework type A against framework type B is not pinned.** `extension Color { static let
   title }` still hides `Font.title` (head and prototype; measured). The brief asks that A not
   hide B, but the locked test `anOwnStaticMemberOfAnExtensionOfAProtocolReachedThroughAConformingType`
   requires `extension Collection { static var kind }` to hide `Array<Int>.kind`, and syntax
   cannot tell `Collection` from `Color`. Pinning it would force a list of framework protocol
   names. I pinned A/B where A is certain: a type the project declares. To decide: accept the
   remaining loss (rare: an own static on one framework type named like a framework static on
   another), or give up the protocol case by a lock change, or keep a protocol list.
2. A static member of an own type hides nothing whether it is in the declaration or in an
   extension of that type (follows from the rule; it rules out "any static in any extension").
3. An instance property in an extension of `T` itself does not hide `T.p` (Swift cannot reach
   it through the type). The same for an instance *method* against `T.f(…)` is not pinned
   (`T.f(x)` can be an unapplied method).
4. The own-type test expects the rows of before task 0130 (`?.Calendar Component var` for
   `Calendar.Component.day` beside an own `Component`).
5. Not pinned: a static member in an extension of a protocol the project declares; members
   inside `#if`; `extension` nested names (`extension A.B`).
6. Tests go through `SyntacticResolution` (as T0130_3), not the command line; the "12 symbols"
   summary line is checked by row count only.

## 5. What a wrong implementation could still pass

- One that keeps hiding by name across extensions of different framework types (choice 1); the
  prototype is such an implementation.
- One that counts a static member only when spelled `static` or `class` directly in the
  extension body and misses one inside `#if`, or the reverse.
- One that treats an instance method of an extension of `T` as hiding `T.f(…)`.
- One that hard-codes the names of these tests (`title`, `now`, `current`, `standard`,
  `shared`, `default`, `pi`); the names are spread over ten tests but are a finite list.
- One that breaks the index path or the docs: docs/tooling.md §3.4 ("declares a name `f` or `p`
  anywhere") must be rewritten by the implementer; no test reads it.

## 6. Disk

One build tree, in scratch (`tmp/tests-0141/copy`, built once at the head and once more
incrementally with the prototype), deleted with the measurement directories; a stray 8 KB
`.build` in the workspace deleted. Afterwards: `du -sh` workspace 24M, scratch 468K (two logs).
No spurious failure.

VERDICT: DONE
