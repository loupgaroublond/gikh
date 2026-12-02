# Tasks 0147 and 0153: diagnosis of the W09x.11 / W09x.12 differences (cli, swiftdata, viewer)

Workspace at commit `488b7799`. Diagnosis only: no source and no locked file is changed
(`python3 -I scripts/testlock.py verify`: 1104 files verified at the end).

## 1. Summary

- Every differing line of the three comparable apps is in a class: swiftdata 58, cli 37, viewer 28.
- Most lines are artefacts of the comparison. A prototype of four changes to the locked helper
  (`evidence/W09/0147-proposed-lock-change/`) brings the counts to **swiftdata 11, cli 17, viewer 11**
  and makes W09e.12 pass (task 0153).
- Three classes are real differences of the declaration reached. None changes what these three apps
  do, but two of them can change behaviour in other programs, and all three have a fix outside the check:
  key paths that name a wrapper property (transpiler), statics of a constrained protocol extension
  reached on the concrete type (generator), a wrapper subscript without `modify` (generator).
- Task 0153: the witness is the same stored property; the helper does not recognise a thunk whose
  getter has been inlined. The fix belongs in the comparison.
- `#fileID` / `#line`: evaluated at the app's call site in both modes; nothing is wrong there.
- Not done: swiftui and charts (compiler crash, task 0151); the last artefact classes (section 5, P5)
  are described but not prototyped; no generator form was found for one ambiguous static (`iso8601`).

## 2. How it was measured

The checks' own pipeline was repeated by hand so that the SIL could be kept (the check deletes its work
directory): `swift build -Xswiftc -warnings-as-errors`, then for each app exactly the commands of
`scripts/examples/parity.sh` (`gikh to-english … --project … --module <Module>`, `gikh to-hybrid`,
`gikh implicit-imports`, `swiftc -emit-sil -g -Xllvm -sil-print-debuginfo -wmo -module-name App
-parse-as-library` with the SDK, `-target arm64-apple-macosx27.0 -swift-version 6 -I <products>`), then
the locked `sil_parity.py` unchanged. `scripts/check.sh --only …` itself was not run; the counts are
the ones the task files give.

| App | W09x.11 (lines differing / lines compared, references) | W09x.12 |
|---|---|---|
| swiftdata | 58 / 271, 1282 references | passes |
| cli | 37 / 252, 1164 references | passes |
| viewer | 28 / 354, 1543 references | fails: `Pane: Identifiable` |

Full outputs: `evidence/W09/0147-diagnosis/<app>-resolution-before.txt`, `<app>-witness-before.txt`.
`evidence/W09/0147-diagnosis/classify.py <report>` is the first-pass sorter; every class was then
checked by hand against the instructions of both SIL files at that line.

## 3. Tables

A line that holds two classes is counted once, under the class named first in its row.

### swiftdata (58)

| Class | Lines | Verdict |
|---|---|---|
| OPAQUE: closure names carry the wrapper's `some View` | 36 | ARTEFACT |
| OPAQUE + DEFAULT (`BookListView:30`) | 1 | ARTEFACT |
| DEFAULT: redeclared default arguments inlined (`BookEditorView:45`, `BookListView:44`, `ContentView:46`, `LibraryStore:35`, `SummaryView:30`, `:31`, and as `[]`: `BookDetailView:8`, `LibraryStore:11`) | 8 | ARTEFACT |
| THUNK: back deployment thunk of `Date.now` (`Models:57`, `SampleData:31`) | 2 | ARTEFACT |
| STATIC-ON-CONCRETE: `.red` ×3, `.secondary` ×2, `.yellow` | 6 | REAL (same value) |
| STATIC-ON-CONCRETE + DEFAULT: `.dateTime.year()` (`Models:75`) | 1 | REAL (same value) |
| KEYPATH: `\.dismiss` ×2, `\.undoManager` (`BookEditorView:6`, `SummaryView:6`, `ContentView:6`) | 3 | REAL (same behaviour here) |
| OPTIONAL: `Author?.some(author)` (`BookEditorView:20`) | 1 | ARTEFACT |

### cli (37)

| Class | Lines | Verdict |
|---|---|---|
| DEFAULT: static getters (`Commands:10,13,63,66,69,100,139,180`) | 8 | ARTEFACT |
| DEFAULT: `""` and `[]` of `CommandConfiguration` (`Commands:5,49,92,113,131,175`) | 6 | ARTEFACT |
| DEFAULT: `options: []` (`FileLoader:16,33,35`, `PageFetcher:59,60`, and one more `[]`) | 6 | ARTEFACT |
| OPTIONAL (`Commands:145,146`, `FileLoader:17`, `PageFetcher:20,27`) | 5 | ARTEFACT |
| AUTO-LOC: error conversion of a throwing Objective-C call (`FileLoader:27,31,37`) | 3 | ARTEFACT |
| LINE: bridging of arguments of a call over several lines (`FileLoader:47,48,49`) | 3 | ARTEFACT |
| KEYPATH: `\.rawValue` (`Commands:118`), `\.isWhitespace` (`StringProcessing:42`) | 2 | REAL (same behaviour here) |
| STATIC-ON-CONCRETE: `.iso8601` (`Commands:154,167`) | 2 | REAL (same value) |
| WITNESS-DISPATCH: `$0.count` on a `Substring` (`TextStatistics:45`) | 1 | HARMLESS-BUT-TRUE |
| SUBSCRIPT-MODIFY: `result[item, default: 0] += 1` (`TextStatistics:72`) | 1 | REAL (same behaviour here) |

### viewer (28)

| Class | Lines | Verdict |
|---|---|---|
| OPAQUE | 9 | ARTEFACT |
| OPAQUE + DEFAULT (`PaneViews:39,47`) | 2 | ARTEFACT |
| DEFAULT (`DocumentWindow:38`, `PaneViews:18,34,62`, `Workspace:45`) | 5 | ARTEFACT |
| THUNK: `generic specialization <…> of Collection.indices.getter` (`SyntaxHighlighter:51`) | 1 | ARTEFACT |
| KEYPATH: `\.layoutDirection` ×2, `\.isNewline` (`DocumentWindow:61`, `PaneViews:65`, `KeywordList:9`) | 3 | REAL (same behaviour here) |
| LINE (`FileTree:24,25,26`) | 3 | ARTEFACT |
| OPTIONAL (`SourceDocument:22`) | 1 | ARTEFACT |
| OBJC-INIT (`SourceDocument:29`, `SourceTextView:72`) | 2 | ARTEFACT |
| BRIDGE: `_bridgeAnythingToObjectiveC` (`SourceTextView:79,81`) | 2 | ARTEFACT |

## 4. The classes

Mode B lines are quoted without their bidi marks.

### OPAQUE (artefact)

A wrapper that returns `some View` has its own opaque result type, and the type is part of the mangled
name of every closure whose signature or context mentions it.

- A `ContentView:15`: closure `… -> <<opaque return type of (extension):SwiftUI.View.navigationSplitViewColumnWidth(min:ideal:max:)>>.0 in App.ContentView.body.getter`
- C: the same closure, `<<opaque return type of (extension):SwiftUI.View.נאַוויגאַציע־צעשפּאַלטן־בליק־זײַל־ברײט(מינימום:אידעאַל:מאַקסימום:)>>.0`

The call itself is compared on its own line and is equal (`function_ref` to the original after inlining).
The wrapper is `@_transparent`, so its opaque type's underlying type is the original's opaque type; the
runtime type is the same. Only the name of the app's closure differs. Removed by proposal P2.

### DEFAULT (artefact)

A wrapper redeclares the original's default arguments. Mode A calls the original's generator
(`default argument 1 of View.task(…)`), which the helper leaves out. In Mode C the wrapper's generator
is transparent and its body lands at the call.

- A `SummaryView:31` `.task {`: `default argument 1 of (extension in SwiftUI):View.task(name:priority:file:line:_:)` (left out)
- B: `.אויפֿגאַבע {`; C: `.אויפֿגאַבע {`: `static Swift.TaskPriority.userInitiated.getter`
- A `Commands:5` `CommandConfiguration(`: generators; C `״באַפֿעל־קאָנפֿיגוראַציע(`: `String.init(_builtinStringLiteral:)` ×2, `_allocateUninitializedArray` ×3
- A `FileLoader:16` `Data(contentsOf: location)`; C: `SetAlgebra.init(arrayLiteral:)` and `_allocateUninitializedArray` (the redeclared `options: []`)

The declaration reached is the same. What this class rests on is that the redeclared default equals the
original's; the comparison cannot see that either way (the SDK's generator bodies are not visible), so
it wants its own generator test (work list, T4). Removed by proposal P3.

### THUNK (artefact)

- `Models:57` `publicationDate: Date = .now` / `״דאַטע = .איצט`: A `static Foundation.Date.now.getter`, C `back deployment thunk for static Foundation.Date.now.getter`. The wrapper `Date.איצט` was compiled with the library's older deployment target, so its serialized body calls the thunk, which calls `Date.now` on any system that has it.
- `SyntaxHighlighter:51` `text.unicodeScalars.indices`: C reaches `generic specialization <serialized, String.UnicodeScalarView> of Collection.indices.getter`, the same function specialised.

Removed by proposal P1.

### OPTIONAL, BRIDGE, AUTO-LOC, LINE, OBJC-INIT (artefacts of inlining)

The same declarations are reached; instructions the compiler inserts are counted or placed differently.

- OPTIONAL. `BookEditorView:20` `tag(Author?.some(author))` / `.עטיקעט(״מחבר?.עפּעס(מחבר))`: A has one `enum $Optional, #Optional.some!enumelt`; C has `init_enum_data_addr` plus `inject_enum_addr` (the generic wrapper `Optional.עפּעס` builds the value in memory). `Commands:145` `formatter.locale = Locale(identifier: "yi")`: the wrapper property takes `Locale?`, so C wraps, switches and unwraps before the same `#DateFormatter.locale!setter.foreign`.
- AUTO-LOC. `FileLoader:27` `try fileManager.createDirectory(…)`: both modes have `#ObjCBool._value`, `#Bool._value` and `_convertNSErrorToError`; in A they are compiler-generated (`loc *`, skipped by the helper), in C they come out of the inlined wrapper with a plain location.
- LINE. `FileLoader:47–49`, `FileTree:24–26`: `URL._bridgeToObjectiveC()` belongs to the argument's line (48) in A and to the call's line (47) in C.
- OBJC-INIT. `SourceDocument:29` `FileWrapper(regularFileWithContents: …)`: A calls the imported `NSFileWrapper.__allocating_init(regularFileWithContents:)`; C shows what the wrapper's initialiser does, `Data._bridgeToObjectiveC()` and `objc_method #FileWrapper.init!initializer.foreign`. The same selector on a new object.
- BRIDGE. `SourceTextView:79` `addAttribute(.foregroundColor, value: color(…), range:)`: the wrapper's parameter is `Any`, so C converts with `_bridgeAnythingToObjectiveC`; for a class instance that returns the same object.

Not prototyped; see P5.

### STATIC-ON-CONCRETE (real declaration difference; same value)

The generator writes `Self.<name>` in every static wrapper. In an extension `where Self == T` that is a
lookup on the concrete type `T`, which prefers `T`'s own member, or the most refined protocol's.

```swift
extension SwiftUICore::ShapeStyle where Self == SwiftUICore::Color {
    public static var רויט: SwiftUICore::Color { @_transparent get { Self.red } }   // reaches Color.red
}
```

- A `BookDetailView:35` `.foregroundStyle(.red)`: `static (extension):SwiftUI.ShapeStyle< where A == SwiftUI.Color>.red.getter`
- B `.פֿאָרגרונט־סטיל(.רויט)`, C the same: `static SwiftUI.Color.red.getter`
- A `Models:75` `.formatted(.dateTime.year())`: `FormatStyle< where A == Date.FormatStyle>.dateTime`; C `.פֿאָרמאַטירט(.דאַטע־צײַט.יאָר())`: `ParseableFormatStyle< where A == Date.FormatStyle>.dateTime`
- `Commands:154`, `:167` `.iso8601`: A `FormatStyle<…ISO8601FormatStyle>` and `ParseStrategy<…>`; C `ParseableFormatStyle<…>` both times.

The app picks the right wrapper; the wrapper's body picks another original. The values are the same
(SwiftUI documents both `red`s alike; Foundation's three `dateTime`/`iso8601` statics each return a fresh
style), but that rests on Apple's implementations, not on the language, and the next such pair need not
agree.

Fix (generator), tried in `evidence/W09/0147-diagnosis/exp-static-on-concrete.swift`: go through a
generic helper with no type context, which is the lookup Mode A does.

```swift
@_transparent public func _via<S: ShapeStyle>(_ s: S) -> S { s }
public static var רויט: Color { @_transparent get { let v = _via(.red); return v } }
```

This reaches `ShapeStyle<where A == Color>.red`, `ShapeStyle<…>.secondary` and `FormatStyle<…>.dateTime`.
`_via(.red)` as the direct result does not (the result type binds `S` first), and neither does a
coercion. For `iso8601` the bare form is ambiguous (several `where Self ==` types declare it) and every
disambiguation tried fell back to `ParseableFormatStyle`. That case stays open; it would go on the
known-differences list (P6) until a form is found.

A test would pin: for a fixture protocol with `where Self == T` statics that also exist on `T` and on a
refining protocol, the wrapper's inlined SIL references the protocol extension's static.

### KEYPATH (real declaration difference; same behaviour in these apps)

- A `Commands:118` `CaseStyle.allCases.map(\.rawValue)`: `App.CaseStyle.rawValue.getter`
- B `״פֿאַל־סטיל.אַלע־פֿאַלן.מאַפּירן(\.רוי־ווערט)`, C the same: `(extension):Swift.RawRepresentable.רוי־ווערט.getter`, `#RawRepresentable.רוי־ווערט`
- A `BookEditorView:6` `@Environment(\.dismiss)`; C `@״סביבה(\.אַוועקשיקן)`: the component is `EnvironmentValues.אַוועקשיקן` (the report prints it as `(extension):…dismiss` because the app's own `dismiss` is aligned with that word)
- A `DocumentWindow:61` `\.layoutDirection`: getter and setter of the original; C: getter and setter of `EnvironmentValues.אויסלײג־ריכטונג`

A key path component cannot be inlined, so the key path designates the wrapper's computed property.
Reading and writing through it give the same values, which is all these apps do. It is still another
key path: `\X.wrapper != \X.original`, it is never a stored-property component (no offset), and an API
that inspects the key path instead of applying it (SwiftData predicates and sort descriptors, KVO) would
see a computed property of the library. The swiftdata app avoids this only because `persistentModelID`
is left in English.

Fix (transpiler, B→C): inside a key-path literal a library member is written with its original name
(`\.rawValue`), and C→B restores the Yiddish. Where one Yiddish word stands for several originals and
the root type is not written, the transpiler cannot choose without types; that case needs a decision
(keep the wrapper and report it, or refuse). A test would pin golden Mode C for `\.name`, `\Type.name`,
chains and optional chaining, B→C→B byte-exact, and the ambiguous case.

### WITNESS-DISPATCH (harmless but true)

- A `TextStatistics:45` `words.first { $0.count == longestLength }`: `(extension):Swift.Collection.count.getter`
- B `{ $0.צאָל == לענגסטער־לענג }`, C the same: `#Substring._slice`, `#Slice._startIndex`, `#Slice._endIndex`, `Swift.Substring.distance(from:to:)`

There is no `Substring.צאָל`, so the app uses `Collection.צאָל`, whose body calls the requirement
`count` through the witness table; for `Substring` that is devirtualised and the witness's body shows
(`evidence/W09/0147-diagnosis/exp-count-on-substring.swift`). Mode A binds statically to the default
implementation. A conformance's witness is by definition what the requirement means for the type, so
the result is the same. A `Substring` wrapper (as `Array`, `Set` and `String` have) would make this line
equal, but the pattern recurs for every protocol-level wrapper used on a concrete type; it belongs on
the known-differences list (P6).

The viewer shows the same mechanism without a difference: `שויב.אײַדי` stays Yiddish in Mode C although
the declaration is `let id`, and resolves through the library's `Identifiable.אײַדי`.

### SUBSCRIPT-MODIFY (real; same behaviour here)

- A `TextStatistics:72` `result[item, default: 0] += 1`: `Swift.Dictionary.subscript.modify`
- B `רעזולטאַט[זאַך, געוויינטלעך: 0] += 1`, C the same: `Dictionary.subscript.getter`, then the wrapper's setter (which uses `modify` inside)

The wrapper subscript has `get` and `set` only, so a compound assignment looks the key up twice and can
evaluate the default expression twice. With `0` nothing changes; a default with a side effect would run
twice in Mode C. Fix (generator): a wrapper of a subscript or property whose original has `modify`
yields the original's storage. Whether Swift 6.4 offers that without an underscored accessor was not
checked. A test would pin that `x[k, געוויינטלעך: f()] += 1` calls `f` once.

## 5. Proposed lock changes

`evidence/W09/0147-proposed-lock-change/sil_parity.py.patch` and `parity.sh.patch`; both apply to
`488b7799` (`git apply --check`). Prototyped in scratch on the kept SIL of the three apps; results in
`evidence/W09/0147-diagnosis/<app>-resolution.after-proposal.txt`.

| | Change | Removes | What it could hide |
|---|---|---|---|
| P1 | Strip the prefixes `back deployment thunk for` and `generic specialization <…> of` | THUNK: 3 lines | Nothing about resolution: both name the same declaration |
| P2 | `<<opaque return type of X>>.N` becomes `<<opaque>>` unless `X` is the app's | OPAQUE: 48 lines | A closure whose name differs only in which SDK modifier made an opaque type. The modifier call itself is still compared on its own line |
| P3 | `parity.sh` also emits Mode C's raw SIL; a reference only Mode C has on a line is left out when a wrapper's default-argument generator called on that line (raw SIL) makes it (body from the canonical SIL) | DEFAULT: 36 lines | A redeclared default that differs from the original's (invisible before too); and a surplus reference to a declaration that a default on the same line also references. Nothing Mode A has is ever dropped |
| P4 | `witness()`: a thunk with no callee that reads a stored property of the app is witnessed by that property's getter | task 0153 | Nothing: the property's line and name are compared as before |

After P1–P4: swiftdata 11 (6+1 STATIC, 3 KEYPATH, 1 OPTIONAL), cli 17, viewer 11; W09a.12, W09d.12 and
W09e.12 pass. One more compile per check run (P3).

Not prototyped:

- **P5**, for OPTIONAL, BRIDGE, AUTO-LOC, LINE and OBJC-INIT (swiftdata 1, cli 11, viewer 8 lines).
  Possible rules, each with its cost: leave out `#Optional.*!enumelt` (hides a swapped `.some`/`.none`
  written through the `Optional` wrappers); leave out the compiler's bridging helpers
  (`_bridgeToObjectiveC`, `_bridgeAnythingToObjectiveC`, `_convertNSErrorToError`, `#ObjCBool._value`;
  hides a changed bridged parameter type, not F5's `CGFloat`/`Double`, whose conversions are ordinary
  initialisers); pool the leftovers of the lines of one statement (hides a reference moving between
  lines of one call); replace a reference to an imported `__allocating_init` by the references of its
  body. These want their own tests-first task rather than a patch written here.
- **P6**, a reviewed known-differences file per app (line, Mode A reference, Mode C reference, reason),
  for what is true and stays: WITNESS-DISPATCH, `iso8601`. The check passes only if every difference is
  listed and no entry is stale. It hides nothing silently, but it is a list kept by hand.

## 6. Task 0153

`Workspace.gikh:12–19`, Mode B then Mode C:

```
סטרוקטור ״שויב: ״אידענטיפֿיצירבאַר, ״גלײַכבאַר {      struct ״שויב: ״אידענטיפֿיצירבאַר, ״גלײַכבאַר {
    לאָז אײַדי: וּוּי״ד                                  let id: וּוּי״ד
    …
        זיך.אײַדי = אײַדי                                self.id = אײַדי
```

Task 0145 restores the requirement's name, so Mode C declares `let id` and the conformance is
witnessed by the app's own stored property, as in Mode A. The witness thunks:

```
A:  %2 = function_ref @App.Pane.id.getter : Foundation.UUID …, loc * "Workspace.swift":13:9
C:  %2 = struct_element_addr %1, #״שויב.id, loc * "Workspace.gikh":13:9
    copy_addr %2 to [init] %0
```

Same property, same line. In Mode C the transparent getter has been inlined into the thunk. The
compiler does that only when the thunk is itself inlined somewhere, and Mode C does that: `שויב.אײַדי`
(`PaneViews:13`, `Workspace:50` and others) goes through the library's `Identifiable.אײַדי`, whose
`self.id` is a witness call that is devirtualised to this thunk. Reproduced in
`evidence/W09/0147-diagnosis/exp-witness-thunk.swift`: of two identical structs, only the one read
through `.אײַדי` gets the direct read. `FileNode` passes today because its `id` is a computed property,
not transparent.

The program means the same. `witness()` in `sil_parity.py` looks only for `function_ref`,
`class_method`, `witness_method` and `objc_method`, and says "no callee". The fix is P4; with it
W09e.12 passes on the kept SIL. No transpiler change is needed for 0153.

## 7. `#fileID` and `#line`

They do not change. The generator redeclares them as the wrapper's own defaults and passes them on:

```swift
@_transparent public nonisolated func אויפֿגאַבע(נאָמען name: String? = nil, פֿאָרצוג priority: TaskPriority = .userInitiated,
    טעקע file: String = #fileID, ליניע line: Int = #line, @_inheritActorContext _ action: …) -> some View {
    self.task(name: name, priority: priority, file: file, line: line, action)
}
```

A magic literal as a default is evaluated where the wrapper is called, which is the app. SIL at
`SummaryView:31`: Mode A passes `"App/SummaryView.swift"` and `31`; Mode C passes
`"App/SummaryView.gikh"` and `31`. The only difference is the extension, which follows from
`#sourceLocation`. The same holds for `פֿאַטאַל־טעות` and `פֿאָרבאַדינג־מפּלה` (`#file`, `#line`); they are
the only three such wrappers in the library today. A wrapper that wrote `#fileID` in its body, or
dropped the parameter, would report the library's file; a generator test should pin that every magic
literal default of an original is redeclared (T4).

## 8. Work list, in order

1. **Lock change P1 + P2 + P4** (one review). Removes 48 lines and closes task 0153. Acceptance:
   W09e.12 passes; the helper's self-tests still fail on their planted differences; a new self-test
   shows a wrong modifier on a line is still reported with P2 in place.
2. **Lock change P3.** Removes 36 lines; the cli app gains most (20 of 37). Acceptance: the same
   self-tests, plus one where a wrapper's body calls another original on a line with a default argument
   and is still reported.
3. **T1, "Key-path literals name the original in Mode C"** (transpiler, tests first). Removes 8 lines
   and a real hazard. Acceptance: goldens as in section 4; the three apps round-trip byte-exact; no
   `#<Type>.<Yiddish>` key-path component of a library type is left in the apps' Mode C SIL.
4. **T2, "Static wrappers in constrained protocol extensions reach the protocol's static"**
   (generator, tests first). Removes 7 lines in swiftdata; the 2 `iso8601` lines of cli need a form not
   yet found. Acceptance: the fixture test of section 4; W09d.11 shows no `ShapeStyle`/`FormatStyle` line.
5. **T3, "Wrapper subscripts and properties keep `modify`"** (generator). 1 line. Acceptance: the
   default expression runs once under `+=`.
6. **Lock change P5**, as its own tests-first task. 20 lines; after it and items 1–5 swiftdata is
   clean, viewer is clean, cli has 3 lines left.
7. **Lock change P6** (known-differences file), or a decision that WITNESS-DISPATCH and `iso8601` are
   fixed by more wrappers instead. The last 3 lines of cli.
8. **T4, "Redeclared defaults equal the originals'"** (generator test): every default argument and
   every magic-literal default of a wrapper is the interface's text. Removes no line; it is what P3
   leans on.

Items 1 and 2 unblock the most (84 of 123 lines) and need no source change. Items 3 and 4 are the ones
that change what Mode C means.

## 9. Choices no decision settles

- KEYPATH, STATIC-ON-CONCRETE and SUBSCRIPT-MODIFY are called REAL although these apps behave the
  same, because the declaration reached differs and the equivalence is not guaranteed by the language.
- P3 tolerates only Mode C's surplus, by name, not by count (a variable's initial value is inlined
  into several initialisers on one line, so counts do not match the raw SIL).
- P2 masks every opaque type that is not the app's, instead of mapping wrapper names through the manifest.

## 10. Files, and what was not done

Added (nothing existing changed):

- `evidence/W09/0147-0153-diagnosis-report.md`
- `evidence/W09/0147-proposed-lock-change/sil_parity.py.patch`, `parity.sh.patch`
- `evidence/W09/0147-diagnosis/`: `<app>-resolution-before.txt`, `<app>-witness-before.txt`,
  `<app>-resolution.after-proposal.txt`, `<app>-witness.after-proposal.txt` for cli, swiftdata and
  viewer; `classify.py`; `exp-witness-thunk.swift`, `exp-static-on-concrete.swift`,
  `exp-count-on-substring.swift`

Not done:

- swiftui and charts (task 0151).
- P5 and P6 are described, not written or tried.
- The patched `parity.sh` was syntax-checked only; the patched `sil_parity.py` was run on the kept SIL,
  not through `scripts/check.sh`. The helper's own self-tests were not run against the patches.
- No form found for the ambiguous `iso8601`; `modify` syntax for T3 not checked.
- No spurious failure occurred; no command was refused.

Cleanup: the workspace's `.build` (846 MB) and the kept SIL files are deleted. Afterwards the workspace
is 26 MB and the scratch directory under 1 MB.

VERDICT: DONE
