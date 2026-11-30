# W09 B→C tests (lane L2, items P7–P12): tests first

Authors: tests-w09-btoc (claude-opus-5-5), who wrote most of the files and handed over on context
size (`evidence/handoffs/tests-w09-btoc.md`), and tests-w09-btoc-b (claude-opus-5-5), who took
the job over on 2026-11-30. I reviewed the work and fixed it, wrote P12, built a throwaway prototype
of P7–P12 and validated every test against it, and wrote this report. Afterwards the orchestrator
added task 0120 (the 0104 review's findings F1–F4, D-0080); §7 covers it. Workspace
`.worktrees/w09-btoc-tests` (commit 880042a). Scratch:
`/Users/yankee/.claude/jobs/7b2fa5e1/tmp/tests-w09-btoc/`. Brief: `docs/w09-test-plan.md` §1.1
P7–P12, §2.3, §3 Q5–Q12, §4 R2 and R13; D-0073, D-0071.

## 1. Summary

- **Active suites** (they compile against today's API; prefix `W09_`; 61 tests, recorded in
  `scripts/test-counts/W09-btoc`):

  | Suite | Item | Tests |
  |---|---|---|
  | `W09_1_RequirementContexts` | P7 (a), (b), (c), (e) | 20 |
  | `W09_2_ImplicitNames` | P8 | 17 |
  | `W09_3_BuiltinLabel` | P9 | 7 |
  | `W09_4_Attributes` | P10, and the loader rules of the four new dictionary-5 sections | 10 |
  | `W09_5_TupleLabels` | P11 | 7 |

- **Held suites** (`Tests/Fixtures/W09/held/*.swift.txt`; the exact API they assume is quoted in
  each file's header):

  | Suite | Item | Tests | New API |
  |---|---|---|---|
  | `W09_1_TargetFacts` | P7 (d), the per-target prepass (Q10) | 7 | `TargetFacts`, `TargetFactsError`, `ModeCDictionaries.targetFacts` |
  | `W09_1_ManifestParents` | P7 (b), the manifest's `parents:` (Q9), reader, writer, generator | 5 | `ManifestEntry.parents` |
  | `W09_6_FallbackReport` | P12 | 9 | `FallbackUse`, `ModeCFile.fallbacks`, `FallbackReport.render` |

- **P8 round-trips byte for byte.** Mode C writes the binding with the Yiddish name
  (`catch let טעות`, `set(נייע־ווערט)`), and C→B removes it again. The prototype proves this on
  every P8 test, so the `implicit-name` fallback class of Q6 is not needed.
- **Validation.** All 82 W09 tests (61 active and 21 held) pass against the throwaway prototype.
  At the workspace's own sources, 11 active tests pass (the guards) and 50 fail where intended.
  Every Mode C golden except the report fixture's type-checks with Swift 6.4.2 against a mock
  module. Details and output are in §4.

## 2. Files

All the files are new; no existing file was changed. The predecessor wrote:
- `Tests/GikhCoreTests/W09Support.swift` and the five active suites;
- the fixtures `manifest.yaml`, `manifest-refinement.yaml`, `dictionary5.yaml`, and the
  `requirements`, `where`, `implicit`, `builtin-label`, `attribute` and `tuple-label` pairs
  (`.gikh` and `.expected`);
- `held/W09_1_TargetFacts.swift.txt`, `held/W09_1_ManifestParents.swift.txt`, and
  `held/target/` and `held/generator/`.

What I changed in that work. None of it was locked yet.
- **`W09_2_ImplicitNames.swift`.** The Mode B text of
  `aBodyThatDeclaresTheNameOrUsesItOnlyAfterADotGetsNothing` wrote the English keyword `in`
  instead of `אין`. The prototype's round trip found it: fmt isolates the English word, so C→B
  could never give it back. I also added `theMapWithInsertedTokensKeepsTheSourceMapFormat` and
  `aCompilerPositionOnAnInsertedTokenMapsToJustAfterTheKeyword`.
- **`W09_4_Attributes.swift`.** It asserted that no dictionary-5 entry has `arguments: english`,
  but the fixture's `Predicate` macro has it. It now asserts that only `Predicate` has it, and
  that the implicit names have task `""`.
- **`W09_1_RequirementContexts.swift`.** I added
  `aCompilerPositionOnAnInsertedLabelMapsToTheParameterName`.
- **`builtin-label.gikh` and `.expected`.** I typed `ק` as `KeyPath<Int, Int>` and indexed
  `ר[0]`, so that the golden type-checks. `W09_3`'s first row moved to `3, 20, 2, 18`.
- **`held/W09_1_TargetFacts.swift.txt`.** Its header described the "missing final line end"
  case differently from what its own test pins (`("gikh-target-facts 1\nmemberwise\tא", 2)`).
  I fixed the wording: the number is that of the unterminated last line.

What I added:
- `Tests/Fixtures/W09/held/W09_6_FallbackReport.swift.txt`;
- `Tests/Fixtures/W09/report.gikh`, `report.expected` and `report.expected.tsv`;
- `scripts/test-counts/W09-btoc` (61);
- `evidence/W09/btoc-tests-before-lock.sha256` (59 files, task 0120's included);
- this report.

Every file under test, by path:
`Tests/GikhCoreTests/{W09Support,W09_1_RequirementContexts,W09_2_ImplicitNames,W09_3_BuiltinLabel,W09_4_Attributes,W09_5_TupleLabels}.swift`;
`Tests/Fixtures/W09/{manifest.yaml,manifest-refinement.yaml,dictionary5.yaml}`;
`Tests/Fixtures/W09/{requirements,where,implicit,builtin-label,attribute,tuple-label,report}.{gikh,expected}`,
`report.expected.tsv`;
`Tests/Fixtures/W09/held/{W09_1_TargetFacts,W09_1_ManifestParents,W09_6_FallbackReport}.swift.txt`;
`held/target/{models,uses}.{gikh,expected}`, `held/target/facts.txt`;
`held/generator/{Kit.swift,Kit.swiftinterface,config.yaml,selection.yaml,lexicon/{canonical,suggested,candidates}.yaml}`;
`scripts/test-counts/W09-btoc`. The task 0120 files are listed in §7.6.

## 3. The rules the tests pin

The test files' headers cite these sections. Every word in the fixtures is a placeholder. The
keyword table is W03's plus three placeholder rows in the helper (`didSet`, `subscript`,
`override`). W03 already has `Self` and `willSet`.

Rules shared by every item:
- **One entry per token.** Each rewritten token has one `fallback` source-map entry.
- **Inserted tokens.** B→C now inserts tokens. Each inserted token has its own entry with an
  **empty `gikhText`**, at a Mode B position:
  - an inserted label: the position of the token it precedes;
  - a P8 binding: the position just after the keyword.
  The source-map format is unchanged: the parser already accepts an empty last field, and a test
  pins that the map serializes and parses back.
- **C→B removes each inserted token** together with the one space B→C wrote beside it:
  - an inserted `fallback` token (a label) takes the space after it;
  - an inserted `keyword` or `name` token takes the space before it;
  - an inserted `text` token (`(`, `)`) takes no space.
- **Compiler diagnostics need no change.** `SourceMap.gikhPosition` already maps a compiler
  position on an inserted token to that entry's Mode B position, because `swiftText` ≠
  `gikhText`. Two tests pin it. The handoff's note that "DiagnosticRewriter must skip
  empty-gikhText entries" is therefore not needed.

### 3.1 P7, requirement fallbacks (task 0092)

**(a) Argument labels.**
- **When it applies.** A function or initializer declared directly in a conforming type or
  extension (also inside `#if` clauses) that matches a dictionary-2 requirement's **whole**
  Yiddish signature (base name and every label, `_` included).
- **What is written in English.** The base name, and every label that differs:
  - a label with a separate internal name is replaced;
  - a label with no internal name gets the English label **inserted** before it, plus one space:
    `body(content אינהאלט: Int)`. The body keeps using the Yiddish name. This is the shape of
    every real case: `body(content:)`, `init(configuration:)`, `fileWrapper(configuration:)`,
    `makeNSView(context:)`, `updateNSView(_:context:)`, `path(in:)`.
- **Overloads.** The same base name with other labels is an overload and stays Yiddish entirely.
  When a manifest is present, the manifest's signatures decide: the table derived from it
  (`requirementFallbacks`, base names only) is not applied to those protocols' members.
- **No manifest.** W04's base-name rule is unchanged (a guard test).
- **The program's own protocols.** A protocol the file declares itself is the program's, so no
  manifest entry applies to it.
- **Not renamed:** calls and references, nested types, and types that do not list the protocol.

**(b) Refinement.** Requirements are reached through the manifest's `parents:`:
- transitively;
- cycle-safe;
- a conformer of a parent does not get the child's requirements;
- without `parents:` only direct requirements apply (a guard test).

The manifest text:
- `parents: ["Kit.Command", …]` is the last key of a type entry;
- it is written only when not empty, so the locked W07 goldens are unchanged;
- the reader accepts it only on `kind: type` entries, and each item must be a namespace.

The generator records each inherited type of a protocol's interface declaration whose module
belongs to a configured group, as `<group>.<path>`. `Sendable` (Swift is not a group) and
`AnyObject` are left out.

**(c) Declaration kinds.** `static let`, `let`, `static var` and `var` alike.

**(d) Uses of a renamed property: the per-target prepass, held.**
- **What `TargetFacts.scan` collects** over all files of a target:
  - each `let`/`var` with an identifier pattern;
  - declared directly in a project type T or in an extension of T;
  - whose name is a requirement member (a dictionary-2 `var` requirement, or a fallback-table
    entry) of a protocol reached, with parents, from the conformances T lists in **any** file;
  - also the structs among those types that have a memberwise initializer (no `init` in the
    struct's own body).
- **What per-file B→C does with them.** It writes in English:
  - the declaration, even when the conformance is in another file;
  - `self.X` and bare `X` inside members of T and its extensions, except inside nested types and
    except where shadowed by a parameter (function, initializer, closure or accessor) or by a
    local binding in an enclosing block;
  - the label X in `T(X: …)` for a memberwise type T, in any file.
- **What stays Yiddish:** reads through other values (`x.X`; they compile through the wrapper),
  and calls of types that declare their own `init`.
- **The facts file.** It starts with the line `gikh-target-facts 1`, then
  `property⟶type⟶yiddish⟶english` and `memberwise⟶type` lines, escaped as in the source map.

**(e) `where` clauses.**
- **When a component is written in English.** A member-type component in a generic `where`
  clause, when it is the Yiddish of exactly one dictionary-2 requirement type (an associated
  type), the file does not declare that name, and its base is one of:
  - `Self`;
  - a generic parameter in scope;
  - itself a requirement type.
- **What stays Yiddish:** the bare first component, components elsewhere (return and parameter
  types, inheritance clauses), and names the file declares. swiftc 6.4.2 accepts
  `where ״אלע־פאלן.Index == Int`, while `Self.״אלע־פאלן` and `ז.״אינדעקס` fail; the predecessor
  checked this, and I re-ran it.

### 3.2 P8, implicit names

- **The names.** Dictionary 5 gets a new optional section, `implicit-names:`:
  - entries are `{english, yiddish}` with no `task`;
  - `english` may only be `error`, `newValue` or `oldValue`;
  - the namespace is `#implicit-name`;
  - the entries load with task `""`.
- **What is inserted:**
  - a `catch` with no catch items gets ` let <error>` directly after `catch`;
  - a `set` or `willSet` with no parameter gets `(<newValue>)`;
  - a `didSet` with no parameter gets `(<oldValue>)`;
  - a `get` never gets anything.
- **Only when the body uses the name.** That means a bare reference (not after `.`, not a
  label), including in closures and string interpolations. It does not count:
  - inside a nested pattern-less `catch` (which binds its own name);
  - when the body declares the name itself. An unused binding would be a warning, and the build
    uses `-warnings-as-errors`.
- **No fallback.** The inserted tokens are kinds `keyword` (`let`), `name`, and `text` (the
  parentheses), with no `fallback` entry.
- **Round trip.** A binding written out in Mode B has ordinary entries and stays as written (the
  ambiguity Q6 must survive).

### 3.3 P9, `subscript(keyPath:)`

- **The data.** Dictionary-5 section `builtin-labels:` (`{english, yiddish, task}`, namespace
  `#builtin-label`).
- **The rule.** Only a subscript call with exactly one argument whose label is that Yiddish word
  gets the English label.
- **Skipped** in a file that declares a subscript whose first parameter has that label.
- **Unchanged:** other subscripts, function-call labels, members and key-path components.

### 3.4 P10, built-in attributes

- **The data.** Dictionary-5 section `attributes:` (namespace `#attribute`).
- **The rule.** A declaration or type attribute whose name is a plain identifier equal to an
  entry's Yiddish is written in English.
- **Skipped** in a file that declares a type of that name (a project property wrapper).
- **The four new sections:**
  - they are optional, so the locked W07_6 files still load;
  - they load after `macros` and `selectors`, in the fixed order attributes, builtin-labels,
    tuple-labels, implicit-names, each in file order;
  - `english` must be an identifier;
  - `task` is required (it is refused for implicit names);
  - the strict NameMap applies per namespace.

### 3.5 P11, framework tuple labels

- **The data.** Dictionary-5 section `tuple-labels:` (namespace `#tuple-label`).
- **The rule.** English is written for:
  - a key-path property component (`/.פאררוקונג` → `\.offset`);
  - the name of a member access that has a base and is not called (`ז[0].element`).
- **Stays Yiddish:** calls (`פ.פאררוקונג(רוחב: 1)`, the wrapped modifier) and implicit members
  (`.עלעמענט`).
- **Skipped:**
  - when the file declares the name (any declaration, or a tuple element label);
  - when dictionary 2 has a non-callable entry (`var`, `case`, type) with that Yiddish base name.

### 3.6 P12, the fallback report

- **The rows.** B→C records one `FallbackUse` per `fallback` map entry, in the same order:
  - the Mode B line and column;
  - the class;
  - the task;
  - english = `swiftText`;
  - yiddish = `gikhText`, or for an inserted label the Mode B parameter name it precedes.
- **The task of each class:**
  - dictionary-2 classes (`requirement`, `override`, `enum-case-pattern`, `variadic`): the
    manifest's `fallbackTasks`;
  - a fallback-table requirement: its entry's `task`;
  - `macro`, `macro-argument` (the macro's task), `selector`, `attribute`, `builtin-label`,
    `tuple-label`: the dictionary-5 entry's `task`.
- **Not in the report:** P8 bindings, which are not fallbacks.
- **`FallbackReport.render`:**
  - one TSV line per row, `file⟶line⟶column⟶class⟶task⟶english⟶yiddish`, no header;
  - sorted by the path's UTF-8 bytes, then line, then column;
  - fields escaped as in the source map;
  - an empty text when there are no rows.
- **The CLI** (not unit-tested, see §6): `gikh to-hybrid <paths>… -o <dir> --fallback-report <file.tsv>`.
  - `file` is the `gikhPath` given to B→C;
  - Mode C inputs that are copied through have no rows;
  - the source-map format is unchanged.

## 4. Evidence

All runs were in the scratch copy (`scratch/repo`, a copy of the workspace; deleted afterwards).
Toolchain: Swift 6.4.2.

**The prototype.**
- The diff is `scratch/prototype.diff` (1361 lines; throwaway):
  - dictionary-5 sections;
  - `parents` in the reader, the writer and the generator;
  - P7 a–e, P8–P11, `TargetFacts`, the report;
  - C→B removal of inserted tokens.
- It also carries tests-0104's prototype file `ModeCFallbackContexts.swift` (read from its
  scratch), tagged with classes, so that the report fixture's `override` and `enum-case-pattern`
  rows are real output.
- The held suites were copied into the test target to run.

```
$ swift build --build-tests -Xswiftc -warnings-as-errors
Build complete! (29.88 sec)
$ NO_COLOR=1 swift test --skip-build --filter 'W09_|T0104_'
✔ Test run with 97 tests in 10 suites passed after 0.538 seconds.     (82 W09 + 15 T0104)
$ NO_COLOR=1 swift test --skip-build --skip '\.W08_'
✘ Test run with 677 tests in 84 suites failed after 7.627 seconds with 39 issues.
```

All 39 issues are in `W06_11_SmallPoints`. Task 0091 implemented it in 045b1bb, after this
workspace's commit 880042a, so it fails at this commit with or without the prototype. No other
test fails, so the prototype breaks no locked test: W07's manifest goldens, W04's invariants,
C→B and dictionary 5 all pass.

**Unmodified sources** (the workspace's `Sources/`, held suites removed):

```
$ NO_COLOR=1 swift test --skip-build --filter 'W09_'
✘ Test run with 61 tests in 5 suites failed after 0.205 seconds with 59 issues.
```

The 11 tests that pass are the guards and the properties that hold trivially:
- `withoutAManifestOnlyTheTablesBaseNameIsRenamed`;
- `withoutParentsInTheManifestOnlyDirectRequirementsApply`;
- `callsAndReferencesOfARequirementStayYiddish`;
- `aWhereClauseOverAProjectTypeOrANameTheFileDeclaresStaysYiddish`;
- `aMemberTypeThatIsNoRequirementTypeStaysYiddish`;
- `theWhereFixtureKeepsTheInvariantsAndRoundTrips`;
- `withoutImplicitNamesInDictionaryFiveNothingIsInserted`;
- `theNewSectionsAreOptional`;
- three `withoutTheSectionNothingChanges`.

The other 50 fail at the label, refinement, `where`, insertion and dictionary-5 loading points
(log: `scratch/headrun.log`).

**Semantic check of the goldens** (`scratch/sem/`, mock `Kit` module with English protocols
plus Yiddish typealiases and wrappers):

```
xcrun swiftc -typecheck -swift-version 6 -warnings-as-errors -I lib g_<x>.swift
```

This exits 0 for `requirements.expected`, `where.expected`, `implicit.expected`,
`held/target/models.expected` + `uses.expected`, and for `builtin-label.expected` +
`attribute.expected` + `tuple-label.expected` (with mock wrappers for `סארטירט`, `מאפע`,
`ענומערירט`, `״פענצטער`). The predecessor also checked the negative forms (Yiddish labels,
`Self.״אלע־פאלן`), which reproduce the apps' errors.

**Not validated:**
- `report.expected` is not type-checked, because it needs SwiftData-style macros. Its B→C output
  is the prototype's.
- The prototype was not run on the five apps' Mode B, so P13's "0 errors" is not shown here. The
  per-file check W09.0 shows it.

**Lock and hashes.**
- `python3 -I scripts/testlock.py verify` reports problems only for these 40 new files (not yet
  locked).
- `shasum -a 256 -c evidence/W09/btoc-tests-before-lock.sha256` reports all 40 files OK.

## 5. What a wrong implementation could still pass

- **P7 (a)**
  - There is no subscript requirement, no `static func` requirement, no requirement with a
    defaulted parameter, and no requirement whose English label is `_` while the Yiddish label is
    not.
  - The overload test has only one overload per base name.
- **P7 (b)**
  - Parents are tested one and two levels deep, with one cycle. A diamond, or parents across
    modules, is untested.
  - The generator test has one group, so a wrong group prefix for a parent in another group
    would pass.
- **P7 (d)**
  - Shadowing is tested only by parameters, closure parameters and a local `let`.
    `if let`/`guard let` bindings, `for` patterns and `catch let` bindings are untested; an
    implementation that renames a bare `X` bound by `guard let X` would pass.
  - Nested types are tested only for one struct. Generic and qualified callees
    (`T<…>(X:)`, `M.T(X:)`) are untested.
  - Only stored or computed **properties** are in the facts. A requirement **function** declared
    in an extension in another file than the conformance (`extension X { var body … }` style but
    a func) is not renamed under the rule as written (§6 item 4).
- **P7 (e).** No `where` clause inside a protocol declaration and no constrained extension of a
  generic type (`extension Array where Element: …`).
- **P8**
  - `willSet` and `didSet` on a property with observers in a subclass `override` are untested.
  - The nested-catch exclusion is tested only for a pattern-less inner catch.
  - "The body declares the name" is tested with a local `let` and a closure parameter only. A
    nested function's parameter or an `if let` of that name is untested, so an implementation
    that ignores them would pass.
- **P9–P11**
  - Only one entry or two each. `@autoclosure`, `@Sendable` and `@unknown` are not in the
    fixture.
  - The tuple-label dictionary-2 guard is tested with a `var` entry only.
- **P12**
  - There is no `selector` or `variadic` row in the fixture: the selector class is W07's, and the
    variadic class needs tests-0104's held `ModeCDictionaries.variadics`.
  - The CLI flag itself is not tested by any unit test (§6 item 7).
- **Round trip.** Tested with fmt'd text only, as W07_6 and T0104 do. Mode B already containing
  bidi markers around an inserted label's neighbour is untested.

## 6. Choices no decision settles (for DECISIONS.md), with recommendations

1. **Inserting an English label** when the requirement's parameter has no internal name (§3.1 a).
   - Recommended, because every real case has this shape and the alternative leaves the app
     uncompilable, or silently defaulted for requirements with defaults (R2).
   - It **differs from D-0071 item 6**, which leaves such an `override` Yiddish for the compiler
     to report. I recommend amending D-0071 so that override uses the same insertion; the
     machinery is the same.
2. **Inserted tokens are marked by an empty `gikhText`**, with no new entry kind, and C→B removes
   the adjacent space by kind (§3). The source-map format and its locked tests are untouched.
3. **The manifest's signatures beat the derived base-name table** for the protocols they cover
   (overloads stay Yiddish). Table entries for other protocols keep W04's rule.
4. **The prepass covers properties only** (Q10 as written). Recommendation: a later task may
   extend the facts to requirement functions declared in extensions in other files. None of the
   15 requirement errors in the design agent's list is of this kind. A silent case (a requirement
   with a default) is not ruled out here; W09x.12 (requirement witnesses, D-0073 Q21) catches it.
5. **The prepass format and API** (`TargetFacts`, `gikh-target-facts 1`).
   - Proposed CLI: `gikh target-facts <file.gikh|dir>… -o <file>`, and `--target-facts <file>`
     on the per-file commands (`to-hybrid`, the plugin's per-file B→C).
   - `gikh compile` with several files computes the facts itself.
   - The plugin runs one prepass command per target, and every per-file command declares the
     facts file as an input (R13). This must be tested in SwiftPM **and** Xcode by a check script
     (checks-w09's lane). No unit test can show the ordering.
6. **Dictionary 5's new sections** (names, namespaces `#attribute`, `#builtin-label`,
   `#tuple-label`, `#implicit-name`, implicit names without a task, fixed section order). The new
   classes are report strings; `FallbackClass` (the manifest's contexts) is not extended.
7. **The P12 report.**
   - Positions are in **Mode B**: the `.gikh` file, line, and column in scalars, which is what a
     reader sees.
   - The yiddish of an inserted label is the parameter name.
   - The CLI is exercised by W09x.10's check (plan §2.2: `gikh to-hybrid … --fallback-report
     $WORK/f.tsv`), which I did not write.
8. **Real data still to add.**
   - `bibliotek/macros-and-selectors.yaml` needs `attributes:` (escaping, autoclosure,
     discardableResult, Sendable, unknown), `builtin-labels:` (keyPath), `tuple-labels:` (offset,
     element) and `implicit-names:` (error, newValue, oldValue).
   - Task files are needed for the classes attribute, builtin-label and tuple-label. The fixtures
     use placeholder ids 9101–9103.
   - **Recommendation:** each such Yiddish must equal what A→B writes for the English word. A→B
     converts `escaping`, `error` and `offset` through the lexicon (`אַנטלויפֿנדיק` and `טעות`
     are suggested-tier words today). So either generate these Yiddish names with the compiled
     lexicon's `NameConverter`, as D-0071 item 5 does for variadics, or add a W07-style test
     that compares them. A hand-kept word that drifts from the lexicon would silently disable the
     rule.
9. **Test placement:**
   - the suite prefix `W09_`;
   - fixtures in `Tests/Fixtures/W09/`;
   - the count file `W09-btoc`;
   - three placeholder keyword rows in the test helper rather than a fixture lexicon (as
     T0104 did).

## 7. Task 0120: the 0104 review's findings F1–F4 (D-0080)

The orchestrator added this after §1–§6 were done. The four findings come from
`evidence/W04/0104-review.md` §3; the task is `tasks/0120-0104-review-follow-ups.md`. Task 0104's
implementation is at the main checkout's head (dd2f5a1, closed in 4cf3fd7), not in this workspace
(880042a). So I wrote these tests against **head's** API: `ModeCDictionaries.variadics` and the
T0104 helpers. I validated them in a scratch copy of the main checkout's head. The T0120 suites
therefore compile only in the merged tree, not at 880042a. The W09 suites compile in both.

### 7.1 Which test covers which finding

| Finding | Test (suite) | Kind |
|---|---|---|
| F1: a `דרוקן` declared in another file (a method called from an extension) is not rewritten to `print` | `aMethodNamedLikeTheVariadicInAnotherFileKeepsItsCalls` (`T0120_TargetDeclarations`) | held |
| F1: the same for a top-level function in another file; a parameter or local of that name there does not count | `aTopLevelFunctionInAnotherFileKeepsItsCallsButParametersDoNotCount` (held) | held |
| F1 and F3: with `.empty` facts the per-file behaviour the review reproduced is unchanged (guard) | `withEmptyFactsEachFileIsConvertedAsToday` (held) | held |
| F1 and F3: the prepass's three new lists and their file lines | `theFactsOfTheOverrideTarget`, `theFactsOfTheEnumTarget`, `theNewLinesReadBack`, `malformedDeclarationLinesAreRefused` (held) | held |
| F2: `״גיך.דרוקן(…)` without an import gives `_גיך.print(…)` | `aQualifiedCallWithoutAnImportIsTheLibrarysAndCompiles` (`T0120_QualifiedVariadic`) | active |
| F2: with an explicit import, the same (guard; passes today) | `aQualifiedCallWithAnExplicitImportIsTheSame` | active |
| F2: in a file that declares its own `דרוקן`, the qualified call is still rewritten and the unqualified one is not | `aFileWithItsOwnDruknStillReachesTheLibrarysThroughTheQualifier` | active |
| F2: guards (an unqualified call, and another module's qualifier without an import) | `anUnqualifiedCallIsUnchanged`, `anotherModulesQualifierWithoutAnImportIsNotRewritten` | active |
| F2: English `Swift.print` through `gikh to-yiddish` and `gikh compile` runs as in English, alone and next to an own `print` | `scripts/checks/W04.12.sh` section E | check |
| F3: an own `static` member, same file (probe e3), blocks `.N` in patterns; other cases are still rewritten | `ownStaticMembersStayYiddishInPatternsAndOtherCasesAreRewritten` (`T0120_OwnStaticMembers`) | active |
| F3: an instance member of that name does not count | `anInstanceMemberOfThatNameDoesNotCount` | active |
| F3: an own class hierarchy split over files (probe o2) is not rewritten; a real framework override still is | `anOwnClassHierarchySplitOverFilesIsNotRewritten` (held) | held |
| F3: an own enum (probe e1) and an own static member in another file | `anOwnEnumAndAnOwnStaticMemberInAnotherFileAreNotRewritten` (held) | held |
| F4: `--bibliotek` naming a directory with only the umbrella's two files is refused with a `gikh:` line, and the implicit file is never named (D1, plus D1b, the review's no-import reproduction) | `W04.12.sh` section D | check |
| F4: an empty `lib….a` is refused (D2); a lone `gikh` with an incomplete library beside it treats it as not found (D3) | `W04.12.sh` section D | check |

Counts:
- active: 7, recorded in `scripts/test-counts/T0120-review-follow-ups`;
- held: 9, in `Tests/Fixtures/T0120/held/T0120_TargetDeclarations.swift.txt`;
- one check, `W04.12`.

### 7.2 The rules (D-0080; what is not in it is a recommendation)

- **One prepass, one file.**
  - The target-wide declared names are three more lists in W09's `TargetFacts`, from the same
    prepass and the same facts file. The new lines `declared`, `own-member` and `own-case` follow
    the `memberwise` lines.
  - Each list is unique and sorted by Unicode scalar values; `own-member` is sorted by kind, then
    signature. Sorting avoids pinning a traversal order. Note that `״` sorts after the letters.
  - The exact API is in the held file's header.
  - W09's `held/target/facts.txt` now includes these lines. The W09_1_TargetFacts header says so.
- **`declaredNames`** collects, in every file:
  - what is declared at file scope;
  - what is declared directly in a member block (functions, each identifier binding, enum cases,
    types, typealiases, associated types).

  It leaves out parameters, locals, closure parameters and generic parameters, which no other
  file can see.
- **The variadic rule** skips `N(…)` and `x.N(…)` when N is in `declaredNames`, as it already does
  for names the file declares.
- **F2.**
  - The file-declares-N check applies only to unqualified calls; `״גיך.N(…)` is always matched.
  - The qualifier naming the manifest's `Swift` group is written as its compiled module name
    without an import, because the implicit import brings that module in whenever the library is
    linked.
  - Other modules' qualifiers still need an import (a test pins this).
- **`ownMembers`** holds every member without `override` (an `init` also without `required`), in
  the signature form the override rule already uses. The override rule skips a member found
  there.
- **`ownCases`** holds enum case names plus the names of `static`/`class` members (variables and
  functions). The enum-case-pattern rule skips `.N` and `T.N` when N is there, or when the file
  has such a case or static member (same file: F3's e3).
  - The skip is by name, like the existing own-case skip: coarse but loud.
  - In the active test an own `static func אויבן()` also keeps `.אויבן` over `״ראנד` Yiddish. That
    is pinned on purpose, as the documented coarse rule.
- **F4: "found"** means:
  - `<umbrella>.swiftmodule`;
  - a non-empty `lib<umbrella>.a`;
  - the `.swiftmodule` of every module the manifest lists (the wrappers the umbrella re-exports).

  Then:
  - with `--bibliotek` an incomplete directory exits 1 with the existing message, naming the
    first missing file;
  - next to the tool an incomplete library counts as not found (compile without it, plus the
    note).

### 7.3 Evidence

All of this ran in a scratch copy of the main checkout at head 97d6e27, with my W09 and T0120
files.

**Prototype** (`scratch/prototype-head.diff`, 1310 lines):
- my W09 prototype ported onto head;
- the three lists in `TargetFacts` and their scan;
- head's `FallbackContextRules` reading them;
- static members as own cases;
- the qualified-call and implicit-module fix;
- the F4 lookup in `BuildCommands.swift`.

```
$ NO_COLOR=1 swift test --skip-build --filter 'T0120_|ZZDump'   (ZZDump: a temporary facts dump)
✔ Test run with 17 tests in 4 suites passed
$ NO_COLOR=1 swift test --skip-build --skip '\.W08_'          (every W09 and T0120 suite, held moved in)
✘ Test run with 739 tests in 98 suites failed after 13.756 seconds with 25 issues.
```

All 25 issues are in `W07_10_*`, task 0106's locked tests, which fail at head without the
prototype too (task 0106 is open). That run included 82 W09, 16 T0120 and 22 T0104 tests, all
passing.

```
$ NO_COLOR=1 GIKH_ROOT=$S bash scripts/checks/W04.12.sh
an incomplete or empty ביבליאָטעק is refused or not found, without naming the implicit file; Swift.print written by A→B compiles and keeps its meaning, also next to an own print
```

With the prototype, W04.11, W04.3, W04.7 and W01.5 also pass (exit 0), so the F2 and F4 changes
break no earlier check.

**Head without the prototype** (held suites removed):
- `swift test --skip '\.W08_'`: 709 tests. The failures are in W07_10 (task 0106), the W09
  suites (the same 11 guards pass as at 880042a), and T0120.
- T0120: 4 of 7 pass (the guards, the instance-member case, and the explicit-import case, which
  already worked per the review). 3 fail: the no-import and own-`דרוקן` qualified calls, and the
  static-member pattern.
- `W04.12.sh` fails at D1. Run with D1b first, it reproduces the review's leak exactly:
  `…/_GikhImplicitImports.swift:2:19: error: no such module '_גיך'` →
  `d1b: an output line names _GikhImplicitImports`.

### 7.4 What a wrong implementation could still pass

- **F1**
  - Only one shadowing pattern across files is tested (a parameter and a local in another file).
  - A `declaredNames` that also held other files' locals would fail the top-level test; one that
    missed nested types' members is untested.
- **F2**
  - The qualifier rule is tested only for the `Swift` group.
  - An implementation that rewrote every manifest module's qualifier without an import would
    fail `anotherModulesQualifierWithoutAnImportIsNotRewritten`. One that keyed on the name
    `״גיך` rather than on the group `Swift` would pass.
  - W04.12 section E covers only `print`.
- **F3**
  - `class` (not `static`) members, and computed static vars, are untested as own cases.
  - Override across files is tested for `func` and `var`, not `init`/`required`.
- **F4**
  - W04.12 does not check that *every* wrapper module is required, only that the Swift group's
    absence (D1) and an empty archive (D2) are refused. A lookup that checked only `_גיך` would
    pass.

### 7.5 Choices no decision settles

1. **The prepass format.** The three lists live in W09's `TargetFacts` and file rather than a
   separate prepass (D-0080 says "the per-target prepass the W09 plan already adds"). They are
   sorted, as stated above.
2. **What counts as declared, and which lists each rule reads** (§7.2): variadic reads
   `declaredNames`, override reads `ownMembers`, enum patterns read `ownCases`.
3. **Static members are own cases by name**, in the same file and across files.
4. **The implicitly imported module.** It is the manifest module whose English is `Swift`, the
   same rule `implicitImportsText()` uses.
5. **The F4 "found" set and the empty-archive rule**, with the existing message wording.
6. **The check's name, `W04.12`.** It belongs next to W04.11 (the feature it tests), though the
   task's waypoint is W09. It fails until task 0120 is implemented, like every tests-first check.

### 7.6 Files (all new except where noted)

- `Tests/GikhCoreTests/T0120Support.swift`
- `Tests/GikhCoreTests/T0120_QualifiedVariadic.swift`
- `Tests/GikhCoreTests/T0120_OwnStaticMembers.swift`
- `Tests/Fixtures/T0120/manifest.yaml`
- `Tests/Fixtures/T0120/held/T0120_TargetDeclarations.swift.txt`
- `held/variadic-member/{logger.gikh,main.gikh,main.expected}`
- `held/variadic-top/{tools.gikh,uses.gikh,uses.expected}`
- `held/override/{base.gikh,sub.gikh,sub.expected}`
- `held/enums/{models.gikh,main.gikh,main.expected}`
- `scripts/checks/W04.12.sh` (executable)
- `scripts/test-counts/T0120-review-follow-ups` (7)
- Changed (still my unlocked files): `Tests/Fixtures/W09/held/target/facts.txt` (the three new
  line kinds) and the header of `Tests/Fixtures/W09/held/W09_1_TargetFacts.swift.txt`.

The orchestrator's main checkout already holds a copy of my earlier W09 files. These two files
differ from that copy now, and `btoc-tests-before-lock.sha256` has the new hashes.

## 8. Disk

Before this final message I deleted:
- the scratch prototype copy `scratch/repo` (with its `.build`, about 950 MB);
- `scratch/proto-Sources-backup`;
- `scratch/sem/lib` and `scratch/gen` (built mock modules);
- a 12 KB `.build` stub that appeared in the workspace during the lock-verify step.

For task 0120 I also deleted the scratch copy of the main checkout's head (`scratch/head`, 1.2 GB
with its `.build`) and the source copies made next to it.

Kept in scratch: `prototype.diff`, `prototype-head.diff`, the logs, `sem/*.swift` and `py/`.
After cleanup:
- `du -sh` of the workspace is 12M;
- `du -sh` of the scratch directory is 1.5M;
- the volume had 22 GB free.

No spurious build failures occurred, so nothing was written to `evidence/spurious/`.

VERDICT: DONE
