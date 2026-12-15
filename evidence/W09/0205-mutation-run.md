# Task 0205: mutation run of `T0205_1_SurvivingMutants`

Workspace `.worktrees/t0204-tests`, parent `a387fab4`, Apple Swift 6.4.4. Date: 2026-12-15.

**How.** The four held files were active (copies in `Tests/GikhCoreTests/`). Per mutant: the three source files
were put back from a copy taken before the first mutant, the mutation was applied by exact text replacement (it
had to match exactly once), then `swift build --build-tests` and
`swift test --skip-build --filter T0205` (14 tests in 1 suite). After the last mutant the files were put back and
the tool rebuilt; `jj diff --stat Sources` printed `0 files changed` after every batch and at the end. The
mutations are mine, written from the one-line descriptions in the review's table (`evidence/W09/0193-review.md`,
F2); the reviewer's own patches were not available. Where a description allows more than one place, each place
is a mutant of its own (M17a/b, M21a/b, M23/b/c).

Only this suite was run per mutant, not the suites the reviewer ran (`T0193|T0194|T0197|T0156|T0134_5|
W09_1_TargetFacts`), which were already shown not to kill these.

| Mutant | Mutation | Result | Killed by |
|---|---|---|---|
| M10 | `KeyPathRules.plan` does not read `targetFacts.extensionPropertySet` (R1 does not know the other files' extension members) | **killed** | `anExtensionMemberOfAnotherFileIsTheOwnMember` (both programs), `theComponentStaysYiddishAndTheOtherMemberDoesNot`, `theFactsFileCarriesTheExtensionMembers`, `theFactsFileCarriesAMemberUnderIf`, `theFactsFileHasBothKindsInOrderAndSorted` |
| M11 | the prepass (`SharedDeclarations.visit(ExtensionDeclSyntax)`) records no extension property | **killed** | the same five |
| M14 | `BuiltinRules.plan` does not read `targetFacts.tupleLabelSet` (§4.16 does not know the other files' labels) | **killed** | `ownLabelsOfAnotherFileKeepTheTupleLabelRuleBack`, `onlyTheDeclaredLabelStandsBack` |
| M17 | `OwnNames.label(of:)` without both guards (`guard let name = node.firstName else { return nil }`) | **killed** | `anUnderscoreIsNoTupleLabel` (the facts file gets a `tuple-label⟶_` line) |
| M17a | only the `_` guard removed | **killed** | `anUnderscoreIsNoTupleLabel` |
| M17b | only the function-type guard removed | **survives: equivalent** for every program the compiler accepts (below) | |
| M18 | `TargetFacts.text` writes the `extension-property` lines before the `tuple-label` lines | **killed** | `theFactsFileHasBothKindsInOrderAndSorted`, `theTextOfFactsWithBothKinds` |
| M20 | `TargetFacts.text` writes no `extension-property` line | **killed** | `theFactsFileCarriesTheExtensionMembers`, `theFactsFileCarriesAMemberUnderIf`, `theFactsFileHasBothKindsInOrderAndSorted`, `theTextOfFactsWithBothKinds` |
| M21 | `scan`: both lists in reverse order | **killed** | `theFactsFileHasBothKindsInOrderAndSorted`, `theFactsFileCarriesTheExtensionMembers` |
| M21a | only `tupleLabels` reversed | **killed** | `theFactsFileHasBothKindsInOrderAndSorted` |
| M21b | only `extensionProperties` reversed | **killed** | `theFactsFileHasBothKindsInOrderAndSorted`, `theFactsFileCarriesTheExtensionMembers` |
| M23 | `KeyPathRules.plan`: the tuple labels (the file's and the facts') are added to the extension members, so R1 stands back for a tuple label | **killed** | `aTupleLabelDoesNotKeepR1Back` (both programs), `aTupleLabelIsNoExtensionPropertyInTheFacts` |
| M23b | `scan`: `extensionProperties` is the union with `tupleLabels` (the same through the facts) | **killed** | `aTupleLabelDoesNotKeepR1Back`, `aTupleLabelIsNoExtensionPropertyInTheFacts`, `theFactsFileHasBothKindsInOrderAndSorted` |
| M23c | the key-path rule's own visitor puts a tuple type's label of the file into the extension members | **killed** | `aTupleLabelDoesNotKeepR1Back` |

13 of 14 mutants killed; the review's eight survivors (M10, M11, M14, M17, M18, M20, M21, M23) are all killed
in the form the review describes. Every test of the suite passes on the unchanged sources
(`evidence/W09/0204-red-run.log`).

## M17b is equivalent

The guard `node.parent?.keyPathInParent != \FunctionTypeSyntax.parameters` keeps the first name of a function
type's parameter from being read as a tuple label. With the `_` guard in place it can only matter for a parameter
whose first name is not `_`, and the compiler refuses every such type:

```swift
func apply(_ body: (value: Int) -> Int) -> Int { body(1) }
// error: function types cannot have argument labels; use '_' before 'value'
```

(run with `swiftc -swift-version 6`, 6.4.4; the same for a typealias of a function type). `(_ value: Int) -> Int`
has the first name `_`, which the other guard handles; a tuple that is itself a parameter
(`((first: Int, isEmpty: Int)) -> Void`) is a tuple type whose elements are not the function type's parameters, so
the guard does not concern it. The guard therefore changes the facts only for text that does not compile. It was
not pinned on such text.

The `_` half is not equivalent in the facts file (a `tuple-label⟶_` line appears, M17a), although no rule can
read it: no key-path component and no member access is named `_`.

## Not done

- The mutants were not run against the whole suite.
- The fifteen mutants the review reports as killed were not re-run.
- No mutant of the `T0204_*` suites exists (there is no implementation to mutate).
