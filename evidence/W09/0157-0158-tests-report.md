# Tasks 0157 and 0158: tests report (tests author)

Workspace commit: `4e62e2d9`. Tests are written before the implementation and are held.

## Plan

1. Read the diagnosis (classes STATIC-ON-CONCRETE and SUBSCRIPT-MODIFY), the generator's emitter
   of static members in constrained extensions and of subscripts, and the T0151 tests lane. DONE
2. Experiments in scratch: which wrapper forms reach the protocol's static (0157); whether the
   get/set wrapper differs observably from the original's `modify` (0158); which forms compile. DONE
3. Interfaces as numbered choices. DONE
4. Held tests under `Tests/Fixtures/T0157/` (suites as `held/<Suite>.swift.txt`). DONE
5. Red at head and green with a scratch prototype and a scratch regeneration; whole suite. DONE
6. Apps' Mode C line counts with the prototype library. DONE

## 1. Facts, task 0157 (static wrappers in `where Self ==` protocol extensions)

Experiments: `evidence/W09/0157-0158-experiments/static-forms-*` (hand-written wrappers against the
SDK of Xcode 27.2, `swiftc -emit-sil`, target `arm64-apple-macosx27.0`, the references of each
getter read after mandatory inlining).

**Where it applies.** The generated library has 37 wrappers of this shape, all static properties,
in 37 extensions `extension P where Self == T` over 10 protocols (FormatStyle 17, ShapeStyle 8,
PickerStyle 2, PrimitiveButtonStyle 2, Transition 2, ParseStrategy 2, SymbolEffect 1, FormStyle 1,
LabelStyle 1, ToggleStyle 1). No static function and no instance member is generated into such an
extension today.

**Which of them reach another declaration today** (`static-forms-bulk.out`, 29 of the 37 tried; the
8 left out are the other integer and float widths of `number`): 12 of the 29.
`Self.E` is a lookup on the concrete type, which prefers the type's own member and then the most
refined protocol's:

| wrapper | English `.E` reaches | wrapper body `Self.E` reaches |
|---|---|---|
| ShapeStyle == Color: `red`, `white`, `yellow` | `ShapeStyle<Self == Color>.E` | `Color.E` |
| ShapeStyle == HierarchicalShapeStyle: `primary`, `secondary` | `ShapeStyle<…>.E` | `HierarchicalShapeStyle.E` |
| ShapeStyle == Material: `bar` | `ShapeStyle<…>.bar` | `Material.bar` |
| FormatStyle == Date.FormatStyle: `dateTime` | `FormatStyle<…>.dateTime` | `ParseableFormatStyle<…>.dateTime` |
| FormatStyle == Date.ISO8601FormatStyle, == DateComponents.ISO8601FormatStyle: `iso8601` | `FormatStyle<…>.iso8601` | `ParseableFormatStyle<…>.iso8601` |
| ParseStrategy == the same two: `iso8601` | `ParseStrategy<…>.iso8601` | `ParseableFormatStyle<…>.iso8601` |
| FormatStyle == Decimal.FormatStyle: `number` | `FormatStyle<…>.number` | `ParseableFormatStyle<…>.number` |

The other 17 tried (and by their shape the 8 not tried) already reach the protocol's static: the
concrete type has no member of that name.

**Forms tried** (which declaration the inlined wrapper reaches in a client):

| form of the getter's body | reaches | note |
|---|---|---|
| `Self.red` (today) | concrete | |
| `red` (unqualified) | concrete | the same lookup |
| `.red` (implicit member, typed by the result) | concrete | |
| `_via(.red)` with `func _via<S: P>(_ s: S) -> S`, as the result | concrete | the result type binds `S` first |
| `_viaC(.red) { $0 }` (a closure carries the type) | concrete, plus a closure call | |
| `{ let v = _via(.red); return v }()` | protocol, behind a closure call that stays at `-Onone` | |
| `let v = _via(.red); return v`, `_via` a public top-level helper | **protocol** | ambiguous for `iso8601` and `number` (several `Self ==` types declare the name) |
| the same with `_via` a local function | protocol, behind a call of the local function | |
| the same with the local function `@_transparent` | **protocol**, nothing else left in the client | |
| helper with the protocol's associated types tied to `Self`'s: `func via<S: P, T: P>(_ s: S, _: T.Type) -> S where S.A == T.A …`, called `via(.iso8601, Self.self)` | **protocol, for all 29 tried, `iso8601` and `number` included** | |

Why this is the only shape that works: the compiler looks an implicit member up in the protocol only
as a last resort, when nothing else in the statement tells it the type; anything that names `Self`
directly (a result type, a coercion, a metatype argument of the same generic parameter, a closure)
makes it look in the concrete type again. A requirement on an associated type (`S.FormatInput ==
T.FormatInput`) is the one thing that narrows the candidates without naming the type. That is also
how the English call resolves `iso8601`: `Date.formatted(_:)` requires `F.FormatInput == Date`.

**Why `iso8601` was ambiguous** in the diagnosis: `FormatStyle` has `iso8601` for
`Self == Date.ISO8601FormatStyle` and (macOS 26) for `Self == DateComponents.ISO8601FormatStyle`;
`number` has thirteen. The associated-type form resolves both (`FormatInput` differs).

**Observable?** Not in today's SDK, and for one half provably not:
- SwiftUI's statics are `@export(implementation)` in the interface with the body written out
  (`ShapeStyle<Self == HierarchicalShapeStyle>.secondary { get { .secondary } }`); the client SIL
  holds `ShapeStyle<>.red.getter` as a shared function whose only instruction is the call of
  `Color.red.getter`. Same value by the interface's own text. (6 wrappers.)
- Foundation's are opaque (`get` only in the interface): three separate declarations
  (`FormatStyle`, `ParseableFormatStyle`, `ParseStrategy`) whose equality rests on Foundation's
  implementation. A program can compare the values (`==`), not tell which was called. (6 wrappers.)
So this is a difference of the declaration reached (what check W09x.11 compares), not of behaviour.

## 2. Facts, task 0158 (no `modify` in wrapper accessors)

Experiment: `evidence/W09/0157-0158-experiments/modify-lib.swift`, `modify-main.swift`, output
`modify-main.out`; library and client in separate modules, the same output at `-Onone` and `-O`.

**Observable: yes, twice over.**

```
present=false += : original 1 get/set 2 get/set/_modify 1 get/_modify 1     (evaluations of the default)
present=false =  : original 1 get/set 1 get/set/_modify 1 get/_modify 1
present=true  += : original 0 get/set 0 get/set/_modify 0 get/_modify 0
append copies the buffer: original false get/set true get/set/_modify false get/_modify false
array element append copies: original false get/set true get/set/_modify false
binding += : original 1g1s get/set 1g1s get/set/_modify 1g1s
binding =  : original 0g1s get/set 0g1s get/set/_modify 0g1s
```

- `d[k, געוויינטלעך: f()] += 1` through today's wrapper calls `f` **twice** when the key is missing
  (the getter, then the setter, which goes through the original's `modify`); the original calls it
  once. A default with a side effect behaves differently in Mode C.
- `d[k, געוויינטלעך: []].append(x)` through today's wrapper **copies the array's buffer on every
  call** (the getter's copy shares the buffer with the dictionary's while it is mutated); the
  original mutates in place. Grouping `n` items into a dictionary of arrays is quadratic in Mode C.
  The same holds for any settable wrapper whose value is a collection or a struct holding one.
- With an added `@_transparent _modify { yield &self[key, default: defaultValue()] }` both
  differences go, at `-Onone` and `-O`, across modules.
- Keeping `set` beside `_modify` matters: an original with a real setter (`Binding.wrappedValue`
  stood in for it) is assigned without a read (`0g1s`); a wrapper with `get` and `_modify` only
  would read first. With `get`, `set` and `_modify` every count equals the original's, whatever
  accessors the original has (inside `yield &self.E` the compiler uses the original's own best
  access: its `modify`, or its getter and setter).
- `nonmutating _modify` compiles for a `nonmutating set` original; a static one compiles too.

**How many.** 36 wrappers are settable: 1 subscript (`Dictionary.subscript(_:default:)`) and 35
properties (1 with `nonmutating set`: `FileDocumentConfiguration.document`; 14 on AppKit classes; 5
C fields of `CGPoint`/`CGSize`/`CGRect`; `String.utf8`, `String.unicodeScalars`, …). Which of the
originals "have a modify accessor" cannot be read off an interface: a stored property of a resilient
struct has one without writing it, an `@inlinable` one writes `_modify`, a C field is accessed
directly. Hence the rule proposed below is "every settable wrapper".

## 3. Interfaces, as numbered choices for the orchestrator

**Task 0157**

1. **The wrapper form** (recommended, prototyped, works for all 37): a static wrapper in an extension of a
   protocol whose `where` clause has `Self == T` is written

   ```swift
   extension M::P where Self == M::T {
       public static var Y: R {
           @_transparent get {
               @_transparent func viaProtocol<S: M::P>(_ s: S) -> S where S.A == Self.A, S.B == Self.B { s }
               let member = viaProtocol(.E)
               return member
           }
       }
   }
   ```

   The helper is a local function, so the library gains no public symbol; being `@_transparent` it leaves
   nothing behind in a client (the client's SIL holds only the protocol's static). The alternatives: (b) a
   public helper per protocol, which the form check would have to admit as a new kind of declaration; (c) keep
   `Self.E` and carry the 12 as known differences.
2. **Which associated types go into the `where`**: the extended protocol's own `associatedtype`s whose names
   do not begin with `_`, in interface order; none: no `where` clause. (Inherited ones are not needed by any of
   the 37 and are not read. If a future static stays ambiguous, the library does not compile, with the
   compiler's "ambiguous use" on its line: loud, never silent.)
3. **Which declarations**: every static property and every static function in such an extension (a function:
   the same three lines as its body, `let member = [try ][await ]viaProtocol(.E(<args>))`). All 37 today are
   properties; functions are included so that the next selected one (`.currency(code:)`, `.list(type:width:)`)
   is not written wrong silently. Not covered, and none exists in the selection: instance members of such an
   extension (`self.E` there has the same lookup), throwing or `async` static getters.
4. **The form check and the derivation** accept exactly these three statements, inside an extension with
   `Self ==`, with the helper named `viaProtocol`, one generic parameter `S` constrained to the extended type,
   `(_ s: S) -> S`, body `{ s }`, requirements only of the shape `S.X == Self.X`, the binding named `member`, the
   argument an implicit member (`.E` or `.E(<the wrapper's own arguments>)`), and `return member`. The English
   name is read from `.E`. Anything else in a multi-statement body stays `not-forwarding`.
5. **Known difference: none left for 0157.** `iso8601` is solved by choice 2.

**Task 0158**

6. **The wrapper form** (recommended, prototyped): every wrapper that has `set` gets a third accessor after it,
   `@_transparent [nonmutating ]_modify { yield &<access> }`, `<access>` the text the setter assigns to,
   `nonmutating` exactly when `set` has it. `get` and `set` stay. The alternatives: (b) `get` and `_modify`
   only, which reads an original before a plain assignment (measured: `1g1s` instead of `0g1s`); (c) only where
   the interface writes a modify accessor, which misses stored properties (they have one without writing it) and
   so leaves the buffer copies.
7. **The exception**: a declaration with a type correction (D-0074 item 5; 4 today) keeps `get` and `set`
   only, because storage typed `Double` in the wrapper's module cannot be yielded as `CGFloat`. This holds
   whether or not task 0151's import fix has landed, so the generated text does not depend on the order of the
   two tasks. Nothing observable is lost: the value is a scalar.
8. **The spelling** is `_modify` (underscored, as the standard library's own interface writes it and as the
   reader already recognises). When Swift's `yielding mutate` becomes the supported spelling this is one line
   of the emitter and of the form check.
9. **The form check** accepts a `_modify` accessor whose body is the one statement `yield &<forwarding access>`
   with the wrapper's own argument values, as it checks `set`.
10. **Known difference that stays**: the cli line `TextStatistics:72` is still reported by W09a.11 after the
    fix, now for one reference only: `implicit closure #1 in (extension):Dictionary.subscript.modify`, the
    closure in which the wrapper passes its `@autoclosure` parameter on (`default: defaultValue()`). Swift has no
    way to forward an autoclosure without wrapping it. The declaration reached and the number of evaluations
    are the original's. That is a tolerance for `sil_parity.py` (a closure of a wrapper's own accessor), a lock
    change in the checks lane, not a generator matter.

## 4. The tests (held; 33 tests in 7 suites, plus a support file)

All under `Tests/Fixtures/T0157/held/` as `<Suite>.swift.txt`; to activate, copy each to
`Tests/GikhCoreTests/<Suite>.swift`. They assume no Swift API beyond the head's.

Fixture, `Tests/Fixtures/T0157/`: `kit/Kit.swift.txt` is the source of a small library `Kit` whose every
static says in its value which declaration it is; `kit/Kit.swiftinterface` is the interface the compiler
writes for it (`swiftc -swift-version 5 -parse-as-library -module-name Kit -enable-library-evolution
-emit-module-interface-path …`); `kit/config.yaml`, `kit/selection.yaml`; `lexicon/` (placeholder words, marked
so); `clients/` (programs and expected outputs); `expected/wrapper.swift.txt` (the generated wrapper, both
forms).

| Suite | Tests | Pins | At head |
|---|---|---|---|
| `T0157_1_ProtocolStatics` (generator, no subprocess) | 9 | the exact text of the form for a property (`red`, `faint`, `only`), for a name declared for two `Self ==` types, for a protocol without associated types, for a static function; exactly 7 wrappers have it; the whole wrapper equals `expected/wrapper.swift.txt` | 6 red; controls green: the type's own statics and an unconstrained extension keep `Self.E`, the manifest is untouched |
| `T0157_2_ProtocolStaticsRun` (compiles `Kit`, the generated wrapper, a client; runs it; `-Onone` and `-O`) | 2 | each wrapper reaches the declaration the English implicit member reaches, seen in the printed value | 1 red (`red: Style.red \| Ink.red`, `faint`, both `standard`, `tinted`, `dot`); control green |
| `T0157_3_Forms` (form check, derivation; both tasks) | 7 | both forms are accepted; the derivation reads `red`, `tinted(_:)`, `dot` out of them; 13 malformed variants stay `not-forwarding` | 4 red; green: the 13 rejections, the generated files of the head, the derivation |
| `T0157_4_Library` (the real library; `-emit-sil` of 37 probe pairs) | 4 | each of the 37 wrappers references in SIL exactly what the English beside it references; every `where Self ==` block of `Sources/ביבליאָטעק` has the form | 2 red (12 of 37 differ, listed by name in the failure); green: the 25 that never differed, the count 37 |
| `T0158_1_ModifyAccessors` (generator) | 5 | the three accessors for a stored, a computed, a static, a `nonmutating` and a class property and for two subscripts; every `set` has its `_modify` | 4 red; control green: a get-only property |
| `T0158_2_ModifyRun` (compiles and runs; both levels) | 2 | 14 lines, original beside wrapper: evaluations of a default with a side effect, buffer kept under `append` (subscript, stored, static, class), getter and setter counts of a computed property and a get/set subscript under `+=`, `=`, read; `nonmutating` through a `let` | 1 red (`append, key missing: 1 \| 2`; four buffers copied); control green: reads and assignments |
| `T0158_3_Library` (the real library) | 4 | `Dictionary[k, default:]` through the wrapper: evaluations, buffer, a grouping result, at both levels; the SIL of `result[item, default: 0] += 1` references what the English does (closures aside); every settable wrapper in the sources has `_modify` except the type-corrected ones | 3 red; control green |

The real-library tests (`T0157_4`, `T0158_3`) can only go green after `gikh bridge --generate` has been run
with the new generator; they are red today and say why in their failures.

What a wrong implementation could still pass:
- one that reads inherited or underscored associated types differently: the fixture has neither, and the real
  library needs neither;
- one that writes the form for instance members of a `Self ==` extension, or not: no test either way;
- a `_modify` on a throwing or `async` property: no such original can be settable, so none is tested;
- the type-correction exception is pinned on the real library only (a fixture cannot produce a correction
  without the Clang probes);
- `T0157_4` pins 37 probes: when the selection gains a static of this shape the count test fails until a
  probe is added. That is deliberate.

## 5. Red and green

Scratch copy of the workspace at `4e62e2d9` with the held suites activated; `swift build --build-tests
-Xswiftc -warnings-as-errors`, then `swift test --skip-build`.

| Run | Tests | Failed | Which |
|---|---|---|---|
| head (`0157-0158-red-all.log`, `-red-t0157.log`) | 1115 = 1082 + 33 | 63 | the 42 of other lanes (T0146 6, T0155 7, T0151 11, T0156 10, T0163 5, T0164 3) and 21 of the 33 new; the 12 controls pass |
| prototype and regenerated library (`0157-0158-green-all.log`, `-green-t0157.log`) | 1115 | 49 | the same 42, 0 of the 33 new, and 7 locked W07 tests whose goldens the new accessor changes (below) |

Nothing else turned red. With the prototype: `scripts/checks/W07.1.sh` (form check of the 13 generated files)
and `W07.3.sh` (dictionary 2 derived from the sources equals the manifest, 883 entries) pass; the library
builds with `-warnings-as-errors`.

Prototype: `evidence/W09/0157-0158-prototype.diff` (`BibliotekGenerating.swift`, `BibliotekForms.swift`, one
field in `InterfaceReading.swift`; 215 lines of diff).

**The regeneration** (`gikh bridge --generate` in the scratch copy; `evidence/W09/0157-0158-regeneration.diff`):
6 generated files change, 207 lines added and 37 removed; `bibliotek/manifest.yaml` and
`Sources/GikhCore/Generated/CompiledBibliotek.swift` do not change.

| Generated file (wrapper of) | + | − |
|---|---|---|
| AppKit | 42 | 0 |
| Swift | 9 | 0 |
| SwiftData | 9 | 0 |
| SwiftUI | 69 | 17 |
| Foundation | 75 | 19 |
| Symbols | 3 | 1 |

That is 37 statics rewritten (one line becomes three) and 32 `_modify` accessors (36 settable wrappers less
the 4 type-corrected).

**Locked files a lock change would touch** (all from task 0158's third accessor; task 0157 touches none: no
locked fixture has a `Self ==` extension):

1. `Tests/Fixtures/W07/expected/״קיט/״קיט.swift`: 6 lines added (two `_modify` accessors, after lines 55 and
   66); `evidence/W09/0157-0158-w07-golden.diff`. Turns green again: `W07_1_Generate`
   `theStandardRunWritesTheExpectedWrapperAndUmbrellaByteForByte` and the three of `W07_4_Senses`.
2. `Tests/GikhCoreTests/W07_3_Derivation.swift`: `expectedLines` (the entries after line 55 move by 3, after
   66 by 6). It fails only once the golden of item 1 is changed.
3. `Tests/GikhCoreTests/W07_4_Words.swift`: `deletingLines(48...58, …)` in
   `aMissingWordLeavesItsSymbolUnwrapped` (the subscript's block grows by 3 lines).
4. `Tests/GikhCoreTests/W07_8_Mutability.swift`: the expected blocks built by `property(…set:)` and
   `subscriptBlock(…set:)` (8 cases of 2 tests).

Tried: with item 1 applied in scratch, exactly items 2 to 4 remain red among the W04 to W09 and T01xx suites.
The check scripts other than W07.1, W07.3, W09d.11 and W09a.11 were not run against the prototype.

## 6. The example apps (checks W09d.11 and W09a.11, run unchanged in the scratch copy)

| App | head | prototype library | lines gone |
|---|---|---|---|
| swiftdata (`0157-0158-W09d.11-head.log`, `-prototype.log`) | 11 | 4 | 7: `.red` ×3, `.secondary` ×2, `.yellow`, `.dateTime.year()` |
| cli (`0157-0158-W09a.11-head.log`, `-prototype.log`) | 17 | 15 | 2: both `.iso8601` |

No `ShapeStyle`, `FormatStyle` or `ParseStrategy` line is left in either. The cli line `TextStatistics:72`
stays, reduced to the wrapper's autoclosure closure (choice 10).

## 7. Not done, and incidents

- Check scripts beyond the four named were not run against the prototype; `gikh bridge --generate --check`
  was not run separately (the regeneration itself is the generator's output).
- swiftui, charts and viewer were not converted with the prototype library.
- No test for an instance member in a `Self ==` extension, and none for inherited associated types.
- The usage limit cut the session once, after the first experiment; nothing was lost.
- No command was refused. No unexplained failure occurred (the one build failure, `yield` of a `Double` as
  `CGFloat`, is choice 7).
- The first regeneration took 5 min 44 s, the second about the same.

## 8. Files added (nothing existing changed)

- `Tests/Fixtures/T0157/kit/`: `Kit.swift.txt`, `Kit.swiftinterface`, `config.yaml`, `selection.yaml`
- `Tests/Fixtures/T0157/lexicon/`: `canonical.yaml`, `suggested.yaml`, `candidates.yaml`
- `Tests/Fixtures/T0157/clients/`: `statics.swift.txt`, `statics.expected.txt`, `modify.swift.txt`,
  `modify.expected.txt`, `library-modify.swift.txt`, `library-modify.expected.txt`
- `Tests/Fixtures/T0157/expected/wrapper.swift.txt`
- `Tests/Fixtures/T0157/held/`: `T0157Support.swift.txt`, `T0157_1_ProtocolStatics.swift.txt`,
  `T0157_2_ProtocolStaticsRun.swift.txt`, `T0157_3_Forms.swift.txt`, `T0157_4_Library.swift.txt`,
  `T0158_1_ModifyAccessors.swift.txt`, `T0158_2_ModifyRun.swift.txt`, `T0158_3_Library.swift.txt`
- `evidence/W09/0157-0158-tests-report.md` (this file), `0157-0158-tests-before-lock.sha256` (22 files),
  `0157-0158-prototype.diff`, `0157-0158-regeneration.diff`, `0157-0158-w07-golden.diff`,
  `0157-0158-red-all.log`, `0157-0158-red-t0157.log`, `0157-0158-green-all.log`, `0157-0158-green-t0157.log`,
  `0157-0158-W09d.11-head.log`, `0157-0158-W09d.11-prototype.log`, `0157-0158-W09a.11-head.log`,
  `0157-0158-W09a.11-prototype.log`
- `evidence/W09/0157-0158-experiments/`: `static-forms-bare.swift`, `static-forms-lib.swift`,
  `static-forms-app.swift`, `static-forms-local-lib.swift`, `static-forms-local-app.swift`,
  `static-forms-bulk.py`, `static-forms-bulk.out`, `modify-lib.swift`, `modify-main.swift`, `modify-main.out`

Cleanup: the scratch prototype copy with its build is deleted; the workspace never had a `.build`. Afterwards
the workspace is 30 MB and the scratch directory 2.3 MB. `python3 -I scripts/testlock.py verify` reports the 22
new files under `Tests/` as not locked, as expected.

VERDICT: DONE
