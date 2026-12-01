# Task 0134 (and 0135, first point): tests before the fix

Author: tests-0134 (claude-fable-5-2). Workspace `.worktrees/t0134-tests` at 216767e9. Nothing
under `Sources/`, `Plugins/` or any locked file was changed; new files only. No jj or git write.
Specification: `evidence/W09/btoc-review.md` findings 1 to 4; D-0082, D-0096, D-0098.

## 1. Files added

- `Tests/GikhCoreTests/T0134Support.swift` (helpers; W09's dictionaries plus `while`)
- `Tests/GikhCoreTests/T0134_1_Shadowing.swift` (7 tests)
- `Tests/GikhCoreTests/T0134_2_OwnProtocolAcrossFiles.swift` (5)
- `Tests/GikhCoreTests/T0134_3_BuiltinsAcrossFiles.swift` (7)
- `Tests/GikhCoreTests/T0134_4_MemberwiseExtensionInit.swift` (4)
- `Tests/Fixtures/T0134/`: `shadowing.{gikh,expected}`, `implicit-shadowing.{gikh,expected}`,
  `own-protocol/` (5 files), `builtins/` (9), `memberwise/` (7)
- held: `Tests/Fixtures/T0134/held/T0134_5_FactsFormat.swift.txt` (9 tests),
  `held/meaning.sh` with `held/e2e/<case>/` (5 English programs, 14 files)
- `scripts/test-counts/T0134` (23, the active tests)
- `evidence/W09/0134-tests-before-lock.sha256` (47 files), this report, and
  `evidence/W09/0134-prototype.diff` (the throwaway prototype the goldens were checked against;
  not a proposal for the implementation, see §6)

Active: 23 tests in 4 suites. Held: 9 tests in 1 suite, and one script.

## 2. Evidence

All builds and runs were in one scratch copy of the workspace (no build in the workspace);
its test files were identical to the workspace's (`diff -rq`), its `Sources/` first the head's,
then the head's plus the prototype.

- Head, `swift build --build-tests -Xswiftc -warnings-as-errors`: `Build complete!`
- Head, `swift test --skip-build`: `Test run with 882 tests in 124 suites failed … with 46 issues`:
  the 859 locked tests pass, 9 of the new pass, 14 fail (§3). No other failure.
- Prototype, held suite moved in, `swift test`: `Test run with 891 tests in 125 suites passed`
  (859 + 23 + 9). So the goldens are consistent with every locked test, the locked facts
  fixtures included.
- `held/meaning.sh` at the head (`GIKH_BIN=<head gikh>`), exit 1:
  ```
  FAIL extension-init: gikh compile of the Yiddish source failed
  FAIL own-properties: gikh compile of the Yiddish source failed
  FAIL own-protocol: English prints '2 2 ', through Yiddish '1 1 '
  FAIL own-subscript: English prints 'own ', through Yiddish 'n '
  FAIL shadowing: English prints '500 500 500 0 ', through Yiddish '-1 -1 1 0 '
  ```
  (An earlier run, with the warning checked first, showed for `shadowing`:
  `warning: immutable value 'טעות' was never used`, the P8 part of finding 1.)
  With the prototype: `5 programs mean the same through the Yiddish source`, exit 0.
- `python3 -I scripts/testlock.py verify` in the workspace: 94 problems, every one a new
  `T0134` file not yet locked (expected before the lock; no locked file differs).
- `scripts/check.sh` was not run. W00.7 will count 882 once the fix makes them pass.

## 3. The active tests: what each pins, and its state at the head

"Fails" always means: the Mode C text or the fallback entries differ exactly where the review says.

**T0134_1_Shadowing** (facts: the file's own, through the facts file)
| test | pins | head |
|---|---|---|
| aBindingShadowsTheLaterConditionsAndAWhereClause | `shadowing.expected`: `guard`/`if`/`while`/mixed lists (later conditions shadowed; an earlier condition, the binding's own initializer, a guard's `else`, an `if`'s `else` are the property), `case … where` and `catch … where` with and without a binding, `for … where`, the sequence of a `for` | fails, 7 lines (5, 9, 13, 16, 20, 25, 39) |
| everyUnshadowedUseHasOneFallbackEntryAndNoOther | the 18 fallback entries by line; nothing inserted | fails |
| theShadowingFixtureIsSoundAndRoundTrips | map invariants, C→B byte-exact | passes |
| theReviewsTwoFunctions | the review's `pick` and `match` | fails |
| anImplicitNameShadowedInItsConditionListGetsNoBinding | `implicit-shadowing.expected`: no `catch let` / `set(…)` when the implicit name is shadowed in a later condition or a `where`; a binding when the reference is outside that scope (other binding's condition, guard `else`, `if` `else`, `where` of an item without the binding) | fails, 5 lines (3, 6, 9, 15, 38) |
| onlyTheReferencedImplicitNamesAreInserted | the inserted tokens by line (18, 21, 24, 27, 42) | fails |
| theImplicitFixtureIsSoundAndRoundTrips | invariants, round trip | passes |

**T0134_2_OwnProtocolAcrossFiles**
| test | pins | head |
|---|---|---|
| aProtocolDeclaredInAnotherFileIsTheProgramsOwn | `main.expected`: a function with a label, a `static let`, an extension's conformance stay Yiddish; `Identifiable` in the same file is still rewritten | fails |
| theFileThatDeclaresTheProtocolsIsLeftAlone | `model.expected` | passes |
| theSameNamesFromTheFrameworkAreStillRewritten | the same file as a target of its own: `main.framework.expected` | passes (today's output) |
| theBaseNameRuleOfTheFallbackTableStandsBackToo | the `ModeCWriter.swift:324` path, with hand-built facts, both directions | fails (first half) |
| thePrepassRecordsNothingForAnOwnProtocol | `scan` | passes |

**T0134_3_BuiltinsAcrossFiles** (file `builtins/use.gikh` in different targets)
| test | pins | head |
|---|---|---|
| aTargetWithoutOwnDeclarationsIsConvertedAsToday | `use.expected`, 6 entries, round trip | passes |
| parametersAndLocalsOfAnotherFileDoNotCount | parameters, locals, a closure parameter named like the words | passes |
| ownPropertiesInAnotherFileKeepTheirNames | `element`, `offset`, the key path | fails |
| eachTupleLabelIsDecidedForItself | only `element` declared: `offset` still English | fails |
| anOwnTypeNamedLikeAnAttributeInAnotherFileKeepsTheAttribute | `@escaping` | fails |
| anOwnKeyPathSubscriptInAnotherFileKeepsTheLabel | own `subscript(keyPath:)` in another file | fails |
| aTargetThatDeclaresAllOfItKeepsEveryName | `use.own.expected`, no rewrite, round trip | fails |

**T0134_4_MemberwiseExtensionInit** (task 0135)
| test | pins | head |
|---|---|---|
| aCallToAnExtensionInitInTheSameFileKeepsItsLabel | `extension.expected`: `(איידי:)` and `(_:איידי:)` kept; the memberwise calls inside the extension's initializers and of another type rewritten | fails |
| aCallToAnExtensionInitInAnotherFileKeepsItsLabel | `use.expected`, also `T.init(…)` | fails |
| theDeclarationsAreRenamedAsBefore | `model.expected` | passes |
| withoutTheExtensionEveryLabelIsRewrittenAsToday | `use.without-extension.expected` | passes |

## 4. The held tests and the API they assume (a proposal, not decided)

The active suites reach finding 3's subscript and finding 4 only through
`TargetFacts.parse(TargetFacts.scan(…).text)` and `ModeCDictionaries.targetFacts`, so they hold
whatever the facts carry. `T0134_5_FactsFormat.swift.txt` pins one way of carrying it (the file's
header has the full text):

```
own-subscript⟶<label>                 after the own-case lines
extension-init⟶<type>⟶<signature>     after the own-subscript lines
```
```swift
public var ownSubscriptLabels: [String]            // first-parameter labels, unique, sorted
public struct ExtensionInitializer { public var type: String; public var signature: String; init(type:signature:) }
public var extensionInitializers: [ExtensionInitializer]   // sorted by type, then signature
// init gains: ownSubscriptLabels: [String] = [], extensionInitializers: [ExtensionInitializer] = []
```
`gikh-target-facts 1` stays: a target without a labelled subscript and without such an `init`
writes today's bytes, so **no locked facts fixture changes** (`Tests/Fixtures/W09/held/target/facts.txt`
and the T0120 fixtures were checked with the prototype: all locked tests pass).

Why not the two alternatives: an `own-member⟶subscript` line is refused by the locked
`T0120_TargetDeclarations.malformedDeclarationLinesAreRefused`; the review's "skip when any file
declares a subscript" needs no line kind but makes `x[keyPath:]` a compile error in every target
with any subscript (held test `onlyTheFirstLabel…` pins the finer rule and would fail under it).
For finding 4, "any own `init` with these labels" (the facts already have `own-member init`)
is refused by the locked `W09_1_TargetFacts` (`״פונקט(id: 3)` beside `״מיט־אנהייב`'s
`init(איידי:)`): the rule has to be per type.

`held/meaning.sh` is a check in the making (5 programs, English against the Yiddish source through
the real `gikh`); the checks lane gives it an id when the fix is merged.

## 5. Choices no decision settles

1. The two line kinds and the API of §4.
2. **An extension `init` whose labels could also be a memberwise call** (`var name = ""`, then
   `Recipe(id: 1)` is the memberwise call and `Recipe(id: 1.5)` the extension's, told apart by
   type only). Recommended and pinned in the held suite: `scan` leaves such an `init` out and the
   call keeps the English label, so it is the memberwise call or a compile error, never silently
   the other initializer. Leaving the label Yiddish there would turn finding 4's compile error
   into a silent change (`Recipe(id: 1)` would call `init(id: Double)`). The active tests avoid
   the overlap.
3. `attribute` consults all declared names, not only types (the review's wording); a function or
   property named like the attribute word in another file also leaves `@…` Yiddish (loud).
4. A subscript whose first parameter is `_` records nothing; only the first label counts (today's
   per-file rule).
5. Fallback entries are pinned by line and English text, not by column (the map invariants and
   the round trip check positions).

## 6. What a wrong implementation could still pass

- Shadowing by **position** instead of scope in cases not in the fixture: a binding inside a
  nested closure or a `switch` expression in a condition; several `case` items in one label
  (Swift requires the same bindings, so not pinned); `if let X` shorthand (review note 6, still a
  compile error); `repeat … while`; `else if` chains beyond one `else`.
- Finding 1 for accessors is pinned for `set` only (`willSet`/`didSet` share the code today).
- Own protocol: only names in `declaredNames`; a protocol declared in a local scope or in another
  target is not covered. The prototype widened `file.declared` too, which also stops the `where`
  rule (§4.10) for an associated type declared in another file; no test here pins or forbids that.
- Tuple labels declared as tuple-type labels in another file (`func f() -> (פאררוקונג: Int, …)`)
  are not in the facts; reading `.פאררוקונג` of such a tuple elsewhere is still written `offset`
  (a compile error). Not in the review; not tested.
- Finding 4: generic calls `T<…>(…)`, `Self(…)`, trailing closures and nested types are not in
  the fixtures.
- **Seen while probing, not tested (no work beyond the findings):** the usual body of such an
  extension initializer, `self.init(id: Int(id), name: "x")`, is not recognised as a memberwise
  call (`ModeCRequirements.swift`, `MemberwiseCalls.typePath`): the label stays Yiddish and the
  file does not compile (`incorrect argument label in call`), at the head and with the prototype.
  A compile error, not silent; it wants a task. The e2e program uses `self = Recipe(…)` instead.
- The e2e programs keep a few English words in Mode B (the lexicon lacks them); they prove
  meaning, not that Mode B is all Yiddish.

## 7. Cleanup

Deleted: the scratch copy with its `.build`, and a 12K `.build` stub in the workspace. Kept in
scratch: the build and test logs. `du -sh`: workspace 22M, scratch 1.4M. No command was refused;
no spurious build failure.

VERDICT: DONE
